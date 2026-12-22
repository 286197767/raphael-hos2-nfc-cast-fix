#!/bin/sh
# Apply both vendor config fixes to a connected Redmi K20 Pro (raphael, HyperOS 2 A14 port).
# Requirements: adb, root (su) on device, /vendor remountable rw.
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
ADB=${ADB:-adb}

echo "[*] Pushing fixed configs..."
$ADB push "$HERE/vendor/etc/media_codecs_c2.xml" /data/local/tmp/mc2.xml
$ADB push "$HERE/vendor/etc/libnfc-nxp.conf" /data/local/tmp/libnfc-nxp.conf

echo "[*] Installing to /vendor and rebooting..."
$ADB shell "su -c 'mount -o remount,rw /vendor && cp /data/local/tmp/mc2.xml /vendor/etc/media_codecs_c2.xml && cp /data/local/tmp/libnfc-nxp.conf /vendor/etc/libnfc-nxp.conf && chmod 644 /vendor/etc/media_codecs_c2.xml /vendor/etc/libnfc-nxp.conf && restorecon /vendor/etc/media_codecs_c2.xml /vendor/etc/libnfc-nxp.conf && sync && rm -f /data/local/tmp/mc2.xml /data/local/tmp/libnfc-nxp.conf && mount -o remount,ro /vendor && reboot'"
echo "[*] Done. Device is rebooting; wait ~1 min, then test cast/flow and NFC."
