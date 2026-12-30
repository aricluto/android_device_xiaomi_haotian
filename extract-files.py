#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: 2024 The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

from functools import partial
from pathlib import Path

import extract_utils.tools
from extract_utils.elf import file_needs_lib
from extract_utils.fixups_blob import (
    blob_fixup,
    blob_fixups_user_type,
)
from extract_utils.fixups_lib import (
    lib_fixups,
    lib_fixups_user_type,
)
from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)
from extract_utils.utils import run_cmd


def _guarded_offset_patch_impl(
    offset: int,
    expected: bytes,
    replacement: bytes,
    _ctx,
    _file,
    file_path: str,
    *args,
    **kwargs,
):
    with open(file_path, 'rb+') as f:
        f.seek(offset)
        current = f.read(len(expected))
        if current == replacement:
            return
        if current != expected:
            raise ValueError(
                f'Unexpected bytes at {file_path}+0x{offset:x}: '
                f'{current.hex()} != {expected.hex()}'
            )
        f.seek(offset)
        f.write(replacement)


def guarded_offset_patch(
    offset: int,
    expected_hex: str,
    replacement_hex: str,
) -> blob_fixup:
    return blob_fixup().call(
        partial(
            _guarded_offset_patch_impl,
            offset,
            bytes.fromhex(expected_hex),
            bytes.fromhex(replacement_hex),
        ),
        need_tmp_dir=False,
    )


def lib_fixup_campostproc_system(
    lib: str,
    partition: str,
    *args,
    **kwargs,
):
    """Use the private system_ext copy instead of the source HIDL module."""
    return f'{lib}_system' if partition == 'system' else None


PRIVATE_CAMERA_NEEDED_REWRITES = {
    'android.hardware.camera.device-V2-ndk.so':
        'android.hardware.camera.device-V2-ndk-stock.so',
    'android.hardware.common-V2-ndk.so':
        'android.hardware.common-V2-ndk-stock.so',
    'android.hardware.common.fmq-V1-ndk.so':
        'android.hardware.common.fmq-V1-ndk-stock.so',
    'android.hardware.graphics.allocator-V2-ndk.so':
        'android.hardware.graphics.allocator-V2-ndk-stock.so',
    'android.hardware.graphics.common-V5-ndk.so':
        'android.hardware.graphics.common-V5-ndk-stock.so',
    'libcamera_metadata.so': 'libcam_metadata_xm.so',
    'libgralloctypes.so': 'libgralloctypes_xm.so',
    'libui.so': 'libui_xm.so',
}

lib_fixups: lib_fixups_user_type = {
    **lib_fixups,
    'vendor.xiaomi.hardware.campostproc@1.0':
        lib_fixup_campostproc_system,
}


def _rewrite_private_camera_abi(_ctx):
    """Keep haotian vendor/ODM camera blobs on the stock Xiaomi ABI closure."""
    proprietary = Path(module.vendor_path) / 'proprietary'
    patchelf = extract_utils.tools.patchelf_version_path_map[
        extract_utils.tools.DEFAULT_PATCHELF_VERSION
    ]

    for partition in ('odm', 'vendor'):
        partition_root = proprietary / partition
        if not partition_root.is_dir():
            continue

        for file_path in partition_root.rglob('*'):
            if not file_path.is_file() or file_path.is_symlink():
                continue
            with file_path.open('rb') as f:
                if f.read(4) != b'\x7fELF':
                    continue

            for old, new in PRIVATE_CAMERA_NEEDED_REWRITES.items():
                if file_needs_lib(str(file_path), old):
                    run_cmd([
                        patchelf,
                        '--replace-needed',
                        old,
                        new,
                        str(file_path),
                    ])


