# SPDX-License-Identifier: Apache-2.0

LOCAL_PATH := device/xiaomi/mist

WITH_GAPPS ?= false

ifeq ($(WITH_GAPPS),true)
ifneq ($(words $(wildcard vendor/gapps/arm64/Android.bp vendor/gapps/common/Android.bp)),2)
$(error WITH_GAPPS=true requires the MindTheGapps checkout at vendor/gapps)
endif
$(call inherit-product, $(LOCAL_PATH)/gapps/core.mk)
endif

$(call inherit-product, $(SRC_TARGET_DIR)/product/updatable_apex.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/compression.mk)

# Qualcomm remote-filesystem paths used by the stock modem and DSP services.
$(call inherit-product, hardware/qcom-caf/common/common.mk)

# The device-specific ODM records API level 36. The shared vendor targets 35.
PRODUCT_SHIPPING_API_LEVEL := 36
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Stock vendor still includes HIDL and vendor Binder services.
PRODUCT_PACKAGES += hwservicemanager vndservicemanager mist_wlan_adrastea_config
PRODUCT_PACKAGES += mist_start_subsys
PRODUCT_PACKAGES += mist-fingerprint-lifecycle
PRODUCT_SYSTEM_SERVER_JARS_EXTRA += system_ext:mist-fingerprint-lifecycle
PRODUCT_PACKAGES += \
    MistDialerLabelOverlay \
    MistFrameworkOverlay \
    MistImsTelephonyOverlay \
    MistSettingsOverlay \
    MistSystemUIOverlay \
    ims-ext-common \
    ims_ext_common.xml \
    qti-telephony-hidl-wrapper \
    qti-telephony-utils \
    qti_telephony_hidl_wrapper.xml \
    qti_telephony_utils.xml

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/rootdir/fstab.default:$(TARGET_COPY_OUT_VENDOR)/etc/fstab.default \
    $(LOCAL_PATH)/rootdir/fstab.emmc:$(TARGET_COPY_OUT_VENDOR)/etc/fstab.emmc \
    $(LOCAL_PATH)/rootdir/fstab.default:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.default \
    $(LOCAL_PATH)/rootdir/fstab.emmc:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.emmc \
    $(LOCAL_PATH)/rootdir/init.mist-subsys.rc:$(TARGET_COPY_OUT_ODM)/etc/init/init.mist-subsys.rc \
    $(LOCAL_PATH)/rootdir/init.mist-post-boot.rc:$(TARGET_COPY_OUT_ODM)/etc/init/init.mist-post-boot.rc \
    $(LOCAL_PATH)/configs/privapp-permissions-mist-ims.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/privapp-permissions-mist-ims.xml \
    $(LOCAL_PATH)/configs/qti-telephony-sysconfig.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/sysconfig/qti-telephony-sysconfig.xml \
    $(LOCAL_PATH)/rootdir/init.recovery.qcom.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.qcom.rc \
    $(LOCAL_PATH)/rootdir/charger_fstab.qti:$(TARGET_COPY_OUT_RECOVERY)/root/vendor/etc/charger_fstab.qti

# Recovery leaves services at the default I/O priority. Its cgroup layout
# does not mount an I/O controller, so NormalIoPriority has no actions.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/rootdir/recovery-task-profiles.json:$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/task_profiles.json

# Recovery ueventd searches /etc/firmware before the modem firmware mount.
MIST_RECOVERY_TOUCH_FIRMWARE := \
    focaltech_ts_fw_sanxing.bin \
    focaltech_ts_fw_sanxing1.bin \
    focaltech_ts_fw_sanxing2.bin \
    focaltech_ts_fw_sanxing3.bin \
    focaltech_ts_fw_sanxing4.bin \
    goodix_cfg_group.bin \
    goodix_firmware.bin
PRODUCT_COPY_FILES += $(foreach firmware,$(MIST_RECOVERY_TOUCH_FIRMWARE),\
    vendor/xiaomi/mist/proprietary/vendor/firmware/$(firmware):$(TARGET_COPY_OUT_RECOVERY)/root/system/etc/firmware/$(firmware))

# Use the checkout's Qualcomm boot control service in both boot modes.
PRODUCT_SOONG_NAMESPACES += hardware/qcom-caf/bootctrl

# Include the stock fstab's firmware mount points in the read-only vendor image.
PRODUCT_PACKAGES += \
    vendor_bt_firmware_mountpoint \
    vendor_dsp_mountpoint \
    vendor_firmware_mnt_mountpoint

# Android verifies the booted slot and merges the snapshots after a Virtual A/B OTA.
# Recovery runs update_engine_sideload to apply the payload.
# TODO(mist): verify recovery ADB, battery telemetry, slot control and fastbootd.
PRODUCT_PACKAGES += \
    android.hardware.boot-service.qti \
    android.hardware.boot-service.qti.recovery \
    android.hardware.fastboot-service.example_recovery \
    android.hardware.health-service.qti_recovery \
    fastbootd \
    update_engine \
    update_engine_sideload \
    update_verifier
PRODUCT_SYSTEM_PROPERTIES += ro.fastbootd.available=true

