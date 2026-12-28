#
# Copyright (C) 2023 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/haotian

# Allow skipping recovery image (and kernel compilation) during DSU-only builds
ifeq ($(DSU_NO_KERNEL),true)
TARGET_NO_RECOVERY := true
endif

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

# Kernel & Dtb/o (Sponmer SM8750 OSS 6.6.163)
#
# NOTE: Xiaomi's ABL enforces the boot image header os_patch_level >= the
# device's security-patch-level (2026-10-01). sm8750-common/BoardConfigCommon.mk
# sets BOOT_SECURITY_PATCH := 2026-10-01 so our built boot.img carries
# SPL 2026-10 and boots.
TARGET_KERNEL_CONFIG += vendor/haotian_perf.config

BOARD_KERNEL_CMDLINE += \
    swinfo.fingerprint=haotian:15/OS4.0.5.0.XOBCN:user \
    mtdoops.fingerprint=haotian:15/OS4.0.5.0.XOBCN:user \
    bootmonitor.fingerprint=haotian:15/OS4.0.5.0.XOBCN:user

# Kernel modules (haotian overrides & additions)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(strip $(shell cat $(TARGET_KERNEL_SOURCE)/modules.list.msm.haotian))
BOARD_VENDOR_KERNEL_MODULES_LOAD += $(strip $(shell cat $(DEVICE_PATH)/modules.load))

# Properties
TARGET_ODM_PROP += $(DEVICE_PATH)/configs/properties/odm.prop
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/configs/properties/product.prop
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/configs/properties/system.prop

# MiuiCamera (verified Android 17 tree)
include device/xiaomi/haotian-miuicamera/BoardConfig.mk

# VINTF (StrongBox manifests are haotian-specific)
DEVICE_MANIFEST_SUN_FILES += \
    vendor/xiaomi/haotian/proprietary/vendor/etc/vintf/manifest/android.hardware.security.keymint-service.strongbox-thales.xml \
    vendor/xiaomi/haotian/proprietary/vendor/etc/vintf/manifest/android.hardware.security.sharedsecret-service.strongbox-thales.xml

# Inherit from the proprietary version
include vendor/xiaomi/haotian/BoardConfigVendor.mk

# Keep system/system_ext/product/vendor on ext4, but store odm compressed:
# odm alone is ~4.8 GiB of stock Xiaomi blobs, and EROFS brings it to ~3.5 GiB
# so the whole image set fits the stock 11 GiB super. fstab.qcom already
# carries an erofs entry for /odm.
BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := erofs