def _harden_generated_private_libraries():
    blueprint = Path(module.vendor_path) / 'Android.bp'
    data = blueprint.read_text()

    for name in ('libcam_metadata_xm', 'libgralloctypes_xm', 'libui_xm'):
        marker = f'    name: "{name}",'
        name_offset = data.find(marker)
        if name_offset < 0:
            raise ValueError(f'Missing generated module {name}')

        block_start = data.rfind('cc_prebuilt_library_shared {', 0, name_offset)
        if block_start < 0:
            raise ValueError(f'Cannot locate generated block for {name}')

        depth = 0
        block_end = None
        for offset in range(block_start, len(data)):
            if data[offset] == '{':
                depth += 1
            elif data[offset] == '}':
                depth -= 1
                if depth == 0:
                    block_end = offset + 1
                    break
        if block_end is None:
            raise ValueError(f'Unterminated generated block for {name}')

        block = data[block_start:block_end]
        if '    double_loadable: true,' not in block:
            insertion = '    prefer: true,\n'
            if insertion not in block:
                raise ValueError(f'Missing prefer property for {name}')
            block = block.replace(
                insertion,
                insertion + '    double_loadable: true,\n',
                1,
            )
            data = data[:block_start] + block + data[block_end:]

    blueprint.write_text(data)


namespace_imports = [
    'device/xiaomi/haotian',
    'device/xiaomi/sm8750-common',
    'hardware/qcom-caf/sm8750',
    'hardware/qcom/wlan/qcwcn',
    'hardware/xiaomi',
    'vendor/xiaomi/sm8750-common',
]

