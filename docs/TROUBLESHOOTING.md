# Troubleshooting Guide

Common issues and solutions for AirPrint Brother HL-1110 setup.

## Printer Not Found

### Issue: Printer doesn't appear in CUPS

**Check USB connection:**
```bash
lsusb | grep Brother
```

**Check CUPS detection:**
```bash
lpinfo -v
```

**Solution:**
- Ensure printer is powered on
- Check USB cable connection
- Try a different USB port
- Restart CUPS: `sudo systemctl restart cups`

### Issue: Printer not visible on Mac/iOS

**Check CUPS sharing:**
```bash
lpstat -p Brother-HL-1110 -l | grep "printer-is-shared"
```

**Check Avahi/Bonjour:**
```bash
systemctl status avahi-daemon
avahi-browse -a | grep Brother
```

**Solution:**
- Ensure `printer-is-shared=true` in CUPS
- Restart Avahi: `sudo systemctl restart avahi-daemon`
- Check firewall: `sudo ufw status`
- Ensure both devices are on the same network

## Print Jobs Complete But Nothing Prints

### Issue: Job shows "completed" but no output

**Check filter chain:**
```bash
tail -100 /var/log/cups/error_log | grep "Started filter"
```

**Check if filters exist:**
```bash
ls -la /usr/lib/cups/filter/brother-ps-filter
ls -la /usr/lib/cups/filter/pjl-strip
ls -la /usr/lib/cups/filter/pdftops-gs
```

**Check job details:**
```bash
lpstat -W completed -l | head -5
```

**Solution:**
- Verify all filters are installed and executable
- Check PPD configuration: `grep cupsFilter /etc/cups/ppd/Brother-HL-1110.ppd`
- Restart CUPS: `sudo systemctl restart cups`
- Clear CUPS cache: `sudo rm -f /var/cache/cups/*.*`

## PJL Text Still Printing

### Issue: `-12345X@PJL` appears on printed pages

**Check if pjl-strip is in filter chain:**
```bash
grep "Job.*Started filter" /var/log/cups/error_log | tail -5
```

**Check PPD configuration:**
```bash
grep "brother-ps-filter\|pjl-strip" /etc/cups/ppd/Brother-HL-1110.ppd
```

**Solution:**
- Ensure `brother-ps-filter` is in the PPD filter chain
- Verify `pjl-strip` is installed: `which pjl-strip`
- Redeploy the solution: `sudo bash scripts/deploy.sh`
- Check that Mac is using "Generic PostScript Printer" driver

## Blank Pages

### Issue: Pages print but are blank

**Check job size:**
```bash
lpstat -W completed -l | grep "bytes"
```

**Check filter output:**
```bash
tail -200 /var/log/cups/error_log | grep "bytes of print data"
```

**Solution:**
- If job size is very small (< 1000 bytes), the filter chain may be broken
- Check if `brother_lpdwrapper_HL1110` is being called
- Verify Brother driver is installed correctly
- Try a different test file

## iPhone/iPad Not Printing

### Issue: Jobs from iOS devices don't print

**Check filter chain for iOS jobs:**
```bash
grep "mobile\|iPhone\|iPad" /var/log/cups/error_log | tail -20
```

**Check MIME types:**
```bash
grep "CONTENT_TYPE\|FINAL_CONTENT_TYPE" /var/log/cups/error_log | tail -10
```

**Known Issue:**
iOS devices send PDF, which gets converted to PostScript. CUPS may add printer-specific MIME type prefixes that bypass our filters.

**Workaround:**
- Ensure all printer instances have the updated PPD
- Check that `printer/Brother-HL-1110/application/postscript` filter exists in PPD
- Try using the printer via IPP manually instead of Bonjour

## CUPS Errors

### Issue: CUPS service fails to start

**Check CUPS status:**
```bash
systemctl status cups
journalctl -u cups -n 50
```

**Check configuration:**
```bash
sudo cupsd -t
```

**Solution:**
- Fix any configuration errors reported by `cupsd -t`
- Check PPD files for syntax errors
- Restore backup PPD if needed
- Reinstall CUPS if necessary: `sudo apt-get install --reinstall cups`

## Filter Errors

### Issue: Filter script errors

**Check filter permissions:**
```bash
ls -la /usr/lib/cups/filter/brother-ps-filter
```

**Test filter manually:**
```bash
echo "test" | /usr/lib/cups/filter/pjl-strip
```

**Check filter dependencies:**
```bash
ldd /usr/lib/cups/filter/brother_lpdwrapper_HL1110
```

**Solution:**
- Ensure filters are executable: `chmod +x /usr/lib/cups/filter/*`
- Check that all dependencies are installed
- Verify filter paths in PPD match actual locations

## Network Issues

### Issue: Cannot connect to printer from network

**Check CUPS web interface:**
```bash
curl http://localhost:631/printers/
```

**Check firewall:**
```bash
sudo ufw status
```

**Check CUPS configuration:**
```bash
grep -E "Listen|Port" /etc/cups/cupsd.conf
```

**Solution:**
- Allow CUPS through firewall: `sudo ufw allow 631/tcp`
- Check CUPS is listening: `netstat -tlnp | grep 631`
- Verify network connectivity between devices

## Getting More Help

### Enable Debug Logging

Edit `/etc/cups/cupsd.conf`:
```
LogLevel debug
```

Restart CUPS and check logs:
```bash
sudo systemctl restart cups
tail -f /var/log/cups/error_log
```

### Check CUPS Web Interface

Open in browser: `http://raspberrypi.local:631/`

### Useful Commands

```bash
# List all printers
lpstat -p

# Check printer status
lpstat -t

# View recent jobs
lpstat -W completed -l

# Cancel all jobs
cancel -a

# Test print
lp -d Brother-HL-1110 /usr/share/cups/data/testprint

# Check filter chain for a job
grep "Job XXX" /var/log/cups/error_log | grep filter
```

## Still Having Issues?

1. Check the [main README](../README.md) for general information
2. Review [TECHNICAL.md](TECHNICAL.md) for implementation details
3. Open an issue on GitHub with:
   - Error messages from logs
   - Output of `lpstat -t`
   - Filter chain from error log
   - CUPS version: `cupsd --version`

