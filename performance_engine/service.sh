#!/system/bin/sh
# N30A Performance Engine v2.0 (RMX3171) Boot Service
MODDIR=${0%/*}
if ! mkdir /dev/.n30a_perf_v2.lock 2>/dev/null; then
    exit 0
fi
LOG="/data/local/tmp/n30a_perf.log"

# Wait for boot completion + late-init scripts & BootCompletedReceivers (RealmeParts, set_zram, service.d)
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 1
done
sleep 18

echo "=== N30A Performance Engine v2.0 Applied: $(date) ===" > "$LOG"
touch /dev/.n30a_perf_v2_active
chmod 0644 /dev/.n30a_perf_v2_active 2>/dev/null

# 1. Replace legacy polling n30a_fixes.sh if it started before Magisk mounted v2 overlay
if [ ! -f /dev/.n30a_fixes_v2.pid ]; then
    echo "Legacy n30a_fixes detected; switching to v2 lightweight watchdog..." >> "$LOG"
    pkill -f '/system/bin/n30a_fixes.sh' 2>/dev/null || true
    sleep 1
    PREF="/data/data/com.realmeparts/shared_prefs/com.realmeparts_preferences.xml"
    touch /dev/realme_fps 2>/dev/null
    chmod 0666 /dev/realme_fps 2>/dev/null
    (
        echo "$$" > /dev/.n30a_fixes_v2.pid
        chmod 0644 /dev/.n30a_fixes_v2.pid 2>/dev/null
        TICK=0
        while true; do
            BL=""
            read -r BL < /sys/class/leds/lcd-backlight/brightness 2>/dev/null
            if [ -z "$BL" ] || [ "$BL" = "0" ]; then
                sleep 15
                continue
            fi
            if [ -e /dev/.n30a_perf_v2_active ] || ([ -f "$PREF" ] && grep -q '<boolean name="smooth_scroll" value="true"' "$PREF"); then
                TP_G=""
                read -r TP_G < /proc/touchpanel/game_switch_enable 2>/dev/null
                [ "$TP_G" != "1" ] && echo 1 > /proc/touchpanel/game_switch_enable 2>/dev/null
                [ "$(cat /proc/touchpanel/oppo_tp_limit_enable 2>/dev/null | grep -o '[0-9]' | head -n 1)" != "0" ] && echo 0 > /proc/touchpanel/oppo_tp_limit_enable 2>/dev/null
                [ "$(cat /proc/touchpanel/oppo_tp_direction 2>/dev/null | grep -o '[0-9]' | head -n 1)" != "1" ] && echo 1 > /proc/touchpanel/oppo_tp_direction 2>/dev/null
            fi
            if [ "$TICK" -eq 0 ]; then
                if ! pidof com.android.launcher3 >/dev/null 2>&1; then
                    am start-service -a android.intent.action.QUICKSTEP_SERVICE com.android.launcher3 2>/dev/null
                fi
                P_CFG=$(settings get secure spoof_pif_config 2>/dev/null)
                case "$P_CFG" in ''|'null') ;; *)
                    if [ ! -f /data/adb/pif.json ] || [ "$(cat /data/adb/pif.json 2>/dev/null)" != "$P_CFG" ]; then
                        mkdir -p /data/adb 2>/dev/null
                        chmod 0755 /data/adb 2>/dev/null
                        printf '%s\n' "$P_CFG" > /data/adb/pif.json
                        chmod 0644 /data/adb/pif.json
                        if [ -d /data/adb/modules/playintegrityfix ]; then
                            cp /data/adb/pif.json /data/adb/modules/playintegrityfix/pif.json 2>/dev/null
                            chmod 0644 /data/adb/modules/playintegrityfix/pif.json 2>/dev/null
                        fi
                        am force-stop com.google.android.gms 2>/dev/null
                        am force-stop com.google.android.gms.unstable 2>/dev/null
                        am force-stop com.android.vending 2>/dev/null
                    fi
                    ;;
                esac
            fi
            if [ -f "$PREF" ] && grep -q '<boolean name="fps_info" value="true"' "$PREF"; then
                fps=$(cat /sys/kernel/debug/fpsgo/fstb/fpsgo_status 2>/dev/null | awk '$3 ~ /^[0-9]+$/ && $3 > 0 {print $3; exit}')
                if [ -z "$fps" ]; then
                    fps=$(dumpsys SurfaceFlinger 2>/dev/null | awk '/FPS ring buffer:/{flag=1; next} flag && /fps=/{split($2, t, /[:.]/); sec = t[1]*3600 + t[2]*60 + t[3] + ("0." t[4]); if (sec > max_sec) { max_sec = sec; f = $3; }} END {sub(/fps=/, "", f); if (f != "") print f; else print "60.0";}')
                fi
                [ -z "$fps" ] && fps="60.0"
                echo "$fps" > /dev/realme_fps
                TICK=$(( (TICK + 1) % 30 ))
                sleep 1
            else
                TICK=$(( (TICK + 1) % 6 ))
                sleep 5
            fi
        done
    ) &
fi

# 2. Ensure power_whitelist_cfg.xml overlay & PowerHAL permissions
if [ -f "$MODDIR/system/vendor/etc/power_whitelist_cfg.xml" ] && [ -f /vendor/etc/power_whitelist_cfg.xml ]; then
    if ! grep -q "com.android.launcher3" /vendor/etc/power_whitelist_cfg.xml 2>/dev/null; then
        mount --bind "$MODDIR/system/vendor/etc/power_whitelist_cfg.xml" /vendor/etc/power_whitelist_cfg.xml 2>/dev/null || true
    fi
fi
chown system:system /proc/cpufreq/cpufreq_cci_mode /proc/cpufreq/cpufreq_power_mode /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null || true
chmod 0664 /proc/cpufreq/cpufreq_cci_mode /proc/cpufreq/cpufreq_power_mode /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null || true

# 3. Apply Dynamic 75% LZ4 ZRAM (OOM-safe)
if [ -x "$MODDIR/system/etc/init/set_zram.sh" ]; then
    sh "$MODDIR/system/etc/init/set_zram.sh"
fi

# 4. Enforce Thermal-Safe Active Profile (respects RealmeParts perf_profile while keeping GPU DVFS, PPM ON, EAS=2)
CUR_PROF=$(getprop perf_profile 2>/dev/null)
case "$CUR_PROF" in
    1) ACTIVE_PROF=1 ;;
    *) ACTIVE_PROF=0; setprop perf_profile 0 2>/dev/null || true ;;
esac
if [ -x "$MODDIR/system/bin/perf_profile.sh" ]; then
    sh "$MODDIR/system/bin/perf_profile.sh" "$ACTIVE_PROF"
fi

# Place critical display pipeline daemons & SystemUI in top-app cpuset/stune for low latency
for proc in surfaceflinger android.hardware.graphics.composer@2.1-service com.android.systemui; do
    for pid in $(pidof "$proc" 2>/dev/null); do
        [ -n "$pid" ] || continue
        echo "$pid" > /dev/cpuset/top-app/cgroup.procs 2>/dev/null || echo "$pid" > /dev/cpuset/top-app/tasks 2>/dev/null || true
        echo "$pid" > /dev/stune/top-app/cgroup.procs 2>/dev/null || echo "$pid" > /dev/stune/top-app/tasks 2>/dev/null || true
    done
done

# 5. RAM Management & Memcg Swappiness
echo 100 > /proc/sys/vm/swappiness 2>/dev/null || true
echo 0 > /proc/sys/vm/direct_swappiness 2>/dev/null || true
echo 100 > /dev/memcg/memory.swappiness 2>/dev/null || true
echo 100 > /dev/memcg/apps/memory.swappiness 2>/dev/null || true
echo 80 > /dev/memcg/system/memory.swappiness 2>/dev/null || true
echo 60 > /proc/sys/vm/vfs_cache_pressure 2>/dev/null || true
echo 20 > /proc/sys/vm/watermark_scale_factor 2>/dev/null || true
echo 24576 > /proc/sys/vm/extra_free_kbytes 2>/dev/null || true
echo 0 > /proc/sys/vm/page-cluster 2>/dev/null || true
echo 10 > /proc/sys/vm/stat_interval 2>/dev/null || true
echo 5 > /proc/sys/vm/dirty_background_ratio 2>/dev/null || true
echo 15 > /proc/sys/vm/dirty_ratio 2>/dev/null || true
echo 1500 > /proc/sys/vm/dirty_expire_centisecs 2>/dev/null || true
echo 300 > /proc/sys/vm/dirty_writeback_centisecs 2>/dev/null || true

# 6. Empirically Verified eMMC 5.1 Storage I/O (Cand2_deadline_256)
Q="/sys/block/mmcblk0/queue"
if [ -d "$Q" ]; then
    echo deadline > "$Q/scheduler" 2>/dev/null || true
    echo 256 > "$Q/read_ahead_kb" 2>/dev/null || true
    echo 64 > "$Q/nr_requests" 2>/dev/null || true
    echo 2 > "$Q/rq_affinity" 2>/dev/null || true
    echo 0 > "$Q/iostats" 2>/dev/null || true
    echo 0 > "$Q/add_random" 2>/dev/null || true
    echo 100 > "$Q/iosched/read_expire" 2>/dev/null || true
    echo 1000 > "$Q/iosched/write_expire" 2>/dev/null || true
    echo 4 > "$Q/iosched/writes_starved" 2>/dev/null || true
    echo 0 > "$Q/iosched/front_merges" 2>/dev/null || true
    echo 16 > "$Q/iosched/fifo_batch" 2>/dev/null || true
fi
echo 0 > /sys/block/zram0/queue/read_ahead_kb 2>/dev/null || true
echo 0 > /sys/block/zram0/queue/iostats 2>/dev/null || true
echo 0 > /sys/block/zram0/queue/add_random 2>/dev/null || true
for dm in /sys/block/dm-*; do
    [ -w "$dm/queue/read_ahead_kb" ] && echo 128 > "$dm/queue/read_ahead_kb" 2>/dev/null || true
done

# 7. 180Hz Gaming Touch Polling (without perf_profile=1) & Radio/Animation Fluidity
echo 1 > /proc/touchpanel/game_switch_enable 2>/dev/null || true
echo 0 > /proc/touchpanel/oppo_tp_limit_enable 2>/dev/null || true
echo 1 > /proc/touchpanel/oppo_tp_direction 2>/dev/null || true
settings put global wifi_scan_throttle_enabled 1 2>/dev/null || true
settings put global mobile_data_always_on 0 2>/dev/null || true
settings put global window_animation_scale 0.75 2>/dev/null || true
settings put global transition_animation_scale 0.75 2>/dev/null || true
settings put global animator_duration_scale 0.75 2>/dev/null || true
setprop persist.sys.scrollingcache 3 2>/dev/null || true

# 8. Log Verified Boot State
{
    echo "perf_profile=$(getprop perf_profile)"
    echo "power_mode=$(cat /proc/cpufreq/cpufreq_power_mode 2>/dev/null)"
    echo "ppm=$(cat /proc/ppm/enabled 2>/dev/null)"
    echo "ppm_min=$(cat /proc/ppm/policy/hard_userlimit_min_cpu_freq 2>/dev/null | tr '\n' ' ')"
    echo "cpuset_audio=$(cat /dev/cpuset/audio-app/cpus 2>/dev/null)"
    echo "sf_cpuset=$(grep cpuset /proc/$(pidof surfaceflinger 2>/dev/null | awk '{print $1}')/cgroup 2>/dev/null)"
    echo "sysui_cpuset=$(grep cpuset /proc/$(pidof com.android.systemui 2>/dev/null | awk '{print $1}')/cgroup 2>/dev/null)"
    echo "gpu_opp=$(cat /proc/gpufreq/gpufreq_opp_freq 2>/dev/null | tr '\n' ' ')"
    echo "eas=$(cat /sys/devices/system/cpu/eas/enable 2>/dev/null)"
    echo "schedutil=$(cat /sys/devices/system/cpu/cpufreq/schedutil/up_rate_limit_us 2>/dev/null)/$(cat /sys/devices/system/cpu/cpufreq/schedutil/down_rate_limit_us 2>/dev/null)"
    echo "zram_algo=$(cat /sys/block/zram0/comp_algorithm 2>/dev/null) disksize=$(cat /sys/block/zram0/disksize 2>/dev/null)"
    echo "swappiness=$(cat /proc/sys/vm/swappiness 2>/dev/null) memcg=$(cat /dev/memcg/memory.swappiness 2>/dev/null)/$(cat /dev/memcg/apps/memory.swappiness 2>/dev/null)"
    echo "mmc=$(cat $Q/scheduler 2>/dev/null) ra=$(cat $Q/read_ahead_kb 2>/dev/null) nr=$(cat $Q/nr_requests 2>/dev/null)"
    echo "tp_game=$(cat /proc/touchpanel/game_switch_enable 2>/dev/null)"
    echo "sf_vsync=$(getprop ro.surface_flinger.vsync_event_phase_offset_ns)/$(getprop ro.surface_flinger.vsync_sf_event_phase_offset_ns)"
    echo "lmkd_psi=$(getprop ro.lmk.use_psi) minfree=$(getprop ro.lmk.use_minfree_levels)"
    echo "=== N30A Performance Engine v2.0 boot verification complete ==="
} >> "$LOG"
