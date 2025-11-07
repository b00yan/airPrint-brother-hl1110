# AirPrint Support for Brother HL-1110 on Raspberry Pi

This project enables AirPrint functionality for Brother HL-1110 printers connected to a Raspberry Pi running CUPS. It solves the issue where HP PJL (Printer Job Language) commands are printed as text instead of being processed correctly.

## ✅ Current Status

- **Mac Desktop Printing**: ✅ Working perfectly
- **iPhone/iPad Printing**: ⚠️ Partially working (PDF conversion works, but Brother driver integration needs refinement)

## 🎯 Problem Solved

When printing from Mac/iOS devices via AirPrint, the Brother HL-1110 printer receives HP PJL commands that it doesn't understand, resulting in:
- PJL commands printed as text: `-12345X@PJL`
- Blank pages
- Print jobs completing but nothing printing

## 🔧 Solution

This solution implements a custom CUPS filter chain that:
1. Converts PDF/PostScript to a compatible format
2. Strips HP PJL commands from print jobs
3. Routes through the Brother driver to convert to PCL format
4. Sends to the printer via USB

## 📋 Requirements

- Raspberry Pi (any model)
- Brother HL-1110 printer connected via USB
- CUPS (Common Unix Printing System) installed
- Brother printer drivers installed
- Ghostscript installed
- SSH access to the Raspberry Pi

## 🚀 Installation

### Step 1: Install Prerequisites

```bash
sudo apt-get update
sudo apt-get install -y cups cups-filters ghostscript
```

### Step 2: Install Brother Drivers

Download and install the Brother HL-1110 drivers from:
https://support.brother.com/g/b/downloadlist.aspx?c=us&lang=en&prod=hl1110_us_eu_as

Or use the installer:
```bash
wget https://download.brother.com/welcome/dlf006893/brhl1110lpr-3.2.0-1.i386.deb
sudo dpkg -i brhl1110lpr-3.2.0-1.i386.deb
```

### Step 3: Clone or Download This Repository

```bash
cd ~
git clone <your-repo-url> airprint-brother-hl1110
cd airprint-brother-hl1110
```

### Step 4: Deploy the Solution

```bash
# Copy files to Raspberry Pi (if running from Mac)
./scripts/deploy-to-pi.sh

# Or manually copy and run on Raspberry Pi
scp -r filters scripts docs Brother-HL-1110.ppd pi@raspberrypi.local:/tmp/airprint-setup/
ssh pi@raspberrypi.local
cd /tmp/airprint-setup
sudo ./scripts/deploy.sh
```

### Step 5: Configure Mac/iOS Devices

**On Mac:**
1. Open **System Settings** → **Printers & Scanners**
2. Click **+** to add a printer
3. Select **IP** tab
4. Enter:
   - **Address**: `raspberrypi.local` (or your Pi's IP)
   - **Protocol**: **IPP** (Internet Printing Protocol)
   - **Queue**: `/printers/Brother-HL-1110`
   - **Use**: **Generic PostScript Printer** ⚠️ **IMPORTANT!**
5. Click **Add**

**On iPhone/iPad:**
1. The printer should appear automatically via Bonjour/AirPrint
2. Select it when printing from any app
3. If it doesn't appear, manually add it using the same settings as Mac

## 📁 Project Structure

```
airprint-brother-hl1110/
├── README.md                 # This file
├── LICENSE                   # License file
├── Brother-HL-1110.ppd       # CUPS PPD configuration file
├── filters/                  # CUPS filter scripts
│   ├── brother-ps-filter     # Main wrapper filter
│   ├── pjl-strip            # PJL command stripper
│   └── pdftops-gs           # PDF to PostScript converter
├── scripts/                  # Deployment and utility scripts
│   ├── deploy.sh            # Main deployment script (run on Pi)
│   ├── deploy-to-pi.sh     # Script to copy files to Pi (run on Mac)
│   └── test-print.sh        # Test printing script
└── docs/                     # Additional documentation
    ├── INSTALLATION.md      # Detailed installation guide
    ├── TROUBLESHOOTING.md   # Troubleshooting guide
    └── TECHNICAL.md         # Technical details
```

## 🔍 How It Works

### Filter Chain

```
PDF/Image → pdftops-gs → PostScript
    ↓
PostScript → brother-ps-filter
    ↓
PJL Stripping (pjl-strip)
    ↓
Brother Driver (brother_lpdwrapper_HL1110)
    ↓
Brother PCL Format
    ↓
USB Backend → Printer
```

### Key Components

1. **brother-ps-filter**: Main wrapper that combines PJL stripping and Brother driver
2. **pjl-strip**: Removes HP PJL header/footer commands
3. **pdftops-gs**: Converts PDF to PostScript Level 2 using Ghostscript
4. **Brother-HL-1110.ppd**: CUPS PPD file with custom filter chain configuration

## 🧪 Testing

### Test from Mac

```bash
# Using the test script
./scripts/test-print.sh

# Or manually
lp -d Brother-HL-1110 /path/to/test-image.jpg
```

### Check Printer Status

```bash
ssh pi@raspberrypi.local "lpstat -t"
```

### View CUPS Logs

```bash
ssh pi@raspberrypi.local "tail -f /var/log/cups/error_log"
```

## 🛠️ Troubleshooting

### Printer Not Found

1. Check printer is connected: `lsusb | grep Brother`
2. Check CUPS status: `systemctl status cups`
3. Verify printer in CUPS: `lpstat -p`

### Jobs Complete But Nothing Prints

1. Check filter chain: `grep 'Started filter' /var/log/cups/error_log | tail -5`
2. Verify filters exist: `ls -lah /usr/lib/cups/filter/brother-ps-filter`
3. Check PPD configuration: `grep cupsFilter /etc/cups/ppd/Brother-HL-1110.ppd`

### PJL Text Still Printing

1. Verify `pjl-strip` is in the filter chain
2. Check PPD has correct filter configuration
3. Restart CUPS: `sudo systemctl restart cups`

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for more details.

## 📝 Known Issues

- **iPhone/iPad Printing**: PDF jobs from iOS devices may not route through the Brother driver correctly. The PostScript conversion works, but the final driver step may need additional configuration.
- **CUPS MIME Type Handling**: CUPS automatically prefixes printer-specific MIME types, which can bypass filters. The current solution handles most cases but may need refinement for specific iOS versions.

## 🤝 Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Brother Industries for printer drivers
- CUPS project for printing system
- OpenPrinting community for documentation

## 📞 Support

For issues and questions:
- Open an issue on GitHub
- Check [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)
- Review CUPS logs: `/var/log/cups/error_log`

## 🎉 Success Stories

**Tested and Working:**
- ✅ Mac Desktop (macOS 14+) - Full support
- ✅ Mac Terminal printing - Full support
- ✅ PostScript/PDF conversion - Working
- ✅ PJL stripping - Working
- ⚠️ iPhone/iPad - PDF conversion works, driver integration in progress

---

**Last Updated**: November 7, 2025  
**Version**: 1.0.0  
**Status**: Mac Desktop ✅ | iPhone/iPad ⚠️

