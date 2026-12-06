# Vendor user IDs and filesystem records from stock HyperOS mist.

[AID_VENDOR_QTI_DIAG]
value: 2901

[AID_VENDOR_QDSS]
value: 2902

[AID_VENDOR_RFS]
value: 2903

[AID_VENDOR_RFS_SHARED]
value: 2904

[AID_VENDOR_ADPL_ODL]
value: 2905

[AID_VENDOR_QRTR]
value: 2906

[AID_VENDOR_THERMAL]
value: 2907

[AID_VENDOR_FASTRPC]
value: 2908

[AID_VENDOR_QTR]
value: 2909

[AID_VENDOR_NXP_STRONGBOX]
value: 2910

[AID_VENDOR_NXP_WEAVER]
value: 2911

[AID_VENDOR_SSGTZD]
value: 2912

[AID_VENDOR_THALES_STRONGBOX]
value: 2913

[AID_VENDOR_QCC]
value: 2914

[AID_VENDOR_NXP_AUTHSECRET]
value: 2915

[AID_VENDOR_THALES_WEAVER]
value: 2916

[AID_VENDOR_THALES_AUTHSECRET]
value: 2917

[system/vendor/bin/cnd]
mode: 0755
user: AID_SYSTEM
group: AID_SYSTEM
caps: 0x1000001400

[system/vendor/bin/hw/android.hardware.bluetooth@1.0-service-qti]
mode: 0755
user: AID_SYSTEM
group: AID_SYSTEM
caps: 0x1000001000

[system/vendor/bin/hw/android.hardware.bluetooth@1.0-service-qti-lazy]
mode: 0755
user: AID_SYSTEM
group: AID_SYSTEM
caps: 0x1000001000

[system/vendor/bin/ims_rtp_daemon]
mode: 0755
user: AID_RADIO
group: AID_RADIO
caps: 0x400

[system/vendor/bin/imsdatadaemon]
mode: 0755
user: AID_RADIO
group: AID_RADIO
caps: 0x400

[system/vendor/bin/imsrcsd]
mode: 0755
user: AID_RADIO
group: AID_RADIO
caps: 0x1800000400

[system/vendor/bin/loc_launcher]
mode: 0755
user: AID_GPS
group: AID_GPS
caps: 0xc0

[system/vendor/bin/pd-mapper]
mode: 0755
user: AID_SYSTEM
group: AID_SYSTEM
caps: 0x400

[system/vendor/bin/pm-service]
mode: 0755
user: AID_SYSTEM
group: AID_SYSTEM
caps: 0x400

[system/vendor/bin/slim_daemon]
mode: 0755
user: AID_GPS
group: AID_GPS
caps: 0x400

[system/vendor/bin/wcnss_filter]
mode: 0755
user: AID_BLUETOOTH
group: AID_BLUETOOTH
caps: 0x1000000000

[vendor/bin/cnd]
mode: 0755
user: AID_SYSTEM
group: AID_SYSTEM
caps: 0x1000001400

[vendor/bin/hw/android.hardware.authsecret-service.nxp-qti]
mode: 0755
user: AID_VENDOR_NXP_AUTHSECRET
group: AID_SYSTEM
caps: 0x800a00000

[vendor/bin/hw/android.hardware.authsecret-service.thales-qti]
mode: 0755
user: AID_VENDOR_THALES_AUTHSECRET
group: AID_SYSTEM
caps: 0xa00000

[vendor/bin/hw/android.hardware.bluetooth@1.0-service-qti]
mode: 0755
user: AID_BLUETOOTH
group: AID_BLUETOOTH
caps: 0x1000001000

[vendor/bin/hw/android.hardware.bluetooth@1.0-service-qti-lazy]
mode: 0755
user: AID_BLUETOOTH
group: AID_BLUETOOTH
caps: 0x1000001000

[vendor/bin/hw/android.hardware.security.keymint-service.strongbox-nxp]
mode: 0755
user: AID_VENDOR_NXP_STRONGBOX
group: AID_SYSTEM
caps: 0x800a00000

[vendor/bin/hw/android.hardware.security.keymint-service.strongbox-thales]
mode: 0755
user: AID_VENDOR_THALES_STRONGBOX
group: AID_SYSTEM
caps: 0xa00000

[vendor/bin/hw/android.hardware.weaver-service.nxp]
mode: 0755
user: AID_VENDOR_NXP_WEAVER
group: AID_SYSTEM
caps: 0x800a00000

[vendor/bin/hw/android.hardware.weaver-service.thales]
mode: 0755
user: AID_VENDOR_THALES_WEAVER
group: AID_SYSTEM
caps: 0xa00000

[vendor/bin/ims_rtp_daemon]
mode: 0755
user: AID_RADIO
group: AID_RADIO
caps: 0x400

[vendor/bin/imsdaemon]
mode: 0755
user: AID_RADIO
group: AID_RADIO
caps: 0x1800000400

[vendor/bin/imsdatadaemon]
mode: 0755
user: AID_RADIO
group: AID_RADIO
caps: 0x400

[vendor/bin/imsrcsd]
mode: 0755
user: AID_RADIO
group: AID_RADIO
caps: 0x1800000400

[vendor/bin/loc_launcher]
mode: 0755
user: AID_GPS
group: AID_GPS
caps: 0xc0

[vendor/bin/lowi-server]
mode: 0755
user: AID_GPS
group: AID_GPS
caps: 0x1000

[vendor/bin/pd-mapper]
mode: 0755
user: AID_SYSTEM
group: AID_SYSTEM
caps: 0x400

[vendor/bin/pm-service]
mode: 0755
user: AID_SYSTEM
group: AID_SYSTEM
caps: 0x400

[vendor/bin/sensors.qti]
mode: 0755
user: AID_SYSTEM
group: AID_SYSTEM
caps: 0x400

[vendor/bin/slim_daemon]
mode: 0755
user: AID_GPS
group: AID_GPS
caps: 0x400

[vendor/bin/wcnss_filter]
mode: 0755
user: AID_BLUETOOTH
group: AID_BLUETOOTH
caps: 0x1000000000

[vendor/bin/xtwifi-client]
mode: 0755
user: AID_GPS
group: AID_GPS
caps: 0

[vendor/firmware_mnt/image/*]
mode: 0771
user: AID_SYSTEM
group: AID_SYSTEM
caps: 0
