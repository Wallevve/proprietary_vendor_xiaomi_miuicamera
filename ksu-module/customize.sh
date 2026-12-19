#!/system/bin/sh

ui_print " "
ui_print "  MIUI Camera 6.7 for POCO F4 (munch)"
ui_print "  Experimental KernelSU module"
ui_print " "

[ "$KSU" = "true" ] || abort "! This package must be installed from KernelSU Manager."
[ "$ARCH" = "arm64" ] || abort "! 64-bit ARM userspace is required."

DEVICE="$(getprop ro.product.device)"
[ -n "$DEVICE" ] || DEVICE="$(getprop ro.build.product)"
[ -n "$DEVICE" ] || DEVICE="$(getprop ro.product.vendor.device)"
[ "$DEVICE" = "munch" ] || abort "! Unsupported device: $DEVICE (expected munch)."

if [ "$API" -lt 33 ]; then
    abort "! Android 13 or newer is required."
fi

if [ ! -d /data/adb/modules/meta-overlayfs ] || [ -f /data/adb/modules/meta-overlayfs/disable ]; then
    ui_print "! WARNING: KernelSU system overlays require an enabled metamodule."
    ui_print "! Install and enable meta-overlayfs (or another compatible metamodule)."
fi

if pm path com.android.camera 2>/dev/null | grep -q '^package:'; then
    ui_print "! Existing com.android.camera package detected."
    ui_print "! Check for package/signature conflicts if the app fails to update."
fi

set_perm_recursive "$MODPATH/system" 0 0 0755 0644
ui_print " "
ui_print "- Installation files staged."
ui_print "- Reboot is required."
ui_print "- Camera HAL/vendor provider blobs are intentionally not replaced."
ui_print " "
