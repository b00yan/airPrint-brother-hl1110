# Technical Documentation

Technical details about the AirPrint Brother HL-1110 implementation.

## Architecture

### Filter Chain

The solution implements a custom CUPS filter chain:

```
Input (PDF/PostScript/Image)
    ↓
pdftops-gs (if PDF)
    ↓
PostScript
    ↓
brother-ps-filter
    ↓
pjl-strip (removes HP PJL commands)
    ↓
brother_lpdwrapper_HL1110 (Brother driver)
    ↓
Brother PCL Format
    ↓
USB Backend
    ↓
Printer
```

### Components

#### 1. brother-ps-filter

**Purpose:** Main wrapper filter that combines PJL stripping and Brother driver invocation.

**Location:** `/usr/lib/cups/filter/brother-ps-filter`

**How it works:**
1. Accepts PostScript input (from stdin or file)
2. Calls `pjl-strip` to remove HP PJL commands
3. Passes cleaned PostScript to `brother_lpdwrapper_HL1110`
4. Outputs Brother PCL format

**CUPS Arguments:**
- `$1`: Printer name
- `$2`: Job ID
- `$3`: User name
- `$4`: Job title
- `$5`: Number of copies
- `$6`: Job options
- `$7`: Input file (optional)

#### 2. pjl-strip

**Purpose:** Removes HP Printer Job Language (PJL) commands from print data.

**Location:** `/usr/lib/cups/filter/pjl-strip`

**How it works:**
- Uses `sed` and `grep` to remove PJL markers:
  - `%-12345X`
  - `-12345X`
  - `@PJL` commands
- Handles both text and binary data
- Preserves actual print content

**PJL Markers Removed:**
- `%-12345X@PJL` (PJL header)
- `@PJL` commands (various PJL directives)
- Escape sequences that may interfere

#### 3. pdftops-gs

**Purpose:** Converts PDF to PostScript using Ghostscript.

**Location:** `/usr/lib/cups/filter/pdftops-gs`

**How it works:**
- Uses Ghostscript `ps2write` device
- Outputs PostScript Level 2 compatible format
- Strips Level 3 specific commands that cause issues
- Converts color to grayscale (for monochrome printer)

**Ghostscript Options:**
- `-dCompatibilityLevel=1.4`: Ensures compatibility
- `-dColorConversionStrategy=/Gray`: Converts to grayscale
- `-dProcessColorModel=/DeviceGray`: Monochrome output

### PPD Configuration

The `Brother-HL-1110.ppd` file defines the filter chain using `*cupsFilter2` directives:

```ppd
*cupsFilter2: "application/vnd.cups-pdf application/postscript 100 pdftops-gs"
*cupsFilter2: "application/pdf application/postscript 100 pdftops-gs"
*cupsFilter2: "application/postscript application/vnd.cups-postscript 50 brother-ps-filter"
*cupsFilter2: "application/vnd.cups-postscript application/vnd.cups-postscript 0 brother-ps-filter"
```

**Filter Cost Explanation:**
- Lower cost = runs first
- `pdftops-gs`: Cost 100 (runs first for PDF conversion)
- `brother-ps-filter`: Cost 50 (runs after PDF conversion)
- Final driver: Cost 0 (runs last)

### MIME Type Handling

CUPS uses MIME types to route print jobs through filters:

- `application/pdf`: PDF documents
- `application/vnd.cups-pdf`: CUPS internal PDF
- `application/postscript`: Standard PostScript
- `application/vnd.cups-postscript`: CUPS internal PostScript
- `printer/Brother-HL-1110/application/postscript`: Printer-specific (added by CUPS)

**Challenge:** CUPS automatically adds printer-specific prefixes to MIME types, which can bypass filters. The solution handles both standard and printer-prefixed MIME types.

## CUPS Integration

### Filter Discovery

CUPS discovers filters by:
1. Reading PPD file `*cupsFilter2` directives
2. Matching input/output MIME types
3. Selecting lowest cost filter that matches
4. Building filter chain automatically

