#!/bin/bash
# Script to copy files to Raspberry Pi and deploy
# Run this from your Mac/development machine

set -e

# Configuration
PI_USER="${PI_USER:-pi}"
PI_HOST="${PI_HOST:-raspberrypi.local}"
PROJECT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." && pwd )"

echo "🚀 Deploying AirPrint Brother HL-1110 Fix to Raspberry Pi"
echo "=========================================================="
echo ""
echo "Target: ${PI_USER}@${PI_HOST}"
echo "Project: ${PROJECT_DIR}"
echo ""

# Check if SSH key is available
if ! ssh -o ConnectTimeout=5 -o BatchMode=yes "${PI_USER}@${PI_HOST}" exit 2>/dev/null; then
    echo "❌ Cannot connect to ${PI_USER}@${PI_HOST}"
    echo "Please ensure:"
    echo "  1. Raspberry Pi is accessible at ${PI_HOST}"
    echo "  2. SSH key is set up (or use: ssh-copy-id ${PI_USER}@${PI_HOST})"
    echo "  3. User is ${PI_USER} (or set PI_USER environment variable)"
    exit 1
fi

echo "✅ Connection successful"
echo ""

# Create temporary directory on Pi
echo "📦 Copying files to Raspberry Pi..."
TEMP_DIR=$(ssh "${PI_USER}@${PI_HOST}" "mktemp -d /tmp/airprint-deploy.XXXXXX")
echo "   Temporary directory: ${TEMP_DIR}"

# Copy project files
scp -r "${PROJECT_DIR}/filters" "${PROJECT_DIR}/scripts" "${PROJECT_DIR}/Brother-HL-1110.ppd" \
     "${PI_USER}@${PI_HOST}:${TEMP_DIR}/"

echo "✅ Files copied"
echo ""

# Run deployment script on Pi
echo "🔧 Running deployment script on Raspberry Pi..."
ssh "${PI_USER}@${PI_HOST}" "cd ${TEMP_DIR} && sudo bash scripts/deploy.sh"

# Cleanup
echo ""
echo "🧹 Cleaning up..."
ssh "${PI_USER}@${PI_HOST}" "rm -rf ${TEMP_DIR}"

echo ""
echo "✅ Deployment complete!"
echo ""
echo "Next steps:"
echo "  1. Configure your Mac/iOS device"
echo "  2. Test printing"
echo "  3. Check logs: ssh ${PI_USER}@${PI_HOST} 'tail -f /var/log/cups/error_log'"
echo ""

