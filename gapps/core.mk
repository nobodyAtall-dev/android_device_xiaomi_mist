# SPDX-License-Identifier: Apache-2.0

PRODUCT_SOONG_NAMESPACES += vendor/gapps/arm64 vendor/gapps/common

PRODUCT_PACKAGES += \
    GmsCore \
    GoogleServicesFramework \
    Phonesky

PRODUCT_COPY_FILES += \
    device/xiaomi/mist/gapps/privapp-permissions-mist-gapps-product.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/privapp-permissions-mist-gapps-product.xml \
    device/xiaomi/mist/gapps/privapp-permissions-mist-gapps-system-ext.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/privapp-permissions-mist-gapps-system-ext.xml \
    device/xiaomi/mist/gapps/sysconfig-mist-gapps.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/sysconfig/sysconfig-mist-gapps.xml
