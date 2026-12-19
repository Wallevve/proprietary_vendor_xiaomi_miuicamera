# MIUI Camera 6.7 - KernelSU module (POCO F4 / munch)

Experimental app/userspace port assembled from this repository's MIUI Camera 6.7 blobs.

## Target
- Device: POCO F4 (munch)
- ROM: AOSP-based Android 17 (Evolution X target)
- Root: KernelSU
- ABI: arm64

## Important limitations
- This module installs the MiuiCamera APK, app JNI libraries, Xiaomi post-processing userspace libraries, permission/config XML, and camera filter assets.
- It deliberately does **not** replace the ROM's camera provider service, Camera HAL implementation, Qualcomm camera interface libraries, vendor init service, or the ROM's existing `product/etc/device_features/munch.xml`. These are ROM/device-specific and replacing them blindly can break camera operation or overwrite Evolution X configuration.
- The ROM build files in this repository import MiuiCamera with the `platform` certificate. A KernelSU ZIP cannot reproduce that signing step because the ROM's private platform key is not present here. Privileged/signature permission behavior therefore must be verified on-device.
- Android 17 compatibility is not established by packaging alone. The original blobs are extracted from munch MIUI V14.0.9.0.TLMCNXM; API/hidden-API and linker compatibility need device testing.
- The app may require additional Xiaomi services or vendor-side components not provided by this app-only module. Missing services/features must be diagnosed from logcat before adding more blobs.

## Install
1. Confirm the phone is POCO F4 (munch), running 64-bit Android.
2. Install and enable a KernelSU metamodule such as meta-overlayfs. KernelSU requires a metamodule to mount module files under `system/`.
3. Install the generated ZIP from KernelSU Manager (not custom recovery).
4. Reboot, then test launch, preview, photo, video, and each required mode.
5. If the app crashes or camera preview fails, disable/remove this module from KernelSU Manager or recovery.

## Build
Run `./scripts/build-ksu-module.sh` with Android NDK r27.2.12479018 available at `ANDROID_NDK_HOME` (or `ANDROID_NDK_ROOT`). The script concatenates the split APK, builds the tiny arm64 GUI shim, stages the systemless payload, and creates a flashable ZIP.

## Safety
This is an app/userspace-only first pass. Do not add camera provider/HAL blobs or overwrite the ROM's device-features XML unless device logs and a matching ROM/vendor source establish that they are required.
