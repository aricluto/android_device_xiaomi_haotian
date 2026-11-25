# Device Configuration for Xiaomi 15 Pro (`haotian`)

Device tree for building **LineageOS 24.0 (Android 17)** for the **Xiaomi 15 Pro (`haotian`)**, targeting the HyperOS 4 (`OS4.0.4.0.XOBCNXM`) firmware baseline.

> **Kernel note**: Currently using the prebuilt GKI `6.6.118-android15-8` kernel and modules (`device/xiaomi/haotian-kernel`); migration to an open-source (OSS) kernel build is planned.

## Device Specifications

| Feature | Specification |
| --- | --- |
| **Model** | Xiaomi 15 Pro (`2410DPN6CC`) |
| **Codename** | `haotian` |
| **SoC** | Qualcomm SM8750-AB Snapdragon 8 Elite (3 nm) |
| **CPU** | Octa-core (2× 4.32 GHz Oryon V2 Phoenix L + 6× 3.53 GHz Oryon V2 Phoenix M) |
| **GPU** | Qualcomm Adreno 830 |
| **Memory** | 12 GB / 16 GB LPDDR5X |
| **Storage** | 256 GB / 512 GB / 1 TB UFS 4.0 |
| **Display** | 6.73" LTPO AMOLED, 1440 × 3200 (2K), 1–120 Hz, 12-bit, Dolby Vision, HDR10+, 3200 nits peak |
| **Rear Cameras** | 50 MP Light Fusion 900 (f/1.44, OIS, wide) + 50 MP Sony IMX858 (f/2.5, 5× periscope OIS telephoto) + 50 MP Samsung JN1 (f/2.2, 115° ultrawide), Leica Optics |
| **Front Camera** | 32 MP OmniVision OV32B40 (f/2.0) |
| **Battery** | 6100 mAh Si/C, 90W wired / 50W wireless / reverse wireless charging |
| **Biometrics** | Qualcomm 3D Sonic ultrasonic in-display fingerprint sensor (`mfp-daemon`) |
| **Connectivity** | Dual-SIM 5G NR (SA/NSA, VoNR/IMS), Wi-Fi 7 (802.11be), Bluetooth 5.4, NFC (ST54L), IR Blaster, USB Type-C 3.2 Gen 2, Xiaomi Surge T1S signal enhancement chip |
| **Dimensions / Weight** | 161.3 × 75.3 × 8.35 mm, 213 g |
| **Kernel** | GKI `6.6.118-android15-8` |
| **Baseline Firmware** | HyperOS 4 `OS4.0.4.0.XOBCNXM` (Android 17 / `CP2A.260605.016`) |

## Build Dependencies

### Device, Kernel & HAL Trees (GitHub)

See [`lineage.dependencies`](lineage.dependencies):

- `device/xiaomi/sm8750-common` — [aricluto/android_device_xiaomi_sm8750-common](https://github.com/aricluto/android_device_xiaomi_sm8750-common) (`lineage-24.0`)
- `device/xiaomi/haotian-kernel` — [aricluto/android_device_xiaomi_haotian-kernel](https://github.com/aricluto/android_device_xiaomi_haotian-kernel) (`lineage-24.0`)
- `device/xiaomi/haotian-miuicamera` — [aricluto/android_device_xiaomi_haotian-miuicamera](https://github.com/aricluto/android_device_xiaomi_haotian-miuicamera) (`17.0`)
- `hardware/xiaomi` — [aricluto/android_hardware_xiaomi](https://github.com/aricluto/android_hardware_xiaomi) (`lineage-24.0`)

### Proprietary Vendor Trees (GitLab)

> Requires [`git-lfs`](https://git-lfs.com/) installed (`git lfs install`) before syncing.

- `vendor/xiaomi/haotian` — [aricluto01/proprietary_vendor_xiaomi_haotian](https://gitlab.com/aricluto01/proprietary_vendor_xiaomi_haotian) (`lineage-24.0`, Git LFS)
- `vendor/xiaomi/sm8750-common` — [aricluto01/proprietary_vendor_xiaomi_sm8750-common](https://gitlab.com/aricluto01/proprietary_vendor_xiaomi_sm8750-common) (`lineage-24.0`)
- `vendor/xiaomi/haotian-miuicamera` — [aricluto01/proprietary_vendor_xiaomi_haotian-miuicamera](https://gitlab.com/aricluto01/proprietary_vendor_xiaomi_haotian-miuicamera) (`lineage-24.0`, Git LFS)

## Local Manifest

Save as `.repo/local_manifests/haotian.xml` in your LineageOS 24.0 source tree:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <remote name="aricluto" fetch="https://github.com/aricluto" />
  <remote name="aricluto-gitlab" fetch="https://gitlab.com/aricluto01" />

  <!-- Device, Kernel & HAL Trees -->
  <project path="device/xiaomi/haotian" name="android_device_xiaomi_haotian" remote="aricluto" revision="lineage-24.0" />
  <project path="device/xiaomi/sm8750-common" name="android_device_xiaomi_sm8750-common" remote="aricluto" revision="lineage-24.0" />
  <project path="device/xiaomi/haotian-kernel" name="android_device_xiaomi_haotian-kernel" remote="aricluto" revision="lineage-24.0" />
  <project path="device/xiaomi/haotian-miuicamera" name="android_device_xiaomi_haotian-miuicamera" remote="aricluto" revision="17.0" />
  <project path="hardware/xiaomi" name="android_hardware_xiaomi" remote="aricluto" revision="lineage-24.0" />

  <!-- Proprietary Vendor Trees (Git LFS required) -->
  <project path="vendor/xiaomi/haotian" name="proprietary_vendor_xiaomi_haotian" remote="aricluto-gitlab" revision="lineage-24.0" clone-depth="1" />
  <project path="vendor/xiaomi/sm8750-common" name="proprietary_vendor_xiaomi_sm8750-common" remote="aricluto-gitlab" revision="lineage-24.0" clone-depth="1" />
  <project path="vendor/xiaomi/haotian-miuicamera" name="proprietary_vendor_xiaomi_haotian-miuicamera" remote="aricluto-gitlab" revision="lineage-24.0" clone-depth="1" />
</manifest>
```

## Credits & Upstream

- Upstream `lineage-23.2` device tree: [xiaomi-haotian-devs/android_device_xiaomi_haotian](https://github.com/xiaomi-haotian-devs/android_device_xiaomi_haotian)
- Initial Xiaomi 15 Pro bring-up: [lolipuru/device_xiaomi_haotian](https://github.com/lolipuru/device_xiaomi_haotian) and [rep1ace/device_xiaomi_haotian](https://github.com/rep1ace/device_xiaomi_haotian)
- MiuiCamera integration: [Sponmer/android_device_xiaomi_haotian-miuicamera](https://github.com/Sponmer/android_device_xiaomi_haotian-miuicamera)
- LineageOS SM8750 common components (`XiaomiParts`, `QtiNrConfig`): [LineageOS](https://github.com/LineageOS)