blob_fixups: blob_fixups_user_type = {
    'vendor/etc/init/vendor.xiaomi.hardware.batteryantiaging-service.rc':
        blob_fixup()
        # The user-facing charging page is the sole authority for enabling
        # this limiter. Never let the normal HAL/charger classes start it.
        .regex_replace(r'(?m)^(service batteryantiaging .*)$', r'\1\n    disabled')
        .regex_replace(r'(?m)^(service BAA-charger .*)$', r'\1\n    disabled'),
    (
        'odm/etc/camera/motiontuning.xml',
        'odm/etc/camera/snsc_bokeh_motiontuning.xml',
        'odm/etc/camera/snsc_enhance_motiontuning.xml',
        'odm/etc/camera/snsc_noface_motiontuning.xml',
        'odm/etc/camera/enhance_motiontuning.xml',
        'odm/etc/camera/snsc_motiontuning.xml'
    ): blob_fixup()
        .regex_replace('xml=version', 'xml version'),
    (
    'vendor/lib64/libcameraopt.so',
    ): blob_fixup().add_needed('libprocessgroup_shim.so'),
    (
        'odm/lib64/libanc_dc_plugin_xiaomi_v3.so',
    ): blob_fixup()
        .add_needed('libc++_shared.so'),
    (
        'odm/lib64/libMiEmojiEffect.so',
        'odm/lib64/libAncHumanPreviewBokeh.so',
        'odm/lib64/libTrueSight.so',
        'odm/lib64/libwa_widelens_undistort.so',
        'odm/lib64/libMiPhotoFilter.so'
    ): blob_fixup()
        .clear_symbol_version('AHardwareBuffer_allocate')
        .clear_symbol_version('AHardwareBuffer_describe')
        .clear_symbol_version('AHardwareBuffer_lockPlanes')
        .clear_symbol_version('AHardwareBuffer_release')
        .clear_symbol_version('AHardwareBuffer_unlock')
        .clear_symbol_version('AHardwareBuffer_lock')
        .clear_symbol_version('AHardwareBuffer_isSupported'),
    (
       'odm/lib64/camera/components/com.qti.node.dewarp.so',
       'odm/lib64/hw/com.qti.chi.override.so',
       'odm/lib64/libcamximageformatutils.so',
       'odm/lib64/libchifeature2.so',
       'odm/lib64/vendor.qti.hardware.camera.offlinecamera-service-impl.so',
    ): blob_fixup()
        .remove_needed('android.hardware.graphics.allocator-V1-ndk.so'),
    (
       'vendor/lib64/vendor.xiaomi.hardware.camera.injection-V1-ndk.so',
       'vendor/lib64/vendor.xiaomi.hardware.camera.injection-client.so',
       'vendor/lib64/vendor.xiaomi.hardware.camera.injection-service.so',
    ): blob_fixup()
        .replace_needed(
            'android.hardware.camera.device-V1-ndk.so',
            'android.hardware.camera.device-V2-ndk.so'
        ),
    (
       'odm/lib64/hw/camera.qcom.so',
    ): blob_fixup()
        .replace_needed(
            'android.hardware.sensors-V2-ndk.so',
            'android.hardware.sensors-V3-ndk.so'
        ),
    (
        'odm/lib64/com.xiaomi.plugin.ecdengine.so',
        'odm/lib64/libcamxcoreutils.so',
        'odm/lib64/libcamxods.so',
        'odm/lib64/libmicamera_aidl_provider.so',
        'odm/lib64/libsimulation.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.anchor.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlineawbideal.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlineb2y.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlineformatconvertor.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlinehdrraw2y.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlineheic.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlinei2y.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlinejpeg.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlinemfnr.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlinemlawb.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlinetintless.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlinetintlesshdr.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlineyuvreprocess.so',
        'odm/lib64/camera/plugins/com.xiaomi.plugin.offlineyuvsplit.so',
    ): blob_fixup()
        .binary_regex_replace(b'libtinyxml2.so\0', b'libtinyxmlQ.so\0'),
    'odm/bin/hw/vendor.qti.camera.provider-service_64': blob_fixup()
        .binary_regex_replace(b'libtinyxml2.so\0', b'libtinyxmlQ.so\0')
        .add_needed('libhaotian_camera_provider_cgroup.so'),
    'odm/lib64/libmicamera_hal_core.so': guarded_offset_patch(
        0x1096d0,
        '71010094',
        '1f2003d5',
    ).binary_regex_replace(b'libtinyxml2.so\0', b'libtinyxmlQ.so\0'),
    'odm/lib64/libmicamera_aidl_device.so': guarded_offset_patch(
        0x3f700,
        '3f2303d5',
        'c0035fd6',
    ),
    'vendor/lib64/android.hardware.camera.device-V2-ndk-stock.so':
        guarded_offset_patch(
            0x177e8,
            '3f2303d5',
            'c0035fd6',
        ).call(
            partial(
                _guarded_offset_patch_impl,
                0x23178,
                bytes.fromhex('46330094'),
                bytes.fromhex('1f2003d5'),
            ),
            need_tmp_dir=False,
        ),
    'odm/etc/init/vendor.qti.camera.provider-service_64.rc': blob_fixup()
        .regex_replace(
            r'(?m)^\s*interface vendor\.xiaomi\.hardware\.quickcamera@1\.0::IQuickCameraService default$',
            '    # quickcamera HIDL is absent from the public interface set'
        )
        .regex_replace(
            r'(?m)^\s*writepid /sys/kernel/reserve_pool/pid\n?',
            ''
        ),
    'vendor/lib64/libultrahdr_haotian.so': blob_fixup()
        .replace_needed(
            'libjpegencoder.so',
            'libjpegencoder_haotian.so'
        )
        .replace_needed(
            'libjpegdecoder.so',
            'libjpegdecoder_haotian.so'
        ),
    ('odm/lib64/camera/plugins/com.xiaomi.plugin.jpegrAggr.so', 'odm/lib64/camera/plugins/com.xiaomi.plugin.gainmap.so'): blob_fixup()
        .replace_needed(
            'libultrahdr.so',
            'libultrahdr_haotian.so'
        ),
    (
        'vendor/lib64/libcamera2ndk_vendor.so',
    ): blob_fixup()
        .replace_needed('android.frameworks.cameraservice.device-V2-ndk.so', 'android.frameworks.cameraservice.device-V3-ndk.so')
        .replace_needed('android.frameworks.cameraservice.service-V2-ndk.so', 'android.frameworks.cameraservice.service-V3-ndk.so'),
    'odm/etc/sensors/config/sm8750_tcs3720_fb.json': blob_fixup()
        .regex_replace(
            r'"near_threshold":\{ "type": "flt", "ver": "[0-9]+",\n          "data": "(?:140\.0|105\.0|105)"\n        \}',
            '"near_threshold":{ "type": "flt", "ver": "3",\n          "data": "90.0"\n        }',
        )
        .regex_replace(
            r'"far_threshold":\{ "type": "flt", "ver": "[0-9]+",\n          "data": "(?:80\.0|65\.0|65)"\n        \}',
            '"far_threshold":{ "type": "flt", "ver": "3",\n          "data": "55.0"\n        }',
        )
        .regex_replace(
            r'"parm0":\{ "type": "flt", "ver": "[0-9]+",\n          "data": "(?:130\.0|105\.0|105)"\n        \}',
            '"parm0":{ "type": "flt", "ver": "2",\n          "data": "90.0"\n        }',
        ),
}

