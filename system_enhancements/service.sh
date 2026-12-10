#!/system/bin/sh
# Narzo 30A (RMX3171) System & UI Enhancements v3.1 Kernel Fluidity Hook
# Yields automatically when N30A Performance Engine v2.0 is installed & enabled.

if ! mkdir /dev/.n30a_enhancements.lock 2>/dev/null; then
    exit 0
fi

# Defer cleanly if N30A Performance Engine is active to avoid duplicate boot tuning
if [ -d /data/adb/modules/n30a_performance_engine ] && [ ! -f /data/adb/modules/n30a_performance_engine/disable ] && [ ! -f /data/adb/modules/n30a_performance_engine/remove ]; then
    exit 0
fi

# Wait for boot completion + late-init hooks
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 1
done
sleep 12

if [ -e /dev/.n30a_perf_v2_active ]; then
    exit 0
fi

# 1. PowerHAL permissions (prevents libPowerHal EACCES log spam)
chown system:system /proc/cpufreq/cpufreq_cci_mode /proc/cpufreq/cpufreq_power_mode /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null || true
chmod 0664 /proc/cpufreq/cpufreq_cci_mode /proc/cpufreq/cpufreq_power_mode /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null || true

# 2. Unlocked 299-1000 MHz Mali-G52 GPU DVFS & Hybrid EAS/Schedutil (500us/20000us)
echo 0 > /sys/module/ged/parameters/gx_game_mode 2>/dev/null || true
echo 0 > /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null || true
echo 1 > /sys/module/ged/parameters/ged_smart_boost 2>/dev/null || true
echo 1 > /sys/module/ged/parameters/boost_gpu_enable 2>/dev/null || true
echo 1 > /sys/module/ged/parameters/enable_gpu_boost 2>/dev/null || true
echo 1 > /sys/module/ged/parameters/enable_cpu_boost 2>/dev/null || true
echo 1 > /sys/module/ged/parameters/gpu_dvfs_enable 2>/dev/null || true
echo 1 > /sys/module/ged/parameters/is_GED_KPI_enabled 2>/dev/null || true
echo 1 > /sys/module/ged/parameters/gx_dfps 2>/dev/null || true
echo 299000 > /sys/module/ged/parameters/gpu_bottom_freq 2>/dev/null || true
echo 20 > /sys/kernel/debug/ged/hal/dvfs_margin_value 2>/dev/null || true
echo 30 > /sys/kernel/debug/ged/hal/timer_base_dvfs_margin 2>/dev/null || true
echo 0 > /proc/gpufreq/gpufreq_opp_freq 2>/dev/null || true

echo 0 > /proc/cpufreq/cpufreq_power_mode 2>/dev/null || true
echo 0 > /proc/cpufreq/cpufreq_cci_mode 2>/dev/null || true
echo 2 > /sys/devices/system/cpu/eas/enable 2>/dev/null || true
for p in /sys/devices/system/cpu/cpufreq/schedutil /sys/devices/system/cpu/cpufreq/policy*/schedutil; do
    [ -d "$p" ] || continue
    echo 500 > "$p/up_rate_limit_us" 2>/dev/null || true
    echo 20000 > "$p/down_rate_limit_us" 2>/dev/null || true
done

# 3. PPM Thermal/Power Policy & Non-Starving Cpuset + SchedTune Pipeline
echo "0 -1" > /proc/ppm/policy/hard_userlimit_min_cpu_freq 2>/dev/null || true
echo "0 -1" > /proc/ppm/policy/hard_userlimit_max_cpu_freq 2>/dev/null || true
echo "1 -1" > /proc/ppm/policy/hard_userlimit_min_cpu_freq 2>/dev/null || true
echo "1 -1" > /proc/ppm/policy/hard_userlimit_max_cpu_freq 2>/dev/null || true
echo 1 > /proc/ppm/enabled 2>/dev/null || true
echo "7 1" > /proc/ppm/policy_status 2>/dev/null || true
echo "9 1" > /proc/ppm/policy_status 2>/dev/null || true

echo 0-7 > /dev/cpuset/top-app/cpus 2>/dev/null || true
echo 0-7 > /dev/cpuset/foreground/cpus 2>/dev/null || true
echo 0-7 > /dev/cpuset/audio-app/cpus 2>/dev/null || true
echo 0-5 > /dev/cpuset/system-background/cpus 2>/dev/null || true
echo 0-3 > /dev/cpuset/background/cpus 2>/dev/null || true
echo 0-3 > /dev/cpuset/restricted/cpus 2>/dev/null || true

echo 15 > /dev/stune/top-app/schedtune.boost 2>/dev/null || true
echo 1 > /dev/stune/top-app/schedtune.prefer_idle 2>/dev/null || true
echo 5 > /dev/stune/foreground/schedtune.boost 2>/dev/null || true
echo 1 > /dev/stune/foreground/schedtune.prefer_idle 2>/dev/null || true
echo 512 > /dev/stune/background/schedtune.util.max 2>/dev/null || true

for proc in surfaceflinger android.hardware.graphics.composer@2.1-service com.android.systemui; do
    for pid in $(pidof "$proc" 2>/dev/null); do
        [ -n "$pid" ] || continue
        echo "$pid" > /dev/cpuset/top-app/cgroup.procs 2>/dev/null || echo "$pid" > /dev/cpuset/top-app/tasks 2>/dev/null || true
        echo "$pid" > /dev/stune/top-app/cgroup.procs 2>/dev/null || echo "$pid" > /dev/stune/top-app/tasks 2>/dev/null || true
    done
done

# 4. RAM Management & Memcg Swappiness (ZRAM Retention)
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

# 5. eMMC 5.1 Storage I/O Optimization (Deadline, 256KB RA, nr_requests=64)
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

# 6. 180Hz Touch Polling, Radio Scan Throttle & 0.75x Animation Pacing
echo 1 > /proc/touchpanel/game_switch_enable 2>/dev/null || true
echo 0 > /proc/touchpanel/oppo_tp_limit_enable 2>/dev/null || true
echo 1 > /proc/touchpanel/oppo_tp_direction 2>/dev/null || true
settings put global wifi_scan_throttle_enabled 1 2>/dev/null || true
settings put global mobile_data_always_on 0 2>/dev/null || true
settings put global window_animation_scale 0.75 2>/dev/null || true
settings put global transition_animation_scale 0.75 2>/dev/null || true
settings put global animator_duration_scale 0.75 2>/dev/null || true
setprop persist.sys.scrollingcache 3 2>/dev/null || true
