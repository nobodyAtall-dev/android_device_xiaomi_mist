# SPDX-License-Identifier: Apache-2.0

# Keep the existing Android sound paths so saved selections still resolve.
MIST_STOCK_UI_SOUNDS := vendor/xiaomi/mist/proprietary/product/media/audio/ui
PRODUCT_COPY_FILES += \
    $(MIST_STOCK_UI_SOUNDS)/Effect_Tick.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/ui/Effect_Tick.ogg \
    $(MIST_STOCK_UI_SOUNDS)/Lock.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/ui/Lock.ogg \
    $(MIST_STOCK_UI_SOUNDS)/Unlock.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/ui/Unlock.ogg \
    $(MIST_STOCK_UI_SOUNDS)/charging.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/ui/ChargingStarted.ogg

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)
$(call inherit-product, device/xiaomi/mist/device.mk)
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

# Lineage's version makefile normalizes unofficial release channels.
ifeq ($(WITH_GAPPS),true)
override LINEAGE_BUILDTYPE := GAPPS
else
override LINEAGE_BUILDTYPE := VANILLA
endif

PRODUCT_NAME := lineage_mist
PRODUCT_DEVICE := mist
PRODUCT_BRAND := Redmi
PRODUCT_MODEL := Redmi Note 17 5G
PRODUCT_MANUFACTURER := Xiaomi