# SM4450 selects the stock ravelin manifest. Keep any SKU supplied by bootconfig.
PRODUCT_VENDOR_PROPERTIES += ro.boot.product.vendor.sku?=ravelin

# Keep the panel's detected resolution and use a less enlarged logical density.
PRODUCT_SYSTEM_PROPERTIES += ro.sf.lcd_density=400

# Use the HyperOS brightness calibration for Mist's built-in panel.
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/display/DF_Param.defaults.xml:$(TARGET_COPY_OUT_VENDOR)/etc/DF_Param.defaults.xml \
    $(LOCAL_PATH)/configs/display/display_id_4630947209283464321.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/displayconfig/display_id_4630947209283464321.xml

PRODUCT_PACKAGES += mist_display_param_init

# Match the stock optical fingerprint HAL's panel and touch settings.
PRODUCT_VENDOR_PROPERTIES += \
    ro.hardware.fp.fod=true \
    ro.hardware.fp.fod.location=low \
    ro.hardware.fp.fod.touch.ctl.version=2.0 \
    ro.hardware.fp.fod.lowlight.lux.threshold=3 \
    ro.hardware.fp.fod.lowlight.brightness.threshold=411 \
    ro.hardware.fp.mievent=true \
    ro.vendor.localhbm.enable=true \
    ro.vendor.display.fod_monitor_default_fps=120 \
    persist.vendor.sys.fp.expolevel=0x88 \
    persist.vendor.sys.fp.fod.location.X_Y=451,2109 \
    persist.vendor.sys.fp.fod.size.width_height=178,178

# Match stock Mist touch boost and idle timing.
PRODUCT_SYSTEM_PROPERTIES += \
    ro.surface_flinger.set_touch_timer_ms=200 \
    ro.surface_flinger.set_idle_timer_ms=1100 \
    ro.surface_flinger.use_content_detection_for_refresh_rate=true

# Stock CNSS reads this property to load the bundled Qualcomm perf client.
PRODUCT_VENDOR_PROPERTIES += ro.vendor.extension_library=libqti-perfd-client.so

# Match the stock dual-SIM radio defaults, including LTE and NR on both slots.
PRODUCT_SYSTEM_EXT_PROPERTIES += ro.telephony.sim_slots.count=2
PRODUCT_SYSTEM_PROPERTIES += \
    ro.telephony.default_network=33,33 \
    telephony.lteOnCdmaDevice=1

# Match the ART heap configuration shipped on Mist.
PRODUCT_SYSTEM_PROPERTIES += \
    dalvik.vm.heapstartsize=8m \
    dalvik.vm.heapsize=512m \
    dalvik.vm.heapgrowthlimit=256m \
    dalvik.vm.heaptargetutilization=0.75 \
    dalvik.vm.heapminfree=2m \
    dalvik.vm.heapmaxfree=8m

# Select the GPU drivers shipped with the stock mist vendor.
PRODUCT_VENDOR_PROPERTIES += \
    ro.hardware.egl=adreno \
    ro.hardware.vulkan=adreno \
    ro.opengles.version=196610 \
    vendor.gralloc.enable_snapalloc=1

# Select the hardware Gatekeeper service enabled by the stock Mist vendor.
PRODUCT_VENDOR_PROPERTIES += vendor.gatekeeper.is_security_level_spu=0

# Stock Mist and the software codec APEX register their Codec2 stores over AIDL.
PRODUCT_VENDOR_PROPERTIES += media.c2.hal.selection=aidl
# Stock Mist uses the Codec2 persistent surface when no OMX service is present.
PRODUCT_SYSTEM_PROPERTIES += debug.stagefright.c2inputsurface=-1

# Use the stock gadget controller and mount the MTP/PTP FunctionFS endpoints.
PRODUCT_VENDOR_PROPERTIES += \
    vendor.usb.controller=a600000.dwc3 \
    vendor.usb.use_ffs_mtp=1 \
    vendor.usb.use_gadget_hal=1

# Use the checkout's schema and configuration packages at their standard paths.
# TODO(mist): verify stock Bluetooth audio and USB compositions with these inputs.
PRODUCT_PACKAGES += \
    aidl_audio_set_configurations_bfbs \
    aidl_audio_set_scenarios_bfbs \
    android.hardware.hardware_keystore.xml \
    charger_res_images_vendor \
    features_com.android.virt.xml \
    hfp_codec_capabilities_xml \
    mkshrc_vendor \
    qspa_vendor.rc \
    usb_compositions.conf

# Translate Qualcomm's radio voice parameters for the AIDL Audio HAL.
PRODUCT_PACKAGES += qtiaudiohalvendorextn
PRODUCT_SYSTEM_EXT_PROPERTIES += ro.audio.ihaladaptervendorextension_enabled=true

# Use the checkout versions of these stock vendor components.
PRODUCT_PACKAGES += \
    android.hardware.drm-service.clearkey \
    checkpoint_gc \
    iw \
    libhapticgenerator \
    libcodec2_hidl_plugin \
    libbundleaidl \
    libdownmixaidl \
    libdynamicsprocessingaidl \
    libloudnessenhanceraidl \
    libreverbaidl \
    libvisualizeraidl


$(call inherit-product, vendor/xiaomi/mist/mist-vendor.mk)
