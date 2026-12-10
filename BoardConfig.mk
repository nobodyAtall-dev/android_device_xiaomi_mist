# SPDX-License-Identifier: Apache-2.0

DEVICE_PATH := device/xiaomi/mist
MIST_KERNEL_PATH := kernel/xiaomi/mist-prebuilt
ifeq ($(wildcard $(MIST_KERNEL_PATH)/Image),)
MIST_KERNEL_PATH := kernel/xiaomi/mist
endif

# Stock vendor reports arm64-v8a as its only ABI.
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := generic
TARGET_BOARD_PLATFORM := parrot
TARGET_BOOTLOADER_BOARD_NAME := parrot
TARGET_NO_BOOTLOADER := true
# The shared HyperOS vendor board API uses the 2024-04 vendor API level.
# The mist ODM's product launch SDK is declared separately in device.mk.
BOARD_SHIPPING_API_LEVEL := 202404
VENDOR_SECURITY_PATCH := 2026-05-05

# Stock HyperOS OS3.0.304.0.WPUMIXM uses boot, vendor_boot, init_boot and a
# dedicated recovery partition. Stock boot has no generic ramdisk.
BOARD_USES_GENERIC_KERNEL_IMAGE := true
BOARD_USES_FULL_RECOVERY_IMAGE := true
BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE := true
BOARD_RAMDISK_USE_LZ4 := true
BOARD_BOOT_HEADER_VERSION := 4
BOARD_INIT_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_BASE := 0x00000000
BOARD_KERNEL_PAGESIZE := 4096
# The build appends the bootconfig token when BOARD_BOOTCONFIG is populated.
BOARD_KERNEL_CMDLINE := video=vfb:640x400,bpp=32,memsize=3072000 nokaslr log_buf_len=2M mtdoops.fingerprint=mist:15/OS3.0.304.0.WPUMIXM:user swinfo.fingerprint=mist:15/OS3.0.304.0.WPUMIXM:user erofs.reserved_pages=64
BOARD_BOOTCONFIG := $(shell cat $(DEVICE_PATH)/bootconfig)
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION) --kernel_offset 0x00008000 --ramdisk_offset 0x01000000 --tags_offset 0x00000100 --dtb_offset 0x01f00000
BOARD_MKBOOTIMG_INIT_ARGS += --header_version $(BOARD_INIT_BOOT_HEADER_VERSION)
BOARD_RECOVERY_MKBOOTIMG_ARGS := --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
# Preserve the tested boot DTB and DTBO until source overlay ordering is verified.
BOARD_PREBUILT_DTBIMAGE_DIR := $(MIST_KERNEL_PATH)/dtbs
BOARD_PREBUILT_DTBOIMAGE := $(MIST_KERNEL_PATH)/dtbo.img
# Android and recovery use the tested Bionic-compatible UAPI headers.
TARGET_PREBUILT_KERNEL_HEADERS := $(MIST_KERNEL_PATH)/uapi/include/kernel-uapi-headers.tar.gz
# Enable explicitly when the Mist kernel sources and toolchain are available.
MIST_BUILD_FROM_SOURCE ?= false
ifeq ($(MIST_BUILD_FROM_SOURCE),true)
$(call soong_config_set_bool,QTI_GPT_UTILS,USE_PREBUILT_KERNEL_HEADERS,true)
MIST_KERNEL_SOURCE_ROOT := kernel/xiaomi/mist-source
TARGET_KERNEL_SOURCE := $(MIST_KERNEL_SOURCE_ROOT)/msm-kernel
TARGET_KERNEL_VERSION := 6.6
BOARD_KERNEL_IMAGE_NAME := Image
TARGET_KERNEL_CONFIG := gki_defconfig vendor/mist_perf.config
TARGET_KERNEL_STAGE_DEPMOD_METADATA := true
TARGET_KERNEL_CLANG_PATH := $(abspath $(MIST_KERNEL_SOURCE_ROOT)/clang-r510928)
TARGET_KERNEL_ADDITIONAL_FLAGS += \
    -j6 \
    PAHOLE=$(abspath prebuilts/kernel-build-tools/linux-x86/bin/pahole) \
    ROOT_DIR=$(abspath $(MIST_KERNEL_SOURCE_ROOT)) \
    KERNEL_DIR=msm-kernel \
    TARGET_BOARD_PLATFORM=parrot
