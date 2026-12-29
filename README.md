# Device Tree for Xiaomi 15 Pro (`haotian`)

![Xiaomi 15 Pro](https://fdn2.gsmarena.com/vv/pics/xiaomi/xiaomi-15-pro-1.jpg "Xiaomi 15 Pro")

Device configuration for building **Neoteric OS (CLO QSSI 17, Android 17)** on the Xiaomi 15 Pro (`haotian`).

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
| **Kernel** | Linux 6.6.166 (`aricluto/android_kernel_xiaomi_sm8750`, based on Sponmer's SM8750 OSS kernel) |

## Credits

- [xiaomi-haotian-devs](https://github.com/xiaomi-haotian-devs) — `lineage-23.2` base trees
- [lolipuru](https://github.com/lolipuru) & [rep1ace](https://github.com/rep1ace) — initial `haotian` bring-up
- [Sponmer](https://github.com/Sponmer) — SM8750 OSS kernel/modules/devicetrees base & [MiuiCamera](https://github.com/Sponmer/android_device_xiaomi_haotian-miuicamera) integration
- [Neoteric-OS](https://github.com/Neoteric-OS) — SM8750 audio HAL forks
- [LineageOS](https://github.com/LineageOS) — SM8750 common components
