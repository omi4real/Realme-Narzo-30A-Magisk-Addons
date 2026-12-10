<div align="center">

# Realme Narzo 30A (RMX3171) - Magisk Addons Suite

[![Device](https://img.shields.io/badge/Device-Realme_Narzo_30A_(RMX3171)-blue?style=flat-square&logo=android)](https://github.com/omi4real/Realme-Narzo-30A-RMX3171-keepQASSA-Unofficial)
[![SoC](https://img.shields.io/badge/SoC-MediaTek_Helio_G85-orange?style=flat-square)](https://www.mediatek.com)
[![Platform](https://img.shields.io/badge/Root-Magisk_/_KernelSU_/_APatch-brightgreen?style=flat-square)](https://github.com/topjohnwu/Magisk)
[![Companion ROM](https://img.shields.io/badge/ROM-%23keepQASSA-black?style=flat-square&logo=github)](https://github.com/omi4real/Realme-Narzo-30A-RMX3171-keepQASSA-Unofficial)
[![Status](https://img.shields.io/badge/Status-Verified_/_Daily_Driver-success?style=flat-square)]()
[![Maintainer](https://img.shields.io/badge/Maintainer-omi4real-blueviolet?style=flat-square)](https://github.com/omi4real)
[![License](https://img.shields.io/badge/License-Apache_2.0-blue?style=flat-square)](./LICENSE)

A curated suite of hardware-calibrated root modules built and tuned specifically for the **Realme Narzo 30A (`RMX3171`)** running Android 10 (#keepQASSA).

Companion repository to the official [**Realme Narzo 30A #keepQASSA ROM Port**](https://github.com/omi4real/Realme-Narzo-30A-RMX3171-keepQASSA-Unofficial).

[**Downloads**](#downloads) • [**Modules Overview**](#modules-overview) • [**Technical Architecture**](#technical-architecture) • [**Flashing Instructions**](#flashing-instructions) • [**Terminal Preview**](#terminal-preview) • [**Credits**](#credits)

</div>

---

> [!IMPORTANT]
> **Compatibility & Target Platform:** These modules are engineered and hardware-tested specifically for the **Realme Narzo 30A (`RMX3171`)** powered by the **MediaTek Helio G85 (`MT6769Z`)** running **[#keepQASSA Android 10](https://github.com/omi4real/Realme-Narzo-30A-RMX3171-keepQASSA-Unofficial)**. Flashing on other devices or unsupported ROMs is neither tested nor supported.

---

<a id="modules-overview"></a>
## 📦 Modules Overview

| Module Deliverable | Target Subsystems | Key Capabilities |
| :--- | :--- | :--- |
| **[🔊 1. Ultimate Audio Boost](#1-ultimate-audio-boost-v20)** | MediaTek MT6358 Codec & SIA8101 Amp | +15 dB analog line-out uncap, +6 dB earpiece boost, ringtone-grade DRC makeup gain, WideSound filter expansion, persistent ALSA mixer register lock. |
| **[⚡ 2. System & UI Enhancements](#2-system--ui-enhancements-v31)** | Framework, Settings, Launcher, Touch | Multi Audio Focus concurrent playback in Settings, responsive fast-motion launcher tap-drop fix, 180Hz touch polling, v2.0-aligned standalone tuning with smart handoff. |
| **[🚀 3. Performance Engine](#3-performance-engine-v20)** | CPU, GPU, SF, LMKD, ZRAM, I/O, Watchdog | Full-stack RMX3171 fluidity & reliability engine: unlocked 299-1000 MHz GPU, fixed PowerHAL/PPM, 1ms SF VSync, PSI LMKD, 75% LZ4 ZRAM, Deadline 256KB I/O, zero-fork watchdogs. |

---

<a id="technical-architecture"></a>
## 🔬 Technical Architecture & Deep Dive

### 1. Ultimate Audio Boost (v2.0)
* **Directory:** `audio_boost/`
* **Deliverable:** `N30A_AudioBoost_Magisk.zip`
* **Hardware Target:** MediaTek MT6769Z (Helio G85), MT6358 PMIC Codec, and SI-INTECH SIA8101 Class-D Speaker Amplifier.

#### Architectural Bottlenecks Solved
Stock Realme UI 1.0 clamped audio volume through multiple redundant software and hardware bottlenecks:
1. **Analog Codec Attenuation (`PlaybackVolAna_AudioParam.xml`):** Stock set `speaker_pga = 15` (-7 dB attenuation). Baseline vendor set `7` (+1 dB).
2. **Volume Curve Clamping (`VolumeGainMap_AudioParam.xml`):** `param_id="3"` (`SPK_LO`) hard-coded `dl_total_gain` and `dl_analog_gain` to `-1 dB` maximum across all 40 volume steps, overriding higher user settings.
3. **Music DRC Bypass (`PlaybackDRC_AudioParam.xml`):** Ringtones received full dynamic range compression (`DRC_Gn = 6144`), while music playback had zero dynamic makeup gain (`DRC_Gn = 0`), making media volume sound muffled compared to ringtones.
4. **Hardware Notch Filtering (`PlaybackACF_AudioParam.xml`):** An aggressive notch filter (`bes_loudness_L_bpf_gain = -1023`) heavily attenuated 300 Hz vocal frequencies, while WideSound gain was disabled (`WS_Gain_Max = 0x0`).
5. **Runtime Gain Reset:** During Android initialization, `AudioMTKGainController::setVoiceVolume` reset ALSA line-out gain registers to index `11` (-3 dB).

#### The 5-Pillar Calibration
* **Analog Line-Out Boost (+8 dB MAX):** Uncaps `speaker_pga` to index `0` (+8 dB analog headroom, a **+15 dB increase** over stock OEM).
* **In-Call Earpiece Boost (+6 dB):** Sets `receiver_pga` to index `2` for crystal-clear call audio.
* **VolumeGainMap Uncap:** Unlocks positive analog and total gain curves up to +8 dB in `SPK_LO`.
* **Digital Dynamic Range (+8 dB):** Unlocks positive digital gain steps up to +8 dB in `PlaybackVolDigi`.
* **Ringtone-Grade DRC Makeup:** Injects 6144 makeup gain and Sub-Band expansion into music playback.
* **Acoustic Filter Relaxation:** Removes the -1023 notch filter and enables `bes_loudness_WS_Gain_Max = 0x8` (+8 dB WideSound).
* **Late-Start Mixer Lock Daemon:** Bundles a static `tinymix` binary in `service.sh` that explicitly locks ALSA hardware registers (`Lineout_PGAL_GAIN = 0`, `ADDA_DL_GAIN = 65535`) after Android boot to prevent framework overrides.

---

### 2. System & UI Enhancements (v3.1)
* **Directory:** `system_enhancements/`
* **Deliverable:** `N30A_System_Enhancements_Magisk.zip`
* **Subsystems Patched:** `services.jar`, `Settings.apk`, `Launcher3QuickStep.apk`, `RealmeParts.apk`, Kernel sysfs.

#### Key Enhancements
* **🎵 Multi Audio Focus Framework (`services.jar`):**
  - Smali hook inside `com.android.server.audio.MediaFocusControl` skips `propagateFocusLossFromGain_syncAf` when `multi_audio_focus_enabled=1`.
  - Enables **simultaneous audio playback** across apps (e.g. YouTube app and Brave Browser playing together, podcast while navigating, or gaming with background music).
  - Priority protection preserved: incoming phone calls and alarms (`enteringRingOrCall`) immediately preempt background audio.
* **⚙️ KeepQassa Miscellaneous Toggle (`Settings.apk`):**
  - Injected `SystemSettingSwitchPreference` (`multi_audio_focus_enabled`) in `#keepQASSA -> Miscellaneous` directly below *"Show app volume"*.
  - Instant on-the-fly toggling between multi-audio and stock Android audio arbitration.
* **⚡ Responsive Fast-Motion Launcher (`Launcher3QuickStep.apk`):**
  - Bypasses `isFinishedSwitchingState()` in `ItemClickHandler.smali` to eliminate dropped/ignored app taps during homescreen transition animations.
  - Whitelists `android.permission.STOP_APP_SWITCHES` for instant zero-latency app launches.
* **🖐️ 180Hz Touch Sampling Suite (`RealmeParts.apk`):**
  - Provides a clean *"Smooth scrolling"* switch under `Realme Parts -> Display`.
  - Toggles `/proc/touchpanel/game_switch_enable` (180Hz high-frequency touch polling) and disables Oppo kernel touch throttling limits (`/proc/touchpanel/oppo_tp_limit_enable = 0`).
* **🚀 Smart-Handoff Kernel Fluidity Hook (`service.sh`):**
  - Automatically yields to **N30A Performance Engine v2.0** when both modules are installed (zero boot races or duplicate writes).
  - When flashed standalone, applies full v2.0-aligned PowerHAL permissions, unlocked 299-1000 MHz Mali-G52 GPU DVFS, Hybrid EAS+HMP with 500us/20000us Schedutil, UI pipeline `top-app` cpuset pinning, ZRAM/memcg swappiness (`100/0`), eMMC Deadline (`256KB` RA, `nr_requests=64`), 180Hz touch polling, and `0.75x` animations.

---

### 3. Performance Engine (v2.0)
* **Directory:** `performance_engine/`
* **Deliverable:** `N30A_Performance_Engine_Magisk.zip`
* **Size:** ~19 KB
* **Target:** Helio G85 (`MT6769Z`) PowerHAL, Mali-G52 MC2, SurfaceFlinger, Android 10 LMKD, ZRAM, eMMC 5.1, ART Runtime, and Watchdog Architecture.

#### Root Causes Fixed vs v1.0 / Stock ROM
1. **Eliminated Stock Thermal & Polling Regressions (`n30a_fixes.sh` & `perf_profile.sh`):**
   - Decoupled 180Hz touch polling from `perf_profile=1`, cleared invalid Helio G90 floor writes (`1866000`/`1796000`), re-enabled MediaTek PPM thermal/deep-sleep protection, and kept `cpufreq_power_mode=0` so both Daily and Game profiles stay thermally safe.
   - Replaced heavy 1s/5s subshell polling and background `dumpsys SurfaceFlinger` spam with a single-instance, screen-aware zero-fork watchdog (only reads FPS when RealmeParts FPS overlay is enabled).
2. **Unlocked Full 299-1000 MHz Mali-G52 GPU DVFS & Fixed PowerHAL:**
   - Replaced stock `823 MHz` static GPU lock with true dynamic scaling from **299 MHz** (-63.7% idle clock) up to **1000 MHz** peak load (+21.5% headroom).
   - Fixed `post-fs-data` + boot ownership (`chown system:system`, `chmod 0664`) on `cpufreq_cci_mode`, `cpufreq_power_mode`, and `gx_force_cpu_boost`, eliminating `libPowerHal: Permission denied` failures.
3. **1ms SurfaceFlinger VSync & Display Pipeline `top-app` Pinning:**
   - Tuned VSync phase offsets to `1000000 ns / 1000000 ns` (resolving the stock `2ms/6ms` 4ms frame collision), opened `/dev/cpuset/audio-app/cpus` to `0-7`, and pinned `surfaceflinger`, `hwcomposer`, and `com.android.systemui` to `top-app` cpuset & SchedTune.
4. **Android 10 PSI LMKD + OOM-Safe 75% LZ4 ZRAM + Tuned `vm`/`memcg`:**
   - Enabled genuine Android 10 PSI `lmkd` monitoring (`ro.lmk.use_psi=true`, `ro.lmk.use_minfree_levels=false`, `swap_free_low_percentage=15`).
   - Replaced broken ZRAM scripts with an OOM-guarded dynamic 75% `lz4` setup (2.84 GB on 4GB SKU / 2.0 GB floor on 3GB SKU), `vm.swappiness=100`, `vm.direct_swappiness=0`, and aligned `memcg` (`100/100/80`).
5. **Empirically Verified eMMC 5.1 Deadline 256KB + ART JIT Profiles:**
   - Selected via 5-candidate x 3-trial storage benchmarking: `deadline` with `read_ahead_kb=256`, `nr_requests=64`, `rq_affinity=2`, `iostats=0`, `zram0` `ra=0`, `dm-*` `ra=128`.
   - Enabled ART JIT profile-guided compilation (`dalvik.vm.usejitprofiles=true`, `pm.dexopt.bg-dexopt=speed-profile`) and suppressed verbose vendor telephony debug logcat spam while keeping `W/E/F` logs intact.

#### Verified RMX3171 Benchmark Gains (keepQASSA Baseline vs v2.0 Final)

| Metric | Stock Baseline | Performance Engine v2.0 | Verified Gain |
| :--- | :--- | :--- | :--- |
| **SurfaceFlinger Missed Frames (UI Test)** | 261 frames | **0 frames** | **-100.0%** |
| **Warm Switch Major Page Faults (`pgmajfault`)** | 3,821 | **102** | **-97.3%** |
| **Warm Switch ZRAM Swap-Ins (`pswpin`)** | 3,810 | **98** | **-97.4%** |
| **SystemUI Notification Shade Jank** | 25.73% | **16.76%** | **-34.9%** |
| **Sequential Write (32MB + `fsync`)** | 105.94 MB/s | **136.30 MB/s** | **+28.7%** |
| **Sync 4KB Random Write (`fsync` IOPS)** | 76.2 IOPS | **85.1 IOPS** | **+11.7%** |
| **Warm App Switch Latency (Mean)** | 68.3 ms | **56.9 ms** | **-16.7%** |
| **Idle Display Stack CPU (HWC + SF ticks/15s)** | 260 + 243 | **206 + 174** | **-20.8% / -28.4%** |
| **Mali-G52 GPU DVFS Range (Idle / Peak)** | 823 / 823 MHz | **299 / 1000 MHz** | **-63.7% idle / +21.5% peak** |
| **8-App Sustained Multitask Soak Retention** | N/A | **8 / 8 PIDs kept (0 OOM kills)** | **100% retained** |

---

<a id="terminal-preview"></a>
## 📟 Terminal Flashing Preview

Both modules feature a clean, minimal ASCII art banner designed strictly under 38 columns to render without line-wrapping on any mobile terminal:

```text
    _   _ _____ ___    _   
   | \ | |___ // _ \  / \  
   |  \| | |_ \ | | |/ _ \ 
   | |\  |___) | |_| / ___ \ 
   |_| \_|____/\___//_/   \_\
 
  ==================================
      Realme Narzo 30A (RMX3171)    
        Created by @omi4real        
  ==================================
  -> N30A Performance Engine v2.0   
  ----------------------------------
- Unlocking 299-1000MHz GPU & PPM
- Fixing PowerHAL & Schedutil/EAS
- 1ms SurfaceFlinger VSync Pacing
- Android 10 PSI LMKD & 75% LZ4 ZRAM
- ART JIT Profiles & GC Fluidity
- eMMC 5.1 Deadline 256KB I/O
- Zero-Overhead Watchdogs & 180Hz TP
  ----------------------------------
- Done! Reboot to activate v2.0.
```

---

<a id="downloads"></a>
## 📥 Downloads & Verified Checksums

| Module ZIP Package | File Size | MD5 Checksum | SHA-256 Checksum |
| :--- | :--- | :--- | :--- |
| **`N30A_AudioBoost_Magisk.zip`** | ~299 KB | `ca42cfa46518f99a12c3e31ef734c0fc` | `03ba5ee230e851caacae0f8b53b38f1f37adcd6a2261f09c79813e8a214b4c37` |
| **`N30A_Performance_Engine_Magisk.zip`** | ~19 KB | `47a66a8d881b34eb0854bc4ea9f846a0` | `eeb8194a6bc863d68762f0e2901abe2b7da99fef532046f7fac60ec664edad87` |
| **`N30A_System_Enhancements_Magisk.zip`** | ~37.1 MB | `d265ac266edec20a89ed45704ee8ee22` | `3bf11f21e835693d395e1a151abb2f212a94428c9db6d031c7c8f6d7ecccec4b` |

---

<a id="flashing-instructions"></a>
## 📲 Installation Instructions

> [!NOTE]
> **Flashing Method:** Installation is exclusively recommended and tested via the **Magisk App**. Flashing root modules through custom recovery (TWRP / OrangeFox) is not recommended and unsupported.

1. Download the desired module `.zip` from [**Releases**](https://github.com/omi4real/Realme-Narzo-30A-Magisk-Addons/releases) to your internal device storage.
2. Open the **Magisk App** and navigate to the **Modules** tab.
3. Tap **Install from storage** and select the `.zip` file.
4. Verify the terminal flashing output and wait for the installer to finish.
5. Tap **Reboot**.

---

<a id="credits"></a>
## 🌟 Credits & Acknowledgements

- **Lead Developer & Maintainer:** **[omi4real](https://github.com/omi4real)**
- **Hardware Target:** Realme Narzo 30A (`RMX3171`) / MediaTek Helio G85 (`MT6769Z`)
- **ROM Companion Base:** [#keepQASSA Android 10](https://github.com/omi4real/Realme-Narzo-30A-RMX3171-keepQASSA-Unofficial)
- **Root Framework:** [John Wu](https://github.com/topjohnwu) for Magisk

---

<div align="center">
Made with ❤️ for the Realme Narzo 30A Community.
</div>
