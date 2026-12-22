#!/bin/sh
# Revert both vendor config fixes back to stock HyperOS2 raphael values and reboot.
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
ADB=${ADB:-adb}

echo "[*] Pushing stock configs..."
$ADB push "$HERE/orig/vendor/etc/media_codecs_c2.xml" /data/local/tmp/mc2.orig.xml
$ADB push "$HERE/orig/vendor/etc/libnfc-nxp.conf" /data/local/tmp/libnfc-nxp.conf.orig

echo "[*] Restoring /vendor and rebooting..."
$ADB shell "su -c 'mount -o remount,rw /vendor && cp /data/local/tmp/mc2.orig.xml /vendor/etc/media_codecs_c2.xml && cp /data/local/tmp/libnfc-nxp.conf.orig /vendor/etc/libnfc-nxp.conf && chmod 644 /vendor/etc/media_codecs_c2.xml /vendor/etc/libnfc-nxp.conf && restorecon /vendor/etc/media_codecs_c2.xml /vendor/etc/libnfc-nxp.conf && sync && rm -f /data/local/tmp/mc2.orig.xml /data/local/tmp/libnfc-nxp.conf.orig && mount -o remount,ro /vendor && reboot'"
echo "[*] Reverted. Device is rebooting."