TARGET_KERNEL_EXT_MODULE_ROOT := $(MIST_KERNEL_SOURCE_ROOT)/vendor
TARGET_KERNEL_EXT_MODULES := \
    qcom/opensource/mmrm-driver \
    qcom/opensource/mm-drivers/msm_ext_display \
    qcom/opensource/mm-drivers/sync_fence \
    qcom/opensource/audio-kernel \
    qcom/opensource/securemsm-kernel \
    qcom/opensource/camera-kernel \
    qcom/opensource/data-kernel/drivers/smem-mailbox \
    qcom/opensource/datarmnet-ext/mem \
    qcom/opensource/dataipa/drivers/platform/msm \
    qcom/opensource/datarmnet/core \
    qcom/opensource/datarmnet-ext/aps \
    qcom/opensource/datarmnet-ext/offload \
    qcom/opensource/datarmnet-ext/perf \
    qcom/opensource/datarmnet-ext/perf_tether \
    qcom/opensource/datarmnet-ext/sch \
    qcom/opensource/datarmnet-ext/shs \
    qcom/opensource/datarmnet-ext/wlan \
    qcom/opensource/display-drivers/msm \
    qcom/opensource/dsp-kernel \
    qcom/opensource/graphics-kernel \
    qcom/opensource/video-driver \
    qcom/opensource/wlan/platform \
    qcom/opensource/wlan/qcacld-3.0/.adrastea \
    qcom/opensource/bt-kernel
else
TARGET_PREBUILT_KERNEL := $(MIST_KERNEL_PATH)/Image
# Recovery consumes the installed ARM64 UAPI matching the stock Image.
TARGET_KERNEL_SOURCE := $(MIST_KERNEL_PATH)/uapi
TARGET_KERNEL_CONFIG := gki_defconfig
TARGET_FORCE_PREBUILT_KERNEL := true
endif

# The stock UFS kernel exposes boot LUN selection through BSG.
$(call soong_config_set_bool,QTI_GPT_UTILS,USE_BSG_FRAMEWORK,true)

# Physical partition lengths from the stock package's GPT tables.
BOARD_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_INIT_BOOT_IMAGE_PARTITION_SIZE := 8388608
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 104857600
BOARD_DTBOIMG_PARTITION_SIZE := 25165824

# liblp geometry from super.img (Virtual A/B, 3 metadata slots).
BOARD_SUPER_PARTITION_SIZE := 10200547328
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 10190061568
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := odm product system system_dlkm system_ext vendor vendor_dlkm
# Stock slot A allocations in bytes are odm 17195008, product 3339325440,
# system 719495168, system_dlkm 15286272, system_ext 637571072,
# vendor 669220864, vendor_dlkm 26017792, and mi_ext 1108955136.
# TODO(mist): verify runtime mi_ext dependencies and OTA handling before adding
# the Xiaomi-specific partition to the LineageOS payload.

BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDOR_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_EROFS_COMPRESSOR := lz4hc,9
BOARD_EROFS_SHARE_DUP_BLOCKS := true
TARGET_COPY_OUT_ODM := odm
TARGET_COPY_OUT_PRODUCT := product
TARGET_COPY_OUT_SYSTEM_EXT := system_ext
TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_SYSTEM_DLKM := system_dlkm
TARGET_COPY_OUT_VENDOR_DLKM := vendor_dlkm
TARGET_FS_CONFIG_GEN := $(DEVICE_PATH)/config.fs

# Vendor firmware aliases must exist in the read-only system-as-root image.
BOARD_ROOT_EXTRA_SYMLINKS += \
    /vendor/firmware_mnt:/firmware \
    /vendor/bt_firmware:/bt_firmware \
    /vendor/dsp:/dsp

BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
TARGET_USERIMAGES_USE_F2FS := true
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/recovery.fstab
# Stock recovery and vendor both advertise this MinUI pixel format.
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
# Use the next larger recovery resource set for legible menus on mist.
TARGET_RECOVERY_DENSITY := hdpi
TARGET_RECOVERY_UI_LIB := librecovery_ui_mist
BOARD_USES_METADATA_PARTITION := true
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/system_ext/private
# TODO(mist): verify userdata block-device size and wrapped-key F2FS mounting
# with adb shell getprop and adb shell dmesg. The bundled userdata image is
# 30 GiB and the package GPT leaves the userdata size for provisioning.

AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += boot dtbo init_boot odm product recovery system system_dlkm system_ext vbmeta vbmeta_system vendor vendor_boot vendor_dlkm

# TODO(mist): verify module ABI and first-stage load order with adb shell dmesg.
MIST_VENDOR_RAMDISK_MODULES := $(MIST_KERNEL_PATH)/modules/vendor_boot
MIST_VENDOR_MODULES := $(MIST_KERNEL_PATH)/modules/vendor_dlkm
MIST_SYSTEM_MODULES := $(MIST_KERNEL_PATH)/modules/system_dlkm

ifeq ($(MIST_BUILD_FROM_SOURCE),true)
# Reuse the tested partition load order. Keep stock modules where this source
# tree lacks the corresponding Mist implementation or ABI.
MIST_REMOVED_MIHW_MODULES := mi_schedule.ko metis.ko migt.ko
MIST_UNUSED_VENDOR_MODULES := binder_gki.ko millet_binder.ko millet_core.ko millet_hs.ko \
    millet_oem_cgroup.ko millet_pkg.ko millet_sig.ko mmrm_test_module.ko
