#!/system/bin/sh
MODDIR=${0%/*}

# Early PowerHAL permissions fix before vendor.mediatek.hardware.mtkpower@1.0-service runs
chown system:system /proc/cpufreq/cpufreq_cci_mode /proc/cpufreq/cpufreq_power_mode /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null || true
chmod 0664 /proc/cpufreq/cpufreq_cci_mode /proc/cpufreq/cpufreq_power_mode /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null || true

# Bind-mount enhanced power_whitelist_cfg.xml cleanly over /vendor/etc (SAR-safe)
if [ -f "$MODDIR/system/vendor/etc/power_whitelist_cfg.xml" ] && [ -f /vendor/etc/power_whitelist_cfg.xml ]; then
    mount --bind "$MODDIR/system/vendor/etc/power_whitelist_cfg.xml" /vendor/etc/power_whitelist_cfg.xml 2>/dev/null || true
fi