module = ExtractUtilsModule(
    'haotian',
    'xiaomi',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    namespace_imports=namespace_imports,
    check_elf=True,
)
module.add_postprocess_fn(_rewrite_private_camera_abi)

STRONGBOX_COPY_RULES = r'''
# StrongBox KeyMint (Thales applets on the ST54L secure element).
# Installed via PRODUCT_COPY_FILES instead of modules: the 404/405 blobs need
# keymint V3 while Android 17 builds lib_android_keymaster_keymint_utils (V4)
# from source, so the support libraries are installed under *_prebuilt.so.
PRODUCT_COPY_FILES += \
    vendor/xiaomi/haotian/proprietary/vendor/bin/hw/android.hardware.security.keymint-service.strongbox-thales:$(TARGET_COPY_OUT_VENDOR)/bin/hw/android.hardware.security.keymint-service.strongbox-thales \
    vendor/xiaomi/haotian/proprietary/vendor/etc/hal_uuid_map_config.xml:$(TARGET_COPY_OUT_VENDOR)/etc/hal_uuid_map_config.xml \
    vendor/xiaomi/haotian/proprietary/vendor/etc/hal_uuid_map_haotian.xml:$(TARGET_COPY_OUT_VENDOR)/etc/hal_uuid_map_haotian.xml \
    vendor/xiaomi/haotian/proprietary/vendor/etc/init/android.hardware.security.keymint-service.strongbox-thales.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/android.hardware.security.keymint-service.strongbox-thales.rc \
    vendor/xiaomi/haotian/proprietary/vendor/etc/permissions/android.hardware.strongbox_keystore-thales.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.strongbox_keystore-thales.xml \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/lib_android_keymaster_keymint_utils_prebuilt.so:$(TARGET_COPY_OUT_VENDOR)/lib64/lib_android_keymaster_keymint_utils_prebuilt.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/libcppbor_external_prebuilt.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libcppbor_external_prebuilt.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/libcppbor_prebuilt.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libcppbor_prebuilt.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/libcppcose_rkp_prebuilt.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libcppcose_rkp_prebuilt.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/libjc_keymint-thales.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libjc_keymint-thales.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/libjc_keymint_transport-thales.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libjc_keymint_transport-thales.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/libkeymaster_messages_prebuilt.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libkeymaster_messages_prebuilt.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/libkeymaster_portable_prebuilt.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libkeymaster_portable_prebuilt.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/libsoft_attestation_cert_prebuilt.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libsoft_attestation_cert_prebuilt.so

# Thales Weaver (ST54L secure element).
PRODUCT_COPY_FILES += \
    vendor/xiaomi/haotian/proprietary/vendor/bin/hw/android.hardware.weaver-service.thales:$(TARGET_COPY_OUT_VENDOR)/bin/hw/android.hardware.weaver-service.thales \
    vendor/xiaomi/haotian/proprietary/vendor/etc/init/android.hardware.weaver-service.thales.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/android.hardware.weaver-service.thales.rc \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/android.hardware.weaver-V2-ndk.so:$(TARGET_COPY_OUT_VENDOR)/lib64/android.hardware.weaver-V2-ndk.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/ese_weaver_thales.so:$(TARGET_COPY_OUT_VENDOR)/lib64/ese_weaver_thales.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/libjc_weaver_transport.so:$(TARGET_COPY_OUT_VENDOR)/lib64/libjc_weaver_transport.so \
    vendor/xiaomi/haotian/proprietary/vendor/lib64/mi_weaver.so:$(TARGET_COPY_OUT_VENDOR)/lib64/mi_weaver.so
'''

