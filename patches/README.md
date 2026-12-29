# Patches for repos we do not own

Upstream repositories are read-only for this port, so the few changes that must
live there are kept as patches and applied after `repo sync`.

Apply from the AOSP root:

```bash
cd ~/h17/neoteric
patch -d system/sepolicy -p1 < device/xiaomi/haotian/patches/0001-seapp-contexts-target-sdk-28.patch
# or: git -C system/sepolicy am ../../device/xiaomi/haotian/patches/0001-seapp-contexts-target-sdk-28.patch
```

## 0001-seapp-contexts-target-sdk-28.patch

`system/sepolicy/private/seapp_contexts`: map `minTargetSdkVersion=28` to
`untrusted_app_34` instead of `untrusted_app_27`.

Without it, zygote aborts with
`selinux_android_setcontext(... "default:targetSdkVersion=28:complete" ...) failed`
for legacy apps (Termux and other targetSdk 28 apps) and they crash on launch.
