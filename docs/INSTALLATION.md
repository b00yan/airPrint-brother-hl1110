# Detailed Installation Guide

This guide provides step-by-step instructions for setting up AirPrint support for Brother HL-1110 on Raspberry Pi.

## Prerequisites

### Hardware
- Raspberry Pi (any model with USB port)
- Brother HL-1110 printer
- USB cable to connect printer to Pi
- Network connection (WiFi or Ethernet)

### Software
- Raspberry Pi OS (Debian-based)
- CUPS (Common Unix Printing System)
- Brother printer drivers
- Ghostscript

## Step-by-Step Installation

### Step 1: Prepare Raspberry Pi

1. **Update system packages:**
   ```bash
   sudo apt-get update
   sudo apt-get upgrade -y
   ```

2. **Install CUPS and required packages:**
   ```bash
   sudo apt-get install -y cups cups-filters ghostscript
   ```

3. **Add your user to the lpadmin group:**
   ```bash
   sudo usermod -a -G lpadmin $USER
   ```

4. **Start and enable CUPS:**
   ```bash
   sudo systemctl start cups
   sudo systemctl enable cups
   ```

### Step 2: Install Brother Drivers

1. **Download Brother driver installer:**
   ```bash
   cd /tmp
   wget https://download.brother.com/welcome/dlf006893/brhl1110lpr-3.2.0-1.i386.deb
   ```

2. **Install the driver:**
   ```bash
   sudo dpkg -i brhl1110lpr-3.2.0-1.i386.deb
   ```

3. **Fix any dependency issues:**
   ```bash
   sudo apt-get install -f
   ```

4. **Verify driver installation:**
   ```bash
   ls -la /opt/brother/Printers/HL1110/cupswrapper/
   ```

### Step 3: Add Printer to CUPS

1. **Connect the printer via USB**

2. **Detect the printer:**
   ```bash
   lpinfo -v
   ```
   You should see something like: `usb://Brother/HL-1110%20series?serial=XXXXX`

3. **Add the printer:**
   ```bash
   sudo lpadmin -p Brother-HL-1110 \
     -E \
     -v usb://Brother/HL-1110%20series?serial=XXXXX \
     -m brother-HL1110-cups-en.ppd \
     -L "Office" \
     -o printer-is-shared=true
   ```
   Replace `XXXXX` with your printer's serial number from step 2.

4. **Verify printer is added:**
   ```bash
   lpstat -p Brother-HL-1110
   ```

### Step 4: Deploy AirPrint Fix

1. **Clone or download this repository:**
   ```bash
   cd ~
   git clone <your-repo-url> airprint-brother-hl1110
   cd airprint-brother-hl1110
   ```

2. **Run the deployment script:**
   ```bash
   sudo bash scripts/deploy.sh
   ```

3. **Verify filters are installed:**
   ```bash
   ls -la /usr/lib/cups/filter/brother-ps-filter
   ls -la /usr/lib/cups/filter/pjl-strip
   ls -la /usr/lib/cups/filter/pdftops-gs
   ```

4. **Verify PPD is updated:**
   ```bash
   grep brother-ps-filter /etc/cups/ppd/Brother-HL-1110.ppd
   ```

### Step 5: Enable AirPrint/Bonjour

1. **Install Avahi (if not already installed):**
   ```bash
   sudo apt-get install -y avahi-daemon
   ```

2. **Enable CUPS browsing:**
   Edit `/etc/cups/cupsd.conf`:
   ```bash
   sudo nano /etc/cups/cupsd.conf
   ```
   
   Ensure these lines are present:
   ```
   BrowseLocalProtocols dnssd
   BrowseProtocols dnssd
   ```

3. **Restart services:**
   ```bash
   sudo systemctl restart cups
   sudo systemctl restart avahi-daemon
   ```

### Step 6: Configure Mac/iOS Devices

#### Mac Configuration

1. Open **System Settings** → **Printers & Scanners**
2. Click **+** to add a printer
3. Select **IP** tab
4. Enter:
   - **Address**: `raspberrypi.local` (or your Pi's IP address)
   - **Protocol**: **IPP** (Internet Printing Protocol)
   - **Queue**: `/printers/Brother-HL-1110`
   - **Use**: **Generic PostScript Printer** ⚠️ **CRITICAL!**
5. Click **Add**

#### iPhone/iPad Configuration

The printer should appear automatically via Bonjour/AirPrint. If not:

1. Ensure both devices are on the same network
2. Check that Avahi is running on the Pi: `systemctl status avahi-daemon`
3. Try manually adding the printer using the same settings as Mac

### Step 7: Test Printing

1. **Test from Mac Terminal:**
   ```bash
   lp -d Brother-HL-1110 /path/to/test-image.jpg
   ```

2. **Test from Mac GUI:**
   - Open any document/image
   - Press ⌘+P
   - Select "Brother-HL-1110"
   - Click Print

3. **Test from iPhone/iPad:**
   - Open Photos or any app
   - Tap Share → Print
   - Select "Brother HL-1110 @ raspberrypi"
   - Tap Print

## Verification

### Check Printer Status
```bash
lpstat -t
```

### Check Filter Chain
```bash
tail -50 /var/log/cups/error_log | grep "Started filter"
```

### Check Recent Jobs
```bash
lpstat -W completed -l | head -20
```

## Troubleshooting

If something doesn't work, see [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for detailed solutions.

## Next Steps

- Configure printer options (paper size, quality, etc.)
- Set up print quotas if needed
- Configure network access if printing from other devices

