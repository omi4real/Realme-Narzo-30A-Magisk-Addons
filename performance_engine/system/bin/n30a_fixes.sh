#!/system/bin/sh
# N30A_FIXES_V2_OPTIMIZED
# Narzo 30A (RMX3171) Hardware & System Compatibility Engine (Zero-Overhead Edition)
FIX_DIR="/system/etc/n30a_fixes"

# 1. Camera Fix (MediaTek CMDQ / libdpframework.so)
if [ -f "$FIX_DIR/vendor/lib64/libdpframework.so" ] && [ -d "/vendor/lib64" ]; then
    mount --bind "$FIX_DIR/vendor/lib64/libdpframework.so" /vendor/lib64/libdpframework.so
fi
if [ -f "$FIX_DIR/vendor/lib/libdpframework.so" ] && [ -d "/vendor/lib" ]; then
    mount --bind "$FIX_DIR/vendor/lib/libdpframework.so" /vendor/lib/libdpframework.so
fi

# 2. Video Playback Fix (MediaTek VP9 1440p60 & Codec2 hardware decoding)
if [ -f "$FIX_DIR/vendor/etc/media_codecs_mediatek_video.xml" ] && [ -d "/vendor/etc" ]; then
    mount --bind "$FIX_DIR/vendor/etc/media_codecs_mediatek_video.xml" /vendor/etc/media_codecs_mediatek_video.xml
fi
if [ -f "$FIX_DIR/vendor/etc/media_codecs_performance.xml" ] && [ -d "/vendor/etc" ]; then
    mount --bind "$FIX_DIR/vendor/etc/media_codecs_performance.xml" /vendor/etc/media_codecs_performance.xml
fi
if [ -f "$FIX_DIR/vendor/etc/media_codecs_c2.xml" ] && [ -d "/vendor/etc" ]; then
    mount --bind "$FIX_DIR/vendor/etc/media_codecs_c2.xml" /vendor/etc/media_codecs_c2.xml
fi
if [ -f "$FIX_DIR/vendor/etc/vintf/manifest.xml" ] && [ -d "/vendor/etc/vintf" ]; then
    mount --bind "$FIX_DIR/vendor/etc/vintf/manifest.xml" /vendor/etc/vintf/manifest.xml
fi

