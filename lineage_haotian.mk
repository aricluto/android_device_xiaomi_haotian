#
# Copyright (C) 2024 The Android Open Source Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Bringup debug: keep adbd available before the framework is healthy on non-user builds.
ifneq ($(TARGET_BUILD_VARIANT),user)
WITH_ADB_INSECURE := true
endif

# Avium About Phone metadata (must be set before inheriting vendor/avium/config)
AVIUM_MAINTAINER := Aric

# Use native Xiaomi MiFace AIDL HAL instead of ParanoidSense software face unlock
TARGET_FACE_UNLOCK_SUPPORTED := false

# Inherit Avium product configuration.
$(call inherit-product, vendor/avium/config/common_full_phone.mk)

# Inherit from haotian device.
$(call inherit-product, device/xiaomi/haotian/device.mk)

ifneq ($(TARGET_BUILD_VARIANT),user)
PRODUCT_PRODUCT_PROPERTIES += \
    ro.adb.secure=0
endif

## Device identifier
PRODUCT_DEVICE := haotian
PRODUCT_NAME := lineage_haotian
PRODUCT_BRAND := Xiaomi
PRODUCT_MODEL := Xiaomi 15 Pro
PRODUCT_MANUFACTURER := Xiaomi

PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="haotian-user 17 CP2A.260605.016 OS4.0.5.0.XOBCNXM release-keys" \
    BuildFingerprint=Xiaomi/haotian/miproduct:17/CP2A.260605.016/OS4.0.5.0.XOBCNXM:user/release-keys \
    DeviceProduct=haotian \
    SystemName=haotian

# GMS (keep false for Vanilla until upstream AviumUI 17.2 GMS is ready)
WITH_GMS := false
PRODUCT_GMS_CLIENTID_BASE := android-xiaomi

# Maps and Gmail are removed from vendor/pixel/gms/common/common-vendor.mk so
# they are not preinstalled (users can install them from Play Store).
