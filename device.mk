#
# Copyright (C) 2023 The Android Open Source Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from sm8750-common
$(call inherit-product, device/xiaomi/sm8750-common/common.mk)

# Get non-open-source specific aspects
$(call inherit-product, vendor/xiaomi/haotian/haotian-vendor.mk)

# MiuiCamera (verified Android 17 prebuilt tree + default permissions)
$(call inherit-product, device/xiaomi/haotian-miuicamera/device.mk)

# eUICC
PRODUCT_PACKAGES += \
    XiaomiEuicc

# Display overlays
PRODUCT_PACKAGES += \
    FrameworkResOverlayHaotian \
    LineageSDKOverlayHaotian \
    SystemUIOverlayHaotian

# Keep the stock camera provider in its dedicated cgroup after init starts it.
PRODUCT_PACKAGES += \
    libhaotian_camera_provider_cgroup

PRODUCT_VENDOR_PROPERTIES += \
    ro.vendor.all_modes.colorpick_adjust=true \
    persist.vendor.batteryantiaging=0 \
    persist.vendor.haotian.batteryantiaging=0 \
    persist.vendor.haotian.fast_charge=0

# Xiaomi's OZO recording controller reads these from mi_ext on stock.
PRODUCT_SYSTEM_EXT_PROPERTIES += \
    ro.audio.audiozoom=true \
    ro.audio.ozo.channelmask.in=true \
    ro.ozo.uuid.parm=CC3BBB96-CE6D-415D-9FE4-9C3A987175F2

PRODUCT_COPY_FILES += \
    device/xiaomi/haotian/configs/displayconfig/display_id_4630946654109872275.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/displayconfig/display_id_4630946654109872275.xml \
    $(LOCAL_PATH)/configs/permissions/unavailable-feature-livedisplay.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/unavailable-feature-livedisplay.xml

# Xiaomi Camera directly references android.media.AudioParaManger.
PRODUCT_PACKAGES += \
    haotian-ozo-camera-compat

PRODUCT_BOOT_JARS += \
    haotian-ozo-camera-compat

# Face unlock: the HAL keeps its matcher in MiTEE, which tee-supplicant boots
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/init/init.haotian.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.haotian.rc \
    frameworks/native/data/etc/android.hardware.biometrics.face.xml:$(TARGET_COPY_OUT_ODM)/etc/permissions/android.hardware.biometrics.face.xml

# Vibrator
PRODUCT_PACKAGES += \
    android.hardware.vibrator-service.xiaomi-sm8750

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    $(LOCAL_PATH)

# Haotian Charging, Haptics & Touch companions
PRODUCT_PACKAGES += \
    HaotianCharging \
    HaotianHaptics \
    HaotianTouch \
    haotian-charging-service

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/permissions/privapp-permissions-haotian-companions.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/privapp-permissions-haotian-companions.xml

