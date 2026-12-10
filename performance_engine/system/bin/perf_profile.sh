#!/system/bin/sh
# N30A Performance Engine v2.0 - True Helio G85 (MT6769Z) Profile Controller
# Clocks: Little (policy0) 500000-1800000 kHz, Big (policy6) 850000-2000000 kHz, GPU 299000-1000000 kHz
# Never disables PPM so thermal protection, PowerHAL, and deep-sleep policies stay active.

pin_ui_pipeline() {
    for proc in surfaceflinger android.hardware.graphics.composer@2.1-service com.android.systemui; do
        for pid in $(pidof "$proc" 2>/dev/null); do
            [ -n "$pid" ] || continue
            echo "$pid" > /dev/cpuset/top-app/cgroup.procs 2>/dev/null || echo "$pid" > /dev/cpuset/top-app/tasks 2>/dev/null || true
            echo "$pid" > /dev/stune/top-app/cgroup.procs 2>/dev/null || echo "$pid" > /dev/stune/top-app/tasks 2>/dev/null || true
        done
    done
}

case "$1" in
1)
    # Thermal-Safe Gaming / Performance Boost (EAS+SchedTune+GED burst without 24/7 idle freq/voltage lock)
    echo 1 > /sys/module/ged/parameters/gx_game_mode 2>/dev/null || true
    echo 0 > /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null || true
    echo 1 > /sys/module/ged/parameters/ged_smart_boost 2>/dev/null || true
    echo 1 > /sys/module/ged/parameters/boost_gpu_enable 2>/dev/null || true
    echo 1 > /sys/module/ged/parameters/enable_gpu_boost 2>/dev/null || true
    echo 1 > /sys/module/ged/parameters/enable_cpu_boost 2>/dev/null || true
    echo 1 > /sys/module/ged/parameters/gpu_dvfs_enable 2>/dev/null || true
    echo 1 > /sys/module/ged/parameters/is_GED_KPI_enabled 2>/dev/null || true
    echo 1 > /sys/module/ged/parameters/gx_dfps 2>/dev/null || true
    echo 299000 > /sys/module/ged/parameters/gpu_bottom_freq 2>/dev/null || true
    echo 40 > /sys/kernel/debug/ged/hal/dvfs_margin_value 2>/dev/null || true
    echo 40 > /sys/kernel/debug/ged/hal/timer_base_dvfs_margin 2>/dev/null || true
    echo 0 > /proc/gpufreq/gpufreq_opp_freq 2>/dev/null || true

    echo 0 > /proc/cpufreq/cpufreq_power_mode 2>/dev/null || true
    echo 0 > /proc/cpufreq/cpufreq_cci_mode 2>/dev/null || true

    # Hybrid EAS+HMP (instant up-ramp, clean idle drop)
    echo 2 > /sys/devices/system/cpu/eas/enable 2>/dev/null || true
    for p in /sys/devices/system/cpu/cpufreq/schedutil /sys/devices/system/cpu/cpufreq/policy*/schedutil; do
        [ -d "$p" ] || continue
        echo 0 > "$p/up_rate_limit_us" 2>/dev/null || true
        echo 25000 > "$p/down_rate_limit_us" 2>/dev/null || true
    done

    # Non-starving Cpusets (audio-app 0-7 keeps SystemUI/audio fast) + SchedTune
    echo 0-7 > /dev/cpuset/top-app/cpus 2>/dev/null || true
    echo 0-7 > /dev/cpuset/foreground/cpus 2>/dev/null || true
    echo 0-3 > /dev/cpuset/background/cpus 2>/dev/null || true
    echo 0-5 > /dev/cpuset/system-background/cpus 2>/dev/null || true
    echo 0-3 > /dev/cpuset/restricted/cpus 2>/dev/null || true
    echo 0-7 > /dev/cpuset/audio-app/cpus 2>/dev/null || true

    echo 25 > /dev/stune/top-app/schedtune.boost 2>/dev/null || true
    echo 1 > /dev/stune/top-app/schedtune.prefer_idle 2>/dev/null || true
    echo 10 > /dev/stune/foreground/schedtune.boost 2>/dev/null || true
    echo 1 > /dev/stune/foreground/schedtune.prefer_idle 2>/dev/null || true
    echo 512 > /dev/stune/background/schedtune.util.max 2>/dev/null || true

    # Keep PPM enabled for thermal safety; clear hard CPU idle floors so CPU stays <50C idle
    echo "0 -1" > /proc/ppm/policy/hard_userlimit_min_cpu_freq 2>/dev/null || true
    echo "0 -1" > /proc/ppm/policy/hard_userlimit_max_cpu_freq 2>/dev/null || true
    echo "1 -1" > /proc/ppm/policy/hard_userlimit_min_cpu_freq 2>/dev/null || true
    echo "1 -1" > /proc/ppm/policy/hard_userlimit_max_cpu_freq 2>/dev/null || true
    echo 1 > /proc/ppm/enabled 2>/dev/null || true
    echo "7 1" > /proc/ppm/policy_status 2>/dev/null || true
    echo "9 1" > /proc/ppm/policy_status 2>/dev/null || true
    pin_ui_pipeline
    ;;