# 2b. Audio Boost (Media Speaker, Earpiece & Call Loudness Boost)
AUDIO_PARAM_DIR="$FIX_DIR/vendor/etc/audio_param/oppo6769_206AC_533"
TARGET_AUDIO_DIR="/vendor/etc/audio_param/oppo6769_206AC_533"
if [ -d "$AUDIO_PARAM_DIR" ] && [ -d "$TARGET_AUDIO_DIR" ]; then
    for f in "$AUDIO_PARAM_DIR"/*; do
        if [ -f "$f" ]; then
            fname=$(basename "$f")
            mount --bind "$f" "$TARGET_AUDIO_DIR/$fname"
        fi
    done
fi

# 3. Brightness Fix (Stock Narzo 30A lights module)
if [ -f "$FIX_DIR/odm/lib64/hw/lights.mt6768.so" ]; then
    if [ -d "/odm/lib64/hw" ]; then
        mount --bind "$FIX_DIR/odm/lib64/hw/lights.mt6768.so" /odm/lib64/hw/lights.mt6768.so
    fi
    if [ -d "/vendor/lib64/hw" ]; then
        mount --bind "$FIX_DIR/odm/lib64/hw/lights.mt6768.so" /vendor/lib64/hw/lights.mt6768.so
    fi
fi

# 4. HWC UI Abort Fix
if [ -f "$FIX_DIR/odm/lib64/hw/hwcomposer.mt6768.so" ]; then
    if [ -d "/odm/lib64/hw" ]; then
        mount --bind "$FIX_DIR/odm/lib64/hw/hwcomposer.mt6768.so" /odm/lib64/hw/hwcomposer.mt6768.so
    fi
    if [ -d "/vendor/lib64/hw" ]; then
        mount --bind "$FIX_DIR/odm/lib64/hw/hwcomposer.mt6768.so" /vendor/lib64/hw/hwcomposer.mt6768.so
    fi
fi

# 5. Realme Hardware Nodes & PowerHAL Permissions (prevents libPowerHal EACCES spam)
chmod 0666 /proc/touchpanel/game_switch_enable 2>/dev/null
chmod 0666 /proc/touchpanel/oppo_tp_limit_enable 2>/dev/null
chmod 0666 /proc/touchpanel/oppo_tp_direction 2>/dev/null
chmod 0666 /proc/touchpanel/double_tap_enable 2>/dev/null
chmod 0666 /sys/class/power_supply/usb/otg_switch 2>/dev/null
chmod 0664 /sys/module/primary_display/parameters/display_framerate_main 2>/dev/null
chmod 0666 /sys/module/ged/parameters/* 2>/dev/null
chmod 0666 /proc/cpufreq/* 2>/dev/null
chmod 0666 /proc/gpufreq/* 2>/dev/null
chmod 0666 /proc/ppm/* 2>/dev/null
chmod 0666 /proc/ppm/policy/* 2>/dev/null
chmod 0666 /sys/devices/system/cpu/eas/* 2>/dev/null
chmod 0666 /sys/devices/system/cpu/cpufreq/schedutil/* 2>/dev/null
chown system:system /proc/cpufreq/cpufreq_cci_mode /proc/cpufreq/cpufreq_power_mode /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null
chmod 0664 /proc/cpufreq/cpufreq_cci_mode /proc/cpufreq/cpufreq_power_mode /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null

# 5b. Initialize Realme FPS node
echo "60.0" > /dev/realme_fps
chmod 0666 /dev/realme_fps

# 5c. Fast Charge Current Restoration (BQ2589x 18W Clean)
echo 100 > /sys/module/oppo_bq2589x_charger/parameters/current_percent 2>/dev/null

# 6. Post-Boot System Initialization (Gestures, Permissions, IME, Display, GMS, PIF & Lightweight Watchdog)
(
    while [ "$(getprop sys.boot_completed)" != "1" ]; do
        sleep 1
    done

    # Grant Realme Settings overlay and secure settings permissions
    appops set com.realmeparts SYSTEM_ALERT_WINDOW allow 2>/dev/null
    pm grant com.realmeparts android.permission.WRITE_SECURE_SETTINGS 2>/dev/null

    PREF="/data/data/com.realmeparts/shared_prefs/com.realmeparts_preferences.xml"
    if [ -e /dev/.n30a_perf_v2_active ] || ([ -f "$PREF" ] && grep -qE '<boolean name="(smooth_scroll|game)" value="true"' "$PREF"); then
        echo 1 > /proc/touchpanel/game_switch_enable 2>/dev/null
        echo 0 > /proc/touchpanel/oppo_tp_limit_enable 2>/dev/null
        echo 1 > /proc/touchpanel/oppo_tp_direction 2>/dev/null
    fi

    # Re-apply hardware node & PowerHAL permissions post boot
    chmod 0666 /proc/touchpanel/game_switch_enable 2>/dev/null
    chmod 0666 /proc/touchpanel/oppo_tp_limit_enable 2>/dev/null
    chmod 0666 /proc/touchpanel/oppo_tp_direction 2>/dev/null
    chmod 0666 /proc/touchpanel/double_tap_enable 2>/dev/null
    chmod 0666 /sys/class/power_supply/usb/otg_switch 2>/dev/null
    chmod 0664 /sys/module/primary_display/parameters/display_framerate_main 2>/dev/null
    chown system:system /proc/cpufreq/cpufreq_cci_mode /proc/cpufreq/cpufreq_power_mode /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null
    chmod 0664 /proc/cpufreq/cpufreq_cci_mode /proc/cpufreq/cpufreq_power_mode /sys/module/ged/parameters/gx_force_cpu_boost 2>/dev/null

    # Wake Quickstep service
    am start-service -a android.intent.action.QUICKSTEP_SERVICE com.android.launcher3 2>/dev/null

    # Cycle navigation overlay to auto-bind SystemUI OverviewProxyService on first boot
    if [ ! -f "/data/system/.n30a_gestures_initialized" ]; then
        cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.threebutton 2>/dev/null
        sleep 1
        cmd overlay enable-exclusive --category com.android.internal.systemui.navbar.gestural 2>/dev/null
        mkdir -p /data/system 2>/dev/null
        touch /data/system/.n30a_gestures_initialized 2>/dev/null
    fi

    # Configure input method (prioritize Gboard if present, preserve user choice)
    GBOARD_IME="com.google.android.inputmethod.latin/com.android.inputmethod.latin.LatinIME"
    SIMPLE_IME="rkr.simplekeyboard.inputmethod/.latin.LatinIME"
    ime enable --user 0 "$SIMPLE_IME" 2>/dev/null
    if ime list -a -s 2>/dev/null | grep -q "$GBOARD_IME"; then
        ime enable --user 0 "$GBOARD_IME" 2>/dev/null
        CURRENT_IME=$(settings get secure default_input_method 2>/dev/null)
        if [ "$CURRENT_IME" = "null" ] || [ -z "$CURRENT_IME" ] || [ "$CURRENT_IME" = "$SIMPLE_IME" ]; then
            ime set "$GBOARD_IME" 2>/dev/null
            settings put secure default_input_method "$GBOARD_IME" 2>/dev/null
        fi
        settings put secure enabled_input_methods "${GBOARD_IME}:${SIMPLE_IME}" 2>/dev/null
    else
        CURRENT_IME=$(settings get secure default_input_method 2>/dev/null)
        if [ "$CURRENT_IME" = "null" ] || [ -z "$CURRENT_IME" ]; then
            ime set "$SIMPLE_IME" 2>/dev/null
            settings put secure default_input_method "$SIMPLE_IME" 2>/dev/null
        fi
        settings put secure enabled_input_methods "$SIMPLE_IME" 2>/dev/null
    fi
    settings put secure show_ime_with_hard_keyboard 1 2>/dev/null

    # 6b. Display color pipeline (SAFE MODE - N30A Display Color Fix)
    # Never push LiveDisplay 4x4 color matrix via SurfaceFlinger transaction 1015.
    setprop persist.sys.sf.color_saturation 1.0

    # 6c. Restore Google Services state
    gms_en=$(settings get secure gms_enabled 2>/dev/null)
    if [ "$gms_en" = "0" ]; then
        pm disable com.google.android.gms 2>/dev/null
        pm disable com.android.vending 2>/dev/null
        pm disable com.google.android.gsf 2>/dev/null
        am force-stop com.google.android.gms 2>/dev/null
        am force-stop com.android.vending 2>/dev/null
        am force-stop com.google.android.gsf 2>/dev/null
    else
        pm enable com.google.android.gms 2>/dev/null
        pm enable com.android.vending 2>/dev/null
        pm enable com.google.android.gsf 2>/dev/null
    fi

    # 6e. Play Integrity Fix (PIF): Seed working baseline & auto-sync imported pif.json
    mkdir -p /data/adb/modules 2>/dev/null
    chmod 0755 /data/adb 2>/dev/null
    chmod 0755 /data/adb/modules 2>/dev/null

    if [ ! -d /data/adb/modules/playintegrityfix ] && [ -d /system/etc/playintegrityfix ]; then
        cp -a /system/etc/playintegrityfix /data/adb/modules/playintegrityfix
        chmod 0755 /data/adb/modules/playintegrityfix
        chmod 0755 /data/adb/modules/playintegrityfix/*.sh 2>/dev/null
        chmod 0644 /data/adb/modules/playintegrityfix/module.prop 2>/dev/null
        chmod 0755 /data/adb/modules/playintegrityfix/zygisk 2>/dev/null
        chmod 0644 /data/adb/modules/playintegrityfix/zygisk/*.so 2>/dev/null
    fi

    CFG=$(settings get secure spoof_pif_config 2>/dev/null)
    case "$CFG" in ''|'null')
        if [ ! -f /data/adb/pif.json ]; then
            cat > /data/adb/pif.json << 'PIF_SEED'
{
  "BRAND": "google",
  "DEVICE": "komodo",
  "MODEL": "Pixel 9 Pro XL",
  "MANUFACTURER": "Google",
  "FINGERPRINT": "google/komodo_beta/komodo:CANARY/ZP11.260417.009/15372612:user/release-keys",
  "SECURITY_PATCH": "2026-04-05",
  "DEVICE_INITIAL_SDK_INT": "34"
}
PIF_SEED
            chmod 0644 /data/adb/pif.json
            settings put secure spoof_pif_config "$(cat /data/adb/pif.json)" 2>/dev/null
            CFG=$(cat /data/adb/pif.json 2>/dev/null)
        fi
        ;;
    esac

    case "$CFG" in ''|'null') ;; *)
        printf '%s\n' "$CFG" > /data/adb/pif.json
        chmod 0644 /data/adb/pif.json
        if [ -d /data/adb/modules/playintegrityfix ]; then
            cp /data/adb/pif.json /data/adb/modules/playintegrityfix/pif.json 2>/dev/null
            chmod 0644 /data/adb/modules/playintegrityfix/pif.json 2>/dev/null
            pifv() { printf '%s' "$CFG" | tr -d '\n' | sed -n 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | sed 's|\\/|/|g'; }
            FP=$(pifv FINGERPRINT)
            if [ -n "$FP" ]; then
                MFR=$(pifv MANUFACTURER); MDL=$(pifv MODEL); BRD=$(pifv BRAND)
                DEV=$(pifv DEVICE); SP=$(pifv SECURITY_PATCH); SDK=$(pifv DEVICE_INITIAL_SDK_INT)
                PROD=$(printf '%s' "$FP" | cut -d/ -f2)
                REL=$(printf '%s' "$FP" | cut -d: -f2 | cut -d/ -f1)
                ID=$(printf '%s' "$FP" | cut -d: -f2 | cut -d/ -f2)
                INCR=$(printf '%s' "$FP" | cut -d: -f2 | cut -d/ -f3)
                TYPE=$(printf '%s' "$FP" | cut -d: -f3 | cut -d/ -f1)
                TAGS=$(printf '%s' "$FP" | cut -d: -f3 | cut -d/ -f2)
                OUT=/data/adb/modules/playintegrityfix/custom.pif.prop
                {
                    echo "MANUFACTURER=${MFR:-Google}"
                    echo "MODEL=${MDL:-Pixel 9 Pro XL}"
                    echo "FINGERPRINT=$FP"
                    echo "BRAND=${BRD:-google}"
                    echo "PRODUCT=${PROD:-komodo_beta}"
                    echo "DEVICE=${DEV:-komodo}"
                    echo "RELEASE=${REL:-16}"
                    echo "ID=${ID}"
                    echo "INCREMENTAL=${INCR}"
                    echo "TYPE=${TYPE:-user}"
                    echo "TAGS=${TAGS:-release-keys}"
                    echo "SECURITY_PATCH=${SP:-2026-04-05}"
                    echo "DEVICE_INITIAL_SDK_INT=${SDK:-34}"
                    echo "spoofBuild=1"
                    echo "spoofProps=1"
                    echo "spoofProvider=1"
                    echo "spoofSignature=0"
                    echo "spoofVendingFinger=0"
                    echo "spoofVendingSdk=0"
                    echo "verboseLogs=0"
                } > "$OUT"
                chmod 0644 "$OUT"
            fi
            am force-stop com.google.android.gms 2>/dev/null
            am force-stop com.google.android.gms.unstable 2>/dev/null
        fi
        ;;
    esac

    # 7. Unified Screen-Aware Zero-Overhead Watchdog (Touch 180Hz, QuickStep, PIF Sync, Conditional FPS)
    touch /dev/realme_fps 2>/dev/null
    chmod 0666 /dev/realme_fps 2>/dev/null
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

        # Conditional 180Hz touchpanel keepalive (NEVER sets perf_profile=1 or locks GPU/PPM!)
        if [ -e /dev/.n30a_perf_v2_active ] || ([ -f "$PREF" ] && grep -q '<boolean name="smooth_scroll" value="true"' "$PREF"); then
            TP_G=""
            read -r TP_G < /proc/touchpanel/game_switch_enable 2>/dev/null
            [ "$TP_G" != "1" ] && echo 1 > /proc/touchpanel/game_switch_enable 2>/dev/null
            [ "$(cat /proc/touchpanel/oppo_tp_limit_enable 2>/dev/null | grep -o '[0-9]' | head -n 1)" != "0" ] && echo 0 > /proc/touchpanel/oppo_tp_limit_enable 2>/dev/null
            [ "$(cat /proc/touchpanel/oppo_tp_direction 2>/dev/null | grep -o '[0-9]' | head -n 1)" != "1" ] && echo 1 > /proc/touchpanel/oppo_tp_direction 2>/dev/null
        fi

        # Check QuickStep & PIF sync every ~30s while screen is ON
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

        # ONLY poll FPS if RealmeParts fps_info overlay is explicitly enabled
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
