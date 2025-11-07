#!/bin/bash
# Deployment script for Brother HL-1110 AirPrint PJL fix
# This script deploys the updated PPD file and filters to fix PJL command issues
# Run this script on the Raspberry Pi with sudo

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== Brother HL-1110 AirPrint PJL Fix Deployment ===${NC}"
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}ERROR: Please run as root (use sudo)${NC}"
    exit 1
fi

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
echo -e "Project directory: ${PROJECT_DIR}"
echo ""

# Define paths
PPD_SOURCE="${PROJECT_DIR}/Brother-HL-1110.ppd"
FILTER_DIR="/usr/lib/cups/filter"
CUPS_PPD_DIR="/etc/cups/ppd"

# Step 1: Deploy filters
echo -e "${YELLOW}[1/4] Deploying CUPS filters...${NC}"
for filter in brother-ps-filter pjl-strip pdftops-gs; do
    if [ -f "${PROJECT_DIR}/filters/${filter}" ]; then
        cp "${PROJECT_DIR}/filters/${filter}" "${FILTER_DIR}/"
        chmod 755 "${FILTER_DIR}/${filter}"
        chown root:root "${FILTER_DIR}/${filter}"
        echo -e "${GREEN}✓ Deployed ${filter}${NC}"
    else
        echo -e "${RED}ERROR: Filter not found: ${filter}${NC}"
        exit 1
    fi
done
echo ""

# Step 2: Deploy PPD file to all Brother printer instances
echo -e "${YELLOW}[2/4] Deploying PPD file...${NC}"
if [ -f "${PPD_SOURCE}" ]; then
    # Find all Brother HL-1110 PPD files
    for ppd in Brother-HL-1110 HL-1110-series HL1110; do
        PPD_DEST="${CUPS_PPD_DIR}/${ppd}.ppd"
        if [ -f "${PPD_DEST}" ]; then
            # Backup existing PPD
            cp "${PPD_DEST}" "${PPD_DEST}.backup.$(date +%Y%m%d_%H%M%S)"
            echo -e "${GREEN}✓ Backed up ${ppd}.ppd${NC}"
        fi
        # Deploy new PPD
        cp "${PPD_SOURCE}" "${PPD_DEST}"
        chmod 644 "${PPD_DEST}"
        chown root:lp "${PPD_DEST}"
        echo -e "${GREEN}✓ Deployed ${ppd}.ppd${NC}"
    done
else
    echo -e "${RED}ERROR: PPD source file not found: ${PPD_SOURCE}${NC}"
    exit 1
fi
echo ""

# Step 3: Clear CUPS cache
echo -e "${YELLOW}[3/4] Clearing CUPS cache...${NC}"
rm -f /var/cache/cups/*.* 2>/dev/null || true
echo -e "${GREEN}✓ Cache cleared${NC}"
echo ""

# Step 4: Restart CUPS
echo -e "${YELLOW}[4/4] Restarting CUPS...${NC}"
systemctl restart cups
sleep 2
if systemctl is-active --quiet cups; then
    echo -e "${GREEN}✓ CUPS restarted successfully${NC}"
else
    echo -e "${RED}ERROR: CUPS failed to restart${NC}"
    exit 1
fi
echo ""

echo -e "${GREEN}=== Deployment Complete! ===${NC}"
echo ""
echo "Next steps:"
echo "1. Configure your Mac/iOS device to use 'Generic PostScript Printer' driver"
echo "2. Test printing from Mac: lp -d Brother-HL-1110 /path/to/test-file.jpg"
echo "3. Check logs: tail -f /var/log/cups/error_log"
echo ""