STRONGBOX_DERIVED_LIBS = {
    'lib_android_keymaster_keymint_utils': (
        'vendor/lib64/lib_android_keymaster_keymint_utils.so',
        'vendor/lib64/lib_android_keymaster_keymint_utils_prebuilt.so',
    ),
    'libcppbor': (
        'vendor/lib64/libcppbor.so',
        'vendor/lib64/libcppbor_prebuilt.so',
    ),
    'libcppbor_external': (
        'vendor/lib64/libcppbor_external.so',
        'vendor/lib64/libcppbor_external_prebuilt.so',
    ),
    'libcppcose_rkp': (
        'vendor/lib64/libcppcose_rkp.so',
        'vendor/lib64/libcppcose_rkp_prebuilt.so',
    ),
    'libkeymaster_messages': (
        'vendor/lib64/libkeymaster_messages.so',
        'vendor/lib64/libkeymaster_messages_prebuilt.so',
    ),
    'libkeymaster_portable': (
        'vendor/lib64/libkeymaster_portable.so',
        'vendor/lib64/libkeymaster_portable_prebuilt.so',
    ),
    'libsoft_attestation_cert': (
        'vendor/lib64/libsoft_attestation_cert.so',
        'vendor/lib64/libsoft_attestation_cert_prebuilt.so',
    ),
}


def _rewrite_strongbox_prebuilt_abi(_ctx):
    """Patch extracted StrongBox support libs to the *_prebuilt ABI names."""
    proprietary = Path(module.vendor_path) / 'proprietary'
    patchelf = extract_utils.tools.patchelf_version_path_map[
        extract_utils.tools.DEFAULT_PATCHELF_VERSION
    ]
    rewrite = {
        f'{base}.so': f'{base}_prebuilt.so'
        for base in STRONGBOX_DERIVED_LIBS
    }

    for _base, (_src, dst_rel) in STRONGBOX_DERIVED_LIBS.items():
        path = proprietary / dst_rel
        if not path.is_file():
            continue
        run_cmd([patchelf, '--set-soname', path.name, str(path)])

    targets = [
        'vendor/bin/hw/android.hardware.security.keymint-service.strongbox-thales',
        'vendor/lib64/libjc_keymint-thales.so',
    ] + [dst for _src, dst in STRONGBOX_DERIVED_LIBS.values()]

    for rel in targets:
        path = proprietary / rel
        if not path.is_file():
            continue
        for old, new in rewrite.items():
            if file_needs_lib(str(path), old):
                run_cmd([patchelf, '--replace-needed', old, new, str(path)])


def _add_strongbox_copy_rules():
    mk = Path(module.vendor_path) / 'haotian-vendor.mk'
    data = mk.read_text()
    if 'StrongBox KeyMint' in data:
        return
    mk.write_text(data.rstrip('\n') + '\n\n' + STRONGBOX_COPY_RULES.strip('\n') + '\n')


if __name__ == '__main__':
    utils = ExtractUtils.device_with_common(
        module, 'sm8750-common', module.vendor
    )
    utils.run()
    _harden_generated_private_libraries()
    _rewrite_strongbox_prebuilt_abi(module)
    _add_strongbox_copy_rules()