MIST_TOUCH_MODULES := lct_tp.ko xiaomi_tp.ko qts.ko focaltech_fts.ko ft3683g_spi.ko gt9916k_spi.ko goodix_ts.ko
MIST_STOCK_BOOT_MODULES := binder_prio.ko bootinfo.ko io_monitor.ko kshrink_slabd.ko \
    mi_memory.ko mi_memqr.ko mi_rmap_efficiency.ko miev.ko perf_helper.ko sc.ko swinfo.ko ufs_qcom.ko
MIST_STOCK_VENDOR_MODULES := $(MIST_TOUCH_MODULES) hardwareinfo.ko mi_mempool.ko \
    mi_thermal_interface.ko nt36xxx-i2c.ko nxp-nci.ko simtray.ko ufs_ffu.ko
TARGET_KERNEL_ADDITIONAL_PREBUILT_MODULES := \
    $(addprefix $(MIST_VENDOR_RAMDISK_MODULES)/,$(MIST_STOCK_BOOT_MODULES)) \
    $(addprefix $(MIST_VENDOR_MODULES)/,$(MIST_STOCK_VENDOR_MODULES))
# Keep the UFS crypto build enabled. Package the stock host driver, which
# exports the Xiaomi UFS symbols used by mi_memory.
TARGET_KERNEL_REPLACED_MODULE_PATHS := kernel/drivers/ufs/host/ufs-qcom.ko
# Discard the WLAN module staged by the earlier module-name experiment.
TARGET_KERNEL_REPLACED_MODULE_PATHS += updates/wlan.ko
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(filter-out $(MIST_REMOVED_MIHW_MODULES),$(shell cat $(MIST_VENDOR_RAMDISK_MODULES)/modules.load))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := $(filter-out $(MIST_REMOVED_MIHW_MODULES),$(shell cat $(MIST_VENDOR_RAMDISK_MODULES)/modules.load.recovery)) \
    q6_pdr_dlkm.ko q6_notifier_dlkm.ko snd_event_dlkm.ko gpr_dlkm.ko spf_core_dlkm.ko adsp_loader_dlkm.ko \
    $(MIST_TOUCH_MODULES)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_BLOCKLIST_FILE := $(MIST_VENDOR_RAMDISK_MODULES)/modules.blocklist
