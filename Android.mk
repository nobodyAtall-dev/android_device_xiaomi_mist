# SPDX-License-Identifier: Apache-2.0

LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),mist)
# Keep the descriptor blobs available when releasetools rebuilds vbmeta from target files.
$(call add-radio-file,avb/mist-stock-countrycode.vbmeta)
$(call add-radio-file,avb/mist-stock-pvmfw.vbmeta)

$(PRODUCT_OUT)/vbmeta.img: $(LOCAL_PATH)/avb/mist-stock-countrycode.vbmeta \
    $(LOCAL_PATH)/avb/mist-stock-pvmfw.vbmeta
endif
