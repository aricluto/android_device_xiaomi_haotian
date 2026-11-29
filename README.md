# Device Tree for Xiaomi 15 Pro (`haotian`)

![Xiaomi 15 Pro](https://fdn2.gsmarena.com/vv/pics/xiaomi/xiaomi-15-pro-1.jpg "Xiaomi 15 Pro")

Device configuration for building **Android 17 / LineageOS 24.0** on the **Xiaomi 15 Pro (`haotian`)**, targeting the HyperOS 4 (`OS4.0.4.0.XOBCNXM`) firmware baseline.

## Device Specifications

| Feature | Specification |
| --- | --- |
| **Model** | Xiaomi 15 Pro (`2410DPN6CC`) |
| **Codename** | `haotian` |
| **SoC** | Qualcomm SM8750-AB Snapdragon 8 Elite |
| **GPU** | Qualcomm Adreno 830 |
| **Memory / Storage** | 12 GB / 16 GB LPDDR5X, 256 GB – 1 TB UFS 4.0 |
| **Display** | 6.73" LTPO AMOLED, 1440 × 3200, 1–120 Hz |
| **Cameras** | 50 MP wide + 50 MP 5× telephoto + 50 MP ultrawide / 32 MP front |
| **Battery** | 6100 mAh, 90W wired / 50W wireless |
| **Biometrics** | Qualcomm 3D Sonic ultrasonic in-display fingerprint |
| **Connectivity** | 5G NR (SA/NSA), Wi-Fi 7, Bluetooth 5.4, NFC (ST54L), IR, USB 3.2 Gen 2 |
| **Kernel** | Prebuilt GKI `6.6.118-android15-8` (`OS4.0.4.0.XOBCNXM`) |

## Local Manifest

Requires [`git-lfs`](https://git-lfs.com/) (`git lfs install`) for `vendor/xiaomi/haotian` and `vendor/xiaomi/haotian-miuicamera`, which store blobs through LFS. Save as `.repo/local_manifests/haotian.xml`:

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

  <!-- Proprietary Vendor Trees: no shallow clone, git-lfs needs the full history -->
  <project path="vendor/xiaomi/haotian" name="proprietary_vendor_xiaomi_haotian" remote="aricluto-gitlab" revision="lineage-24.0" />
  <project path="vendor/xiaomi/sm8750-common" name="proprietary_vendor_xiaomi_sm8750-common" remote="aricluto-gitlab" revision="lineage-24.0" clone-depth="1" />
  <project path="vendor/xiaomi/haotian-miuicamera" name="proprietary_vendor_xiaomi_haotian-miuicamera" remote="aricluto-gitlab" revision="lineage-24.0" />
</manifest>
```

> Source tree patches required for Android 17 builds are archived under `device/xiaomi/sm8750-common/patches/`.

## Credits

- [xiaomi-haotian-devs](https://github.com/xiaomi-haotian-devs) — `lineage-23.2` base trees
- [lolipuru](https://github.com/lolipuru) & [rep1ace](https://github.com/rep1ace) — initial `haotian` bring-up
- [Sponmer](https://github.com/Sponmer/android_device_xiaomi_haotian-miuicamera) — MiuiCamera integration
- [LineageOS](https://github.com/LineageOS) — SM8750 common components

## Patches

Repos we cannot push to are patched after `repo sync`; see `patches/README.md`.

```bash
git -C system/sepolicy am ../../device/xiaomi/haotian/patches/0001-seapp-contexts-target-sdk-28.patch
```
