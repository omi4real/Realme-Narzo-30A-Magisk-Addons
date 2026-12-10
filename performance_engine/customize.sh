SKIPUNZIP=0

ui_print " "
ui_print "    _   _ _____ ___    _   "
ui_print "   | \ | |___ // _ \  / \  "
ui_print "   |  \| | |_ \ | | |/ _ \ "
ui_print "   | |\  |___) | |_| / ___ \ "
ui_print "   |_| \_|____/\___//_/   \_\\"
ui_print " "
ui_print "  =================================="
ui_print "      Realme Narzo 30A (RMX3171)    "
ui_print "        Created by @omi4real        "
ui_print "  =================================="
ui_print "  -> N30A Performance Engine v2.0   "
ui_print "  ----------------------------------"
ui_print "- Unlocking 299-1000MHz GPU & PPM"
ui_print "- Fixing PowerHAL & Schedutil/EAS"
ui_print "- 1ms SurfaceFlinger VSync Pacing"
ui_print "- Android 10 PSI LMKD & 75% LZ4 ZRAM"
ui_print "- ART JIT Profiles & GC Fluidity"
ui_print "- eMMC 5.1 Deadline 256KB I/O"
ui_print "- Zero-Overhead Watchdogs & 180Hz TP"

# Set permissions
set_perm_recursive $MODPATH 0 0 0755 0644
set_perm $MODPATH/post-fs-data.sh 0 0 0755
set_perm $MODPATH/service.sh 0 0 0755
set_perm $MODPATH/system/bin/n30a_fixes.sh 0 0 0755
set_perm $MODPATH/system/bin/perf_profile.sh 0 0 0755
chcon u:object_r:perf_profile_exec:s0 $MODPATH/system/bin/perf_profile.sh 2>/dev/null || true
set_perm $MODPATH/system/etc/init/set_zram.sh 0 0 0755

ui_print "  ----------------------------------"
ui_print "- Done! Reboot to activate v2.0."