0|*)
    # Daily Driver Fluidity Profile (299-1000 MHz GPU DVFS, responsive schedutil, cool idle)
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

    # Hybrid EAS+HMP + 500us / 20000us schedutil
    echo 2 > /sys/devices/system/cpu/eas/enable 2>/dev/null || true
    for p in /sys/devices/system/cpu/cpufreq/schedutil /sys/devices/system/cpu/cpufreq/policy*/schedutil; do
        [ -d "$p" ] || continue
        echo 500 > "$p/up_rate_limit_us" 2>/dev/null || true
        echo 20000 > "$p/down_rate_limit_us" 2>/dev/null || true
    done

    # Balanced Cpusets + SchedTune
    echo 0-7 > /dev/cpuset/top-app/cpus 2>/dev/null || true
    echo 0-7 > /dev/cpuset/foreground/cpus 2>/dev/null || true
    echo 0-3 > /dev/cpuset/background/cpus 2>/dev/null || true
    echo 0-5 > /dev/cpuset/system-background/cpus 2>/dev/null || true
    echo 0-3 > /dev/cpuset/restricted/cpus 2>/dev/null || true
    echo 0-7 > /dev/cpuset/audio-app/cpus 2>/dev/null || true

    echo 15 > /dev/stune/top-app/schedtune.boost 2>/dev/null || true
    echo 1 > /dev/stune/top-app/schedtune.prefer_idle 2>/dev/null || true
    echo 5 > /dev/stune/foreground/schedtune.boost 2>/dev/null || true
    echo 1 > /dev/stune/foreground/schedtune.prefer_idle 2>/dev/null || true
    echo 512 > /dev/stune/background/schedtune.util.max 2>/dev/null || true

    # Clear all hard PPM CPU frequency limits and enable PPM + deep sleep policy
    echo "0 -1" > /proc/ppm/policy/hard_userlimit_min_cpu_freq 2>/dev/null || true
    echo "0 -1" > /proc/ppm/policy/hard_userlimit_max_cpu_freq 2>/dev/null || true
    echo "1 -1" > /proc/ppm/policy/hard_userlimit_min_cpu_freq 2>/dev/null || true
    echo "1 -1" > /proc/ppm/policy/hard_userlimit_max_cpu_freq 2>/dev/null || true
    echo 1 > /proc/ppm/enabled 2>/dev/null || true
    echo "7 1" > /proc/ppm/policy_status 2>/dev/null || true
    echo "9 1" > /proc/ppm/policy_status 2>/dev/null || true
    pin_ui_pipeline
    ;;
esac
