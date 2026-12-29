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
    SystemUIOverlayHaotian

# Keep the stock camera provider in its dedicated cgroup after init starts it.
PRODUCT_PACKAGES += \
    libhaotian_camera_provider_cgroup

PRODUCT_VENDOR_PROPERTIES += \
    dalvik.vm.enable_time_based_gc_trigger=true \
    ro.vendor.all_modes.colorpick_adjust=true

# Xiaomi's OZO recording controller reads these from mi_ext on stock.
PRODUCT_SYSTEM_EXT_PROPERTIES += \
    ro.audio.audiozoom=true \
    ro.audio.ozo.channelmask.in=true \
    ro.ozo.uuid.parm=CC3BBB96-CE6D-415D-9FE4-9C3A987175F2

PRODUCT_COPY_FILES += \
    device/xiaomi/haotian/configs/displayconfig/display_id_4630946654109872275.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/displayconfig/display_id_4630946654109872275.xml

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

# Haotian Haptics & Touch companions
PRODUCT_PACKAGES += \
    HaotianHaptics \
    HaotianTouch

# Default SMS app (Google Messages cannot send from SIM 2 on this port)
PRODUCT_PACKAGES += \
    FossifyMessages

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/permissions/privapp-permissions-fossify-messages.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/privapp-permissions-fossify-messages.xml

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/permissions/privapp-permissions-haotian-companions.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/privapp-permissions-haotian-companions.xml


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

# Helper libraries compiled from the caf audio tree (remaining helpers are in common.mk).
PRODUCT_PACKAGES += \
    libsndcardparser

# Native Android face unlock: Xiaomi MiFace AIDL HAL (Megvii)
PRODUCT_PACKAGES += \
    android.hardware.biometrics.face-v4.xml \
    vendor.xiaomi.hardware.aek.xml \
    vendor.qti.qvirt-service.xml
PRODUCT_VENDOR_PROPERTIES += ro.vendor.miface.started=true
PRODUCT_COPY_FILES += \
    vendor/xiaomi/haotian/proprietary/odm/bin/hw/mifaced:$(TARGET_COPY_OUT_ODM)/bin/hw/mifaced \
    vendor/xiaomi/haotian/proprietary/odm/lib64/libmiface.so:$(TARGET_COPY_OUT_ODM)/lib64/libmiface.so \
    vendor/xiaomi/haotian/proprietary/odm/lib64/libdumpstateutil.so:$(TARGET_COPY_OUT_ODM)/lib64/libdumpstateutil.so \
    vendor/xiaomi/haotian/proprietary/odm/lib64/android.hardware.biometrics.face-V4-ndk.so:$(TARGET_COPY_OUT_ODM)/lib64/android.hardware.biometrics.face-V4-ndk.so \
    vendor/xiaomi/haotian/proprietary/odm/lib64/libsi.so:$(TARGET_COPY_OUT_ODM)/lib64/libsi.so \
    vendor/xiaomi/haotian/proprietary/odm/lib64/vendor.qti.qvirt-V1-ndk.so:$(TARGET_COPY_OUT_ODM)/lib64/vendor.qti.qvirt-V1-ndk.so \
    vendor/xiaomi/haotian/proprietary/odm/etc/init/miface.rc:$(TARGET_COPY_OUT_ODM)/etc/init/miface.rc \
    vendor/xiaomi/haotian/proprietary/odm/etc/init/miface_start_wait_mitee_boot_completed.rc:$(TARGET_COPY_OUT_ODM)/etc/init/miface_start_wait_mitee_boot_completed.rc \
    vendor/xiaomi/haotian/proprietary/odm/bin/tee-supplicant:$(TARGET_COPY_OUT_ODM)/bin/tee-supplicant \
    vendor/xiaomi/haotian/proprietary/odm/etc/init/tee-supplicant.rc:$(TARGET_COPY_OUT_ODM)/etc/init/tee-supplicant.rc \
    vendor/xiaomi/haotian/proprietary/odm/bin/miteelog:$(TARGET_COPY_OUT_ODM)/bin/miteelog \
    vendor/xiaomi/haotian/proprietary/odm/etc/init/miteelog.rc:$(TARGET_COPY_OUT_ODM)/etc/init/miteelog.rc \
    vendor/xiaomi/haotian/proprietary/odm/bin/mitee_info:$(TARGET_COPY_OUT_ODM)/bin/mitee_info \
    vendor/xiaomi/haotian/proprietary/odm/bin/mitee_shell:$(TARGET_COPY_OUT_ODM)/bin/mitee_shell \
    vendor/xiaomi/haotian/proprietary/odm/mitee/ta/655a4b46-cd77-11ea-aafbf382a6988e7b.ta:$(TARGET_COPY_OUT_ODM)/mitee/ta/655a4b46-cd77-11ea-aafbf382a6988e7b.ta \
    vendor/xiaomi/haotian/proprietary/odm/mitee/ta/66147267-5b44-4aa3-bd734138c7fab03a.ta:$(TARGET_COPY_OUT_ODM)/mitee/ta/66147267-5b44-4aa3-bd734138c7fab03a.ta \
    vendor/xiaomi/haotian/proprietary/odm/mitee/ta/69e4f326-d5cd-e780-3987619f04784525.ta:$(TARGET_COPY_OUT_ODM)/mitee/ta/69e4f326-d5cd-e780-3987619f04784525.ta \
    vendor/xiaomi/haotian/proprietary/odm/mitee/ta/a13339be-7082-4d2d-bf83a53e4687a635.ta:$(TARGET_COPY_OUT_ODM)/mitee/ta/a13339be-7082-4d2d-bf83a53e4687a635.ta \
    vendor/xiaomi/haotian/proprietary/product/bin/vendor.qti.qvirt-service_rs:$(TARGET_COPY_OUT_PRODUCT)/bin/vendor.qti.qvirt-service_rs \
    vendor/xiaomi/haotian/proprietary/product/etc/init/vendor.qti.qvirt-service_rs.rc:$(TARGET_COPY_OUT_PRODUCT)/etc/init/vendor.qti.qvirt-service_rs.rc \
    vendor/xiaomi/haotian/proprietary/vendor/etc/qvirtmgr-vndr.json:$(TARGET_COPY_OUT_VENDOR)/etc/qvirtmgr-vndr.json
