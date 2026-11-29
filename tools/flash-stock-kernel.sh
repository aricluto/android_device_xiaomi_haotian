#!/bin/bash
# Flash the "stock 6.6.118 kernel + stock vendor_dlkm/system_dlkm + our 5 partitions"
# working combo that boots uwuAOSP with working speaker.
#
# Usage: tools/flash-stock-kernel.sh [stock-dir] [out-dir]
#   stock-dir : dir with official vendor_boot.img init_boot.img dtbo.img recovery.img
#               (default ~/h17/dump)
#   out-dir   : build output dir (default ../../../../out/target/product/haotian)
#
# Why boot.img is repacked: the official 6.6.118 kernel boot image has
# os_patch_level=None.  Xiaomi's ABL enforces boot header SPL >= device
# security-patch-level (2026-10-01) and sends the device straight to fastboot
# otherwise.  See RESUME.md §十三.
set -euo pipefail

THIS=$(cd "$(dirname "$0")" && pwd)
DEV=$(cd "$THIS/.." && pwd)
ROOT=$(cd "$DEV/../../../" && pwd)          # uwu/
STOCK_DIR=${1:-$HOME/h17/dump}
OUT=${2:-$ROOT/out/target/product/haotian}
KDIR=$DEV/../haotian-kernel
WORK=${TMPDIR:-/tmp}/haotian-flash
mkdir -p "$WORK"

FB=${FB:-fastboot}
AVB=$ROOT/out/host/linux-x86/bin/avbtool
MKB=$ROOT/out/host/linux-x86/bin/mkbootimg
SIZE_BOOT=100663296
SPL=2026-10
ROLLBACK=1790812800

test -f "$KDIR/kernel" || { echo "missing $KDIR/kernel"; exit 1; }

echo "== 1. build boot.img with SPL $SPL / rollback $ROLLBACK"
$MKB --header_version 4 --kernel "$KDIR/kernel" \
    --os_version 17.0.0 --os_patch_level "$SPL" \
    --output "$WORK/boot.img"
$AVB add_hash_footer --image "$WORK/boot.img" --partition_name boot \
    --partition_size "$SIZE_BOOT" \
    --key "$ROOT/vendor/uwu-priv/keys/avb.pem" --algorithm SHA256_RSA4096 \
    --rollback_index "$ROLLBACK"

# vbmeta_system with flags=3 (verification/verity off) signed with testkey,
# matching the chain descriptor of our built vbmeta.img.
$AVB make_vbmeta_image --flags 3 --algorithm SHA256_RSA4096 \
    --key "$ROOT/external/avb/test/data/testkey_rsa4096.pem" \
    --output "$WORK/vbmeta_system_f3.img"

echo "== 2. bootloader: flash stock chain"
$FB flash boot "$WORK/boot.img"
$FB flash vendor_boot "$STOCK_DIR/vendor_boot.img"
$FB flash dtbo "$STOCK_DIR/dtbo.img"
$FB flash init_boot "$STOCK_DIR/init_boot.img"
$FB flash recovery "$STOCK_DIR/recovery.img"
$FB flash vbmeta "$OUT/vbmeta.img"
$FB flash vbmeta_system "$WORK/vbmeta_system_f3.img"

echo "== 3. flash super (our system/vendor/product/odm/system_ext)"
$FB flash super "$OUT/super.img"

echo "== 4. fastbootd: restore stock vendor_dlkm/system_dlkm"
$FB reboot fastboot
sleep 20
$FB flash vendor_dlkm "$STOCK_DIR/../device-backup-20261125/stock-vendor_dlkm.img" 2>/dev/null || \
    echo "!! stock-vendor_dlkm.img not found, keep current"
$FB flash system_dlkm "$STOCK_DIR/../device-backup-20261125/stock-system_dlkm.img" 2>/dev/null || \
    echo "!! stock-system_dlkm.img not found, keep current"

echo "== 5. wipe data and reboot"
$FB erase userdata || true
$FB erase metadata || true
$FB reboot
echo "done. verify: adb shell uname -r  -> 6.6.118-...; speaker should work."
