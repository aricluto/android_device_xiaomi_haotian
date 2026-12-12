#
# Copyright (C) 2023 The Android Open Source Project
#
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from sm8750-common
$(call inherit-product, device/xiaomi/sm8750-common/common.mk)
$(call inherit-product, vendor/xiaomi/sm8750-common/sm8750-common-vendor.mk)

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
    SdkOverlayHaotian \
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

# Vibrator
PRODUCT_PACKAGES += \
    android.hardware.vibrator-service.xiaomi-sm8750

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    $(LOCAL_PATH)

# Haotian Charging, Haptics & Touch companions
PRODUCT_PACKAGES += \
    HaotianHaptics \
    HaotianTouch \
    haotian-charging-service

# Default SMS app (Google Messages cannot send from SIM 2 on this port)
PRODUCT_PACKAGES += \
    FossifyMessages

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/permissions/privapp-permissions-fossify-messages.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/privapp-permissions-fossify-messages.xml

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/permissions/privapp-permissions-haotian-companions.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/privapp-permissions-haotian-companions.xml


# Optional local log collector: every 5s it dumps logcat/dmesg/ps to /metadata/neo.
# Present only on local trees, so the copy is conditional.
NEO_LOGD := device/xiaomi/haotian/bringup/neo_logd.sh
ifneq ($(wildcard $(NEO_LOGD)),)
PRODUCT_COPY_FILES += $(NEO_LOGD):$(TARGET_COPY_OUT_SYSTEM)/etc/neo_logd.sh
endif

# Audio: vendor blob core (HAL, PAL, AGM, GSL, ACDB, plugins) with the caf helper
# libraries built from source. See the package lists below.
PRODUCT_PACKAGES += libOpenCL_vendor

# Vendor libraries the blob audio stack links against.
PRODUCT_PACKAGES += \
    libaudioroute \
    libtinyalsav2 \
    libalsautilsv2 \
    libtinyalsa \
    libaudioaidlcommon \
    libmediautils_vendor \
    libflatbuffers-cpp \
    libaconfig_storage_read_api_cc \
    server_configurable_flags

# Helper libraries compiled from the caf audio tree.
PRODUCT_PACKAGES += \
    libpalclient \
    libsndcardparser \
    libbatterylistener \
    libfmpal \
    libhfp_pal

# SoundTrigger HAL.
PRODUCT_PACKAGES += \
    libsoundtriggerhal.qti
