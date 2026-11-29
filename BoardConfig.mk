#
# Copyright (C) 2023 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/haotian
KERNEL_PATH := $(DEVICE_PATH)-kernel

# Inherit from sm8750-common
include device/xiaomi/sm8750-common/BoardConfigCommon.mk

# Assert
TARGET_OTA_ASSERT_DEVICE := haotian

# Keep the read-only dynamic partitions on ext4 and share identical blocks
BOARD_EXT4_SHARE_DUP_BLOCKS := true

# Sepolicy
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor
SYSTEM_EXT_PUBLIC_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/system_ext/public
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/system_ext/private

# Display
TARGET_SCREEN_DENSITY := 560

# Kernel & Dtb/o (prebuilt OS4.0.4.0.XOBCNXM 6.6.118 GKI)
#
# NOTE (2026-11-29): Xiaomi's ABL enforces the boot image *header*
# os_patch_level >= the device's security-patch-level (2026-10-01).  The
# official 6.6.118 boot.img ships with os_patch_level=None and is rejected
# with an immediate fastboot fallback.  sm8750-common/BoardConfigCommon.mk
# sets BOOT_SECURITY_PATCH := 2026-10-01 so our built boot.img carries
# SPL 2026-10 and boots.  For flashing the *stock* kernel use
# tools/flash-stock-kernel.sh, which repacks the prebuilt kernel with the
# right SPL + AVB rollback index.  See RESUME.md §十三.
BOARD_PREBUILT_DTBOIMAGE := $(KERNEL_PATH)/dtbo.img
BOARD_PREBUILT_DTBIMAGE_DIR := $(KERNEL_PATH)/dtb

TARGET_NO_KERNEL_OVERRIDE := true
PRODUCT_COPY_FILES += \
    $(KERNEL_PATH)/kernel:kernel

# Kernel modules (OS4.0.4.0.XOBCNXM)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES := $(wildcard $(KERNEL_PATH)/vendor_ramdisk/*.ko)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(strip $(shell cat $(KERNEL_PATH)/vendor_ramdisk/modules.load))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := $(strip $(shell cat $(KERNEL_PATH)/vendor_ramdisk/modules.load.recovery))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_BLOCKLIST_FILE := $(KERNEL_PATH)/vendor_ramdisk/modules.blocklist
BOARD_DO_NOT_STRIP_VENDOR_RAMDISK_MODULES := true

BOARD_VENDOR_KERNEL_MODULES := $(wildcard $(KERNEL_PATH)/vendor_dlkm/*.ko)
BOARD_VENDOR_KERNEL_MODULES_LOAD := $(strip $(shell cat $(KERNEL_PATH)/vendor_dlkm/modules.load))
BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE := $(KERNEL_PATH)/vendor_dlkm/modules.blocklist
BOARD_DO_NOT_STRIP_VENDOR_MODULES := true

PRODUCT_COPY_FILES += \
    $(call find-copy-subdir-files,*,$(KERNEL_PATH)/system_dlkm/lib/modules/6.6.118-android15-8-gf72a02f47f4b-abogki551678766-4k/,$(TARGET_COPY_OUT_SYSTEM_DLKM)/lib/modules/6.6.118-android15-8-gf72a02f47f4b-abogki551678766-4k)

# Properties
TARGET_ODM_PROP += $(DEVICE_PATH)/configs/properties/odm.prop
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/configs/properties/product.prop
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/configs/properties/system.prop

# MiuiCamera (verified Android 17 tree)
include device/xiaomi/haotian-miuicamera/BoardConfig.mk

# Inherit from the proprietary version
include vendor/xiaomi/haotian/BoardConfigVendor.mk

# Keep system/system_ext/product/vendor on ext4, but store odm compressed:
# odm alone is ~4.8 GiB of stock Xiaomi blobs, and EROFS brings it to ~3.5 GiB
# so the whole image set fits the stock 11 GiB super. fstab.qcom already
# carries an erofs entry for /odm.
BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := erofs
