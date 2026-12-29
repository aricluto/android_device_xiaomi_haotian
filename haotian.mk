#
# Copyright (C) 2024 The Android Open Source Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Neoteric/QCOM common needs this before the product config is parsed
TARGET_BOARD_PLATFORM := sun
TARGET_COMMON_QTI_COMPONENTS += perf

# Inherit from products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Bringup debug: keep adbd available before the framework is healthy on non-user builds.
ifneq ($(TARGET_BUILD_VARIANT),user)
WITH_ADB_INSECURE := true
endif

# Inherit Neoteric product configuration.
$(call inherit-product, vendor/neoteric/target/product/neoteric-target.mk)

# Inherit from haotian device.
$(call inherit-product, device/xiaomi/haotian/device.mk)

# Google Messages (PrebuiltBugle) removed; Fossify Messages is the default SMS app.
PRODUCT_PACKAGES -= PrebuiltBugle

ifneq ($(TARGET_BUILD_VARIANT),user)
PRODUCT_PRODUCT_PROPERTIES += \
    ro.adb.secure=0
endif

## Device identifier
PRODUCT_DEVICE := haotian
PRODUCT_NAME := haotian
PRODUCT_BRAND := Xiaomi
PRODUCT_MODEL := Xiaomi 15 Pro
PRODUCT_MANUFACTURER := Xiaomi

PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="haotian-user 17 CP2A.260605.016 OS4.0.5.0.XOBCNXM release-keys" \
    BuildFingerprint=Xiaomi/haotian/miproduct:17/CP2A.260605.016/OS4.0.5.0.XOBCNXM:user/release-keys \
    DeviceProduct=haotian \
    SystemName=haotian

# GMS
PRODUCT_GMS_CLIENTID_BASE := android-xiaomi

# Maps and Gmail are removed from vendor/pixel/gms/common/common-vendor.mk so
# they are not preinstalled (users can install them from Play Store).


# The AGM/PAL implementation comes from the vendor blob: it exports the setAgm*/pal_*
# symbols the audio HAL links against, which the caf sources do not provide.
