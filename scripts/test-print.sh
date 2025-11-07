#!/bin/bash
# Test printing script
# Tests the printer configuration

PRINTER_NAME="${1:-Brother-HL-1110}"
TEST_FILE="${2:-/usr/share/cups/data/testprint}"

echo "🖨️  Testing Brother HL-1110 Printer"
echo "===================================="
echo ""

# Check if printer exists
if ! lpstat -p "$PRINTER_NAME" > /dev/null 2>&1; then
    echo "❌ Printer '$PRINTER_NAME' not found"
    echo ""
    echo "Available printers:"
    lpstat -p
    exit 1
fi

echo "✅ Found printer: $PRINTER_NAME"
echo ""

# Check if test file exists
if [ ! -f "$TEST_FILE" ]; then
    echo "⚠️  Test file not found: $TEST_FILE"
    echo "Creating a simple test file..."
    TEST_FILE=$(mktemp /tmp/test-print.XXXXXX)
    echo "Test Print - $(date)" > "$TEST_FILE"
    echo "This is a test print from AirPrint Brother HL-1110 setup" >> "$TEST_FILE"
    echo ""
fi

# Send test print
echo "📄 Sending test print..."
JOB_ID=$(lp -d "$PRINTER_NAME" "$TEST_FILE" 2>&1 | grep -oP 'request id is \K[0-9]+' || echo "")

if [ -n "$JOB_ID" ]; then
    echo "✅ Print job submitted: $JOB_ID"
else
    echo "⚠️  Print job submitted (job ID not available)"
fi

echo ""
echo "⏳ Waiting for job to complete..."
sleep 5

# Check job status
echo ""
echo "📊 Job status:"
lpstat -W completed | grep "$PRINTER_NAME" | tail -1

echo ""
echo "✅ Test complete!"
echo ""
echo "Check the printed page - it should show the test content, not PJL commands."
echo ""