BOARD_VENDOR_KERNEL_MODULES_LOAD := $(filter-out $(MIST_REMOVED_MIHW_MODULES) $(MIST_UNUSED_VENDOR_MODULES) cnss2.ko,$(shell cat $(MIST_VENDOR_MODULES)/modules.load))
BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE := $(MIST_VENDOR_MODULES)/modules.blocklist
BOARD_SYSTEM_KERNEL_MODULES_LOAD := $(filter-out ptp_kvm.ko,$(shell cat $(MIST_SYSTEM_MODULES)/modules.load))
SYSTEM_KERNEL_MODULES := $(BOARD_SYSTEM_KERNEL_MODULES_LOAD)
BOOT_KERNEL_MODULES := $(sort $(BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD) $(BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD))
TARGET_AUTO_COLLECT_KERNEL_MODULE_DEPS := true
else
BOARD_VENDOR_RAMDISK_KERNEL_MODULES := $(wildcard $(MIST_VENDOR_RAMDISK_MODULES)/*.ko)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(shell cat $(MIST_VENDOR_RAMDISK_MODULES)/modules.load)
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := $(shell cat $(MIST_VENDOR_RAMDISK_MODULES)/modules.load.recovery)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_BLOCKLIST_FILE := $(MIST_VENDOR_RAMDISK_MODULES)/modules.blocklist

# Keep the stock ADSP modules with their dependencies in the vendor ramdisk.
# A separate /lib/modules tree in recovery would replace the vendor ramdisk
# module metadata when the bootloader combines the ramdisks.
MIST_RECOVERY_ADSP_MODULES := q6_pdr_dlkm.ko q6_notifier_dlkm.ko snd_event_dlkm.ko gpr_dlkm.ko spf_core_dlkm.ko adsp_loader_dlkm.ko
BOARD_VENDOR_RAMDISK_KERNEL_MODULES += $(addprefix $(MIST_KERNEL_PATH)/modules/recovery/,$(MIST_RECOVERY_ADSP_MODULES))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD += $(MIST_RECOVERY_ADSP_MODULES)

# Stock DTBOs contain Goodix and FocalTech touch variants. Load their drivers
# with the recovery list while keeping the normal boot load list unchanged.
# TODO(mist): verify the active DTBO and touchscreen input in recovery.
MIST_RECOVERY_TOUCH_MODULES := lct_tp.ko xiaomi_tp.ko qts.ko focaltech_fts.ko ft3683g_spi.ko gt9916k_spi.ko goodix_ts.ko
BOARD_VENDOR_RAMDISK_KERNEL_MODULES += $(addprefix $(MIST_VENDOR_MODULES)/,$(MIST_RECOVERY_TOUCH_MODULES))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD += $(MIST_RECOVERY_TOUCH_MODULES)

BOARD_VENDOR_KERNEL_MODULES := $(wildcard $(MIST_VENDOR_MODULES)/*.ko)
# Mist's Adrastea WLAN probes via icnss2. The CNSS2 platform driver has no matching device.
BOARD_VENDOR_KERNEL_MODULES_LOAD := $(filter-out cnss2.ko,$(shell cat $(MIST_VENDOR_MODULES)/modules.load))
BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE := $(MIST_VENDOR_MODULES)/modules.blocklist

BOARD_SYSTEM_KERNEL_MODULES := $(wildcard $(MIST_SYSTEM_MODULES)/*.ko)
# The stock prebuilt includes ptp_kvm, but its clock probe fails on mist.
BOARD_SYSTEM_KERNEL_MODULES_LOAD := $(filter-out ptp_kvm.ko,$(shell cat $(MIST_SYSTEM_MODULES)/modules.load))
endif

# Match the stock AVB chain layout using the checkout's development key.
# TODO(mist): verify bootloader signing and rollback requirements on hardware.
BOARD_AVB_ENABLE := true
MIST_AVB_TEST_KEY := external/avb/test/data/testkey_rsa2048.pem
BOARD_AVB_KEY_PATH := $(MIST_AVB_TEST_KEY)
BOARD_AVB_ALGORITHM := SHA256_RSA2048

# Use Sky's top-level AVB flags for the unlocked bring-up. Keep the stock
# firmware descriptors and leave their partitions out of OTA writes.
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += \
    --flags 3 \
    --include_descriptors_from_image $(DEVICE_PATH)/avb/mist-stock-countrycode.vbmeta \
    --include_descriptors_from_image $(DEVICE_PATH)/avb/mist-stock-pvmfw.vbmeta
BOARD_AVB_BOOT_KEY_PATH := $(MIST_AVB_TEST_KEY)
BOARD_AVB_BOOT_ALGORITHM := SHA256_RSA2048
BOARD_AVB_BOOT_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_BOOT_ROLLBACK_INDEX_LOCATION := 3
BOARD_AVB_RECOVERY_KEY_PATH := $(MIST_AVB_TEST_KEY)
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA2048
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1
BOARD_AVB_VBMETA_SYSTEM := product system system_ext
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := $(MIST_AVB_TEST_KEY)
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA2048
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 2

DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE += $(DEVICE_PATH)/vintf/compatibility_matrix.xml

# Assemble stock SKU manifests here. The extractor keeps these XMLs as source inputs.
DEVICE_MATRIX_FILE := vendor/xiaomi/mist/proprietary/vendor/etc/vintf/compatibility_matrix.xml
MIST_VENDOR_VINTF := vendor/xiaomi/mist/proprietary/vendor/etc/vintf
DEVICE_MANIFEST_SKUS := parrot ravelin
DEVICE_MANIFEST_PARROT_FILES := $(MIST_VENDOR_VINTF)/manifest_parrot.xml
DEVICE_MANIFEST_RAVELIN_FILES := $(MIST_VENDOR_VINTF)/manifest_ravelin.xml

MIST_ODM_VINTF := vendor/xiaomi/mist/proprietary/odm/etc/vintf
ODM_MANIFEST_SKUS := hcesim_dsds hcesim_ssss hcesimese_dsds hcesimese_ssss nonfc_dsds nonfc_ssss
ODM_MANIFEST_HCESIM_DSDS_FILES := $(MIST_ODM_VINTF)/manifest_hcesim_dsds.xml
ODM_MANIFEST_HCESIM_SSSS_FILES := $(MIST_ODM_VINTF)/manifest_hcesim_ssss.xml
ODM_MANIFEST_HCESIMESE_DSDS_FILES := $(MIST_ODM_VINTF)/manifest_hcesimese_dsds.xml
ODM_MANIFEST_HCESIMESE_SSSS_FILES := $(MIST_ODM_VINTF)/manifest_hcesimese_ssss.xml
ODM_MANIFEST_NONFC_DSDS_FILES := $(MIST_ODM_VINTF)/manifest_nonfc_dsds.xml
ODM_MANIFEST_NONFC_SSSS_FILES := $(MIST_ODM_VINTF)/manifest_nonfc_ssss.xml

# TODO(mist): verify ro.boot.product.vendor.sku, ro.boot.product.hardware.sku,
# HAL availability and SELinux denials with adb shell getprop / adb shell dmesg.
