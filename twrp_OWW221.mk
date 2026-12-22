#
# TWRP product config - OPPO Watch (OWW221)
#

# 基础 AOSP product（必须有；vendor/twrp/config/common.mk 不继承任何 base）
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

$(call inherit-product, vendor/twrp/config/common.mk)
$(call inherit-product, device/oppo/OWW221/device.mk)

# 动态分区必须开：twrp.fstab 的 logical 挂载和 fastbootd 都依赖 liblp/super
PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_BUILD_SUPER_PARTITION := false

PRODUCT_DEVICE := OWW221
PRODUCT_NAME := twrp_OWW221
PRODUCT_BRAND := OPPO
PRODUCT_MODEL := OWW221
PRODUCT_MANUFACTURER := OPPO
PRODUCT_GMS_CLIENTID_BASE := android-oppo

# 运行时 prop 覆盖：lunch 目标名必须叫 twrp_OWW221，但要让系统里看到的身份和
# 真机一致，否则第三方 zip / 官方包的 updater assert 会直接拒装，例如：
#   E3004: This package is for "OWW221" product; this is a "twrp_OWW221"
#   —— 这句 assert 查的是 getprop("ro.product.name")
# PRODUCT_BUILD_PROP_OVERRIDES 会以环境变量形式覆盖生成 build.prop 用的 PRODUCT_*，
# 因此 ro.product.<分区>.name（以及由它派生的 ro.product.name）都会变成 OWW221。
PRODUCT_BUILD_PROP_OVERRIDES += \
    PRIVATE_BUILD_DESC="OWW221-user 11 RKQ1.220916.001.11_A.291.261009204239 01 release-keys" \
    PRODUCT_NAME=OWW221 \
    PRODUCT_DEVICE=OWW221 \
    PRODUCT_MODEL=OWW221 \
    PRODUCT_BRAND=OPPO \
    PRODUCT_MANUFACTURER=OPPO

# 注意：BUILD_FINGERPRINT 这里**不是** OPPO/OWW221/... 那个用户可见指纹，而是官方
# recovery 嵌入 vbmeta 里 property 描述符的值：
#   com.android.build.recovery.fingerprint=qti/monaco_go/monaco_go:11/RKQ1.220916.001/6:user/release-keys
# （官方 default.prop 的 ro.system.build.fingerprint / ro.bootimage.build.fingerprint 也是它）。
# BUILD_FINGERPRINT 会经 BUILD_FINGERPRINT_FROM_FILE 直接写进 AVB 描述符，写成
# qti/monaco_go/... 才能和官方一致；用户可见的 ro.build.fingerprint 由 BoardConfig 的
# TW_OVERRIDE_SYSTEM_PROPS 覆盖成 OPPO/OWW221/OWW221:11/...。
BUILD_FINGERPRINT := qti/monaco_go/monaco_go:11/RKQ1.220916.001/6:user/release-keys
