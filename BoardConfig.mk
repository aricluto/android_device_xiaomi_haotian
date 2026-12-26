#
# Copyright (C) 2023 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/haotian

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
ifeq ($(TARGET_BUILD_VARIANT),user)
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor_user
endif

# Display
TARGET_SCREEN_DENSITY := 560

# Kernel: prebuilt (see kernel/kernel-platform.mk)
include device/xiaomi/haotian/kernel/kernel-platform.mk

BOARD_KERNEL_CMDLINE += \
    swinfo.fingerprint=haotian:15/OS4.0.5.0.XOBCN:user \
    mtdoops.fingerprint=haotian:15/OS4.0.5.0.XOBCN:user \
    bootmonitor.fingerprint=haotian:15/OS4.0.5.0.XOBCN:user

# NOTE: Xiaomi's ABL enforces the boot image header os_patch_level >= the
# device's security-patch-level (2026-10-01). sm8750-common/BoardConfigCommon.mk
# sets BOOT_SECURITY_PATCH := 2026-10-01 so our built boot.img carries
# SPL 2026-10 and boots.

# Properties
TARGET_ODM_PROP += $(DEVICE_PATH)/configs/properties/odm.prop
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/configs/properties/product.prop
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/configs/properties/system.prop

# MiuiCamera (verified Android 17 tree)
include device/xiaomi/haotian-miuicamera/BoardConfig.mk

# VINTF (haotian-specific audio & StrongBox manifests)
DEVICE_MANIFEST_SUN_FILES += \
    device/xiaomi/haotian/configs/vintf/manifest_audiocorehal_default.xml \
    device/xiaomi/haotian/configs/vintf/manifest_audio_qti_services.xml \
    device/xiaomi/haotian/configs/vintf/audioeffectservice_qti.xml \
    vendor/xiaomi/haotian/proprietary/vendor/etc/vintf/manifest/android.hardware.security.keymint-service.strongbox-thales.xml \
    vendor/xiaomi/haotian/proprietary/vendor/etc/vintf/manifest/android.hardware.security.sharedsecret-service.strongbox-thales.xml
# StrongBox fragments are installed through PRODUCT_COPY_FILES. The blob
# lib_android_keymaster_keymint_utils conflicts with the platform keymint (V3 vs V4),
# so StrongBox stays declared but its implementation library is not packaged.

# Inherit from the proprietary version
include vendor/xiaomi/haotian/BoardConfigVendor.mk

# Keep system/system_ext/product/vendor on ext4, but store odm compressed:
# odm alone is ~4.8 GiB of stock Xiaomi blobs, and EROFS brings it to ~3.5 GiB
# so the whole image set fits the stock 11 GiB super. fstab.qcom already
# carries an erofs entry for /odm.
BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := erofs

# Bring-up: allow missing required modules while the tree is being adapted
BUILD_BROKEN_MISSING_REQUIRED_MODULES := true