### Filter Execution

Filters are executed as:
```bash
/usr/lib/cups/filter/filter-name \
  printer-name \
  job-id \
  user \
  title \
  copies \
  options \
  [input-file]
```

Data flows through stdin/stdout pipes between filters.

### Backend Communication

The final filter outputs to the USB backend:
- `/usr/lib/cups/backend/usb`
- Communicates directly with printer hardware
- Handles USB protocol

## Brother Driver Integration

### Driver Location

Brother driver typically installed at:
```
/opt/brother/Printers/HL1110/cupswrapper/brother_lpdwrapper_HL1110
```

### Driver Function

The Brother driver:
1. Accepts PostScript input
2. Converts to Brother's proprietary PCL format
3. Adds printer-specific commands
4. Outputs binary PCL data

### Integration Point

Our `brother-ps-filter` calls the Brother driver after PJL stripping, ensuring:
- Clean PostScript input (no PJL)
- Proper format conversion
- Correct printer communication

## PJL Problem Details

### What is PJL?

HP Printer Job Language (PJL) is a command language used by HP printers for:
- Job control
- Printer configuration
- Status queries

### Why It's a Problem

Brother printers don't understand HP PJL:
- They expect PCL (Printer Command Language)
- PJL commands are printed as text
- Results in garbled output

### How AirPrint Sends PJL

When printing via AirPrint:
- Mac/iOS devices send PostScript with PJL headers
- PJL is added by the print subsystem
- Intended for HP-compatible printers
- Brother printers can't process it

### Solution Approach

Instead of trying to make Brother understand PJL:
1. Strip PJL commands before they reach the printer
2. Pass clean PostScript to Brother driver
3. Let Brother driver convert to PCL
4. Send PCL to printer

## Performance Considerations

### Filter Overhead

- `pdftops-gs`: Ghostscript conversion (CPU intensive)
- `pjl-strip`: Text processing (minimal overhead)
- `brother_lpdwrapper_HL1110`: Format conversion (moderate)

### Optimization

- Filters use temporary files for large jobs
- Stream processing for smaller jobs
- Minimal memory footprint

## Security Considerations

### File Permissions

All filters must be:
- Owned by root
- Executable by CUPS (running as root)
- Not writable by non-root users

### Input Validation

Filters should:
- Validate input file paths
- Sanitize user input in options
- Handle malformed data gracefully

## Debugging

### Enable Debug Logging

Edit `/etc/cups/cupsd.conf`:
```
LogLevel debug
```

### Filter Testing

Test filters manually:
```bash
# Test pjl-strip
echo "%-12345X@PJL test" | /usr/lib/cups/filter/pjl-strip

# Test pdftops-gs
/usr/lib/cups/filter/pdftops-gs test.pdf

# Test brother-ps-filter
cat test.ps | /usr/lib/cups/filter/brother-ps-filter \
  Brother-HL-1110 1 user "Test" 1 "" /dev/stdin
```

### Trace Filter Execution

Use `strace` to trace filter calls:
```bash
strace -f -e trace=execve lp -d Brother-HL-1110 test.pdf
```

## Future Improvements

### Potential Enhancements

1. **Better iOS Support:**
   - Handle printer-specific MIME types more reliably
   - Improve PDF to PostScript conversion for iOS

2. **Performance:**
   - Optimize Ghostscript conversion
   - Cache converted PostScript

3. **Compatibility:**
   - Support other Brother printer models
   - Handle different PJL variations

4. **Monitoring:**
   - Add filter execution metrics
   - Log conversion statistics

## References

- [CUPS Filter Development](https://www.cups.org/doc/man-filter.html)
- [PPD File Format](https://www.cups.org/doc/spec-ppd.html)
- [Brother Driver Documentation](https://support.brother.com/)
- [Ghostscript Documentation](https://www.ghostscript.com/doc/)

