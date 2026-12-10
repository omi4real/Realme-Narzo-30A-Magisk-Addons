#!/system/bin/sh
# N30A Performance Engine v2.0 - Dynamic OOM-Safe 75% LZ4 ZRAM Setup

MEM_KB=$(awk '/MemTotal:/{print $2}' /proc/meminfo 2>/dev/null)
[ -z "$MEM_KB" ] && MEM_KB=3875464

# 75% of MemTotal clamped to [2048 MB, 3072 MB], 4096-byte aligned (64-bit safe via awk)
TARGET_BYTES=$(awk -v kb="$MEM_KB" 'BEGIN {
    mb = int(kb * 0.75 / 1024);
    if (mb < 2048) mb = 2048;
    if (mb > 3072) mb = 3072;
    printf "%.0f", int((mb * 1048576) / 4096) * 4096;
}')

CUR_ALGO=$(cat /sys/block/zram0/comp_algorithm 2>/dev/null)
CUR_SIZE=$(cat /sys/block/zram0/disksize 2>/dev/null)
SWAP_ACTIVE=$(grep -c '/dev/block/zram0' /proc/swaps 2>/dev/null || echo 0)

NEED_RECONF=$(awk -v algo="$CUR_ALGO" -v cur="${CUR_SIZE:-0}" -v tgt="$TARGET_BYTES" -v act="$SWAP_ACTIVE" 'BEGIN {
    if (act > 0 && index(algo, "[lz4]") > 0 && cur >= tgt - 67108864) print 0;
    else print 1;
}')

if [ "$NEED_RECONF" = "1" ]; then
    DO_CONF=1
    if [ "$SWAP_ACTIVE" -gt 0 ]; then
        MEM_AVAIL_KB=$(awk '/MemAvailable:/{print $2}' /proc/meminfo 2>/dev/null)
        SWAP_USED_KB=$(awk '/\/dev\/block\/zram0/{print $4}' /proc/swaps 2>/dev/null)
        CAN_SWAPOFF=$(awk -v av="${MEM_AVAIL_KB:-0}" -v used="${SWAP_USED_KB:-0}" 'BEGIN {
            if (av > used + 524288) print 1; else print 0;
        }')
        if [ "$CAN_SWAPOFF" = "1" ]; then
            swapoff /dev/block/zram0 2>/dev/null || DO_CONF=0
        else
            DO_CONF=0
        fi
    fi

    if [ "$DO_CONF" = "1" ]; then
        echo 1 > /sys/block/zram0/reset 2>/dev/null || true
        echo lz4 > /sys/block/zram0/comp_algorithm 2>/dev/null || true
        echo "$TARGET_BYTES" > /sys/block/zram0/disksize 2>/dev/null || true
        mkswap /dev/block/zram0 >/dev/null 2>&1 || true
        swapon -d -p 100 /dev/block/zram0 2>/dev/null || swapon /dev/block/zram0 2>/dev/null || true
    fi
fi

# Zero readahead & clean ZRAM VM defaults
echo 0 > /sys/block/zram0/queue/read_ahead_kb 2>/dev/null || true
echo 0 > /sys/block/zram0/queue/iostats 2>/dev/null || true
echo 0 > /sys/block/zram0/queue/add_random 2>/dev/null || true
echo 0 > /proc/sys/vm/page-cluster 2>/dev/null || true
echo false > /sys/kernel/mm/swap/vma_ra_enabled 2>/dev/null || true
echo 100 > /proc/sys/vm/swappiness 2>/dev/null || true
echo 0 > /proc/sys/vm/direct_swappiness 2>/dev/null || true
