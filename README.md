# OPPO Watch (OWW221) — TWRP 3.7.0_11 设备树

由 OWW251（Watch X2）的 `crypto-4.1` 设备树派生，内核 / dtb / recovery_dtbo / 机型属性 / AVB
全部换成 **OWW221 本机官方镜像**（`oww221 recovery.img` / `oww221 boot.img`，2026-10，
`OWW221_11_A.291.261009204239`）里解析出来的值。

平台：Qualcomm monaco_go（SDW4100 class），纯 32 位 arm（armeabi-v7a），A-only，super 动态分区。

| 项 | 值 |
| --- | --- |
| 机型 | OPPO Watch |
| 设备代号 | OWW221 |
| 固件基线 | OWW221_11_A.291（`ro.build.version.ota=OWW221_11.A.291_2910_202610092015`） |
| fingerprint | `OPPO/OWW221/OWW221:11/RKQ1.220916.001.11_A.291.261009204239/01:user/release-keys` |
| hardware id | XH907（`ro.separate.soft=22907`） |
| 屏幕 | 320 dpi（`ro.sf.lcd_density=320`），沿用 `TW_THEME := watch_mdpi` + `TW_ROUND_SCREEN := true` |
| 内核 | `prebuilt/zImage` 取自 221 官方 recovery.img（md5 `33c8bab3c3b401562e17e55f14401fb4`） |
| dtb / dtbo | `prebuilt/dtb.img`、`prebuilt/dtbo.img` 取自 221 官方 recovery.img（与 OWW231 prebuilt 字节相同） |
| 触摸 | dtbo：`focaltech@38` / `focaltech,fts`；`TW_INPUT_BLACKLIST := "hbtp_vm"` 沿用 231 的写法，实机无效再换 |
| USB | DT：`dwc3@4e00000` → `sys.usb.controller` 写死 `4e00000.dwc3` |
| 动态分区组 | `qti_dynamic_partitions`：system / system_ext / vendor / product（同 251/231/261） |

## AVB：和官方 recovery 对齐（重点）

官方 `oww221 recovery.img` 的嵌入 vbmeta（offset 26537984，size 2240）：

* `SHA256_RSA4096`，`rollback_index=1`，`flags=0`，`rollback_index_location=0`，`release_string="avbtool 1.1.0"`
* descriptors 只有两条：
  1. hash：`partition=recovery`, sha256, salt 32 B, digest 32 B
  2. property：`com.android.build.recovery.fingerprint` = `qti/monaco_go/monaco_go:11/RKQ1.220916.001/6:user/release-keys`

本树的处理（细节见 `docs/03_AVB对照.md`）：

* `BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096`、`ROLLBACK_INDEX := 1`、`ROLLBACK_INDEX_LOCATION := 0`，
  **没有** `--flags 3`（251 树那行已删，官方 221 是 flags 0）；
* `BUILD_FINGERPRINT := qti/monaco_go/monaco_go:11/RKQ1.220916.001/6:user/release-keys`
  （只有写这个，vbmeta 里 `recovery.fingerprint` 才和官方同值；界面上的 `ro.build.fingerprint`
  由 `TW_OVERRIDE_SYSTEM_PROPS` 覆盖为 `OPPO/OWW221/...`）；
* TeamWin 的 `build/make` 会给 recovery 额外塞 `boot.os_version` / `boot.security_patch` 两条
  property 描述符（官方没有）→ workflow 里的 *Align recovery AVB with stock OWW221* 步骤会用 sed
  把 `build/make/core/Makefile` 里 `BOARD_AVB_RECOVERY_ADD_HASH_FOOTER_ARGS` 的那两行删掉；
* 构建后 *Verify AVB matches stock OWW221 recovery* 步骤用 `avbtool info_image` + 读字节断言上述
  所有字段/描述符；不一致直接失败，不会上传。

唯一不可能一致的是签名私钥：官方用的是 OPPO 的 key（1032 B 公钥，sha256 前缀 `83ea2b96…`）。
从 build #3 起本树改用自己的自定义 key `keys/oww221_avb_rsa4096.pem`（RSA-4096，avbtool 导出的
`.avbpubkey` 1032 B，见 `docs/04_签名密钥.md`），之前用的是 AOSP testkey_rsa4096.pem。
salt 随机、digest 随镜像内容变化，也必然不同。

## 树里带了什么（相对 251 原树的继承项）

从 OWW251 `crypto-4.1` 原样带过来的功能：

* **/data 解密（纯 FBE + wrappedkey_v0）**：`TW_INCLUDE_CRYPTO` / `TW_INCLUDE_CRYPTO_FBE` /
  `TW_INCLUDE_FBE_METADATA_DECRYPT`，`patches/0001..0004` 四个 TWRP 源码补丁
  （keymaster 4.1 直取、解密流程、硬件包裹密钥 wrappedkey_v0、keymaster 等待重试），
  `prebuilt/` 下的 vendor keymaster/gatekeeper/qseecom blob 与 5 个 system/lib .so。
* **重启又进 TWRP 的修复**：`fix-bcb.sh`（开机清 misc BCB）+ `rebootsystem.sh`；
* **fastbootd**：`TW_INCLUDE_FASTBOOTD`，`init.recovery.qcom.rc` 里 fastboot 切换时解绑/清 `ffs.ready`；
* **EDL / Download 菜单**：`TW_HAS_EDL_MODE` / `TW_HAS_DOWNLOAD_MODE` + `rebootedl.sh`；
* **没有**「覆盖官方 recovery」功能（无 `install-twrp.sh`，`twrp.fstab` 的 `/recovery` 无 `flashimg=1`）。

## 构建

推上去后在 GitHub Actions 手动跑 **Build TWRP (OWW221)**（或 `workflow_dispatch`）。
产物：`out/target/product/OWW221/recovery.img`，artifact 名 `twrp-OWW221-<run_number>`。

本地等价：

```
mkdir -p device/oppo && cp -a <本仓库> device/oppo/OWW221
source build/envsetup.sh && lunch twrp_OWW221-eng && m recoveryimage
```

TWRP 11 minimal manifest：`platform_manifest_twrp_aosp` 分支 `twrp-11`。

## 刷入

```
fastboot flash recovery recovery.img
fastboot reboot recovery   # 或 adb reboot recovery
```

按之前三台的要求，`twrp.fstab` 里的 `/recovery` 不带 `flashimg=1`，所以 TWRP 的
Install → Install Image 里选不到 Recovery 分区；回滚原厂 recovery 用 OFP 里的 recovery.img
走 fastboot / EDL。

## 仍需实机确认

1. **触摸**：`TW_INPUT_BLACKLIST := "hbtp_vm"` 沿用 231/261；如果 221 上触摸无响应，
   TWRP 终端 `getevent -p` 看设备名后改 BoardConfig。
2. **odm / sdcard**：官方 221 `recovery.fstab` 里有 `odm`（logical）和 `/dev/block/mmcblk1p1 /sdcard`；
   同平台 super 实际只建 4 个 logical 分区，这里先按 251 的做法没写。真机 `lpdump` 若有 odm 再补。
3. **/data 解密**：crypto 链路继承自 251（那台已跑通）；221 第一次开机后跑一下终端里的
   `twrp-crypto-check.sh`，日志在 `/tmp/recovery.log` / `/data/local/tmp/twrp-recovery.log`。
4. **亮度路径**：`/sys/class/backlight/panel0-backlight/brightness`（与官方 init rc 写的一致）。

## 目录

```
BoardConfig.mk                         # 内核头 / 分区 / AVB / TW_*（221 的值）
device.mk / twrp_OWW221.mk             # product 配置 + BUILD_FINGERPRINT
recovery/root/init.recovery.qcom.rc    # /dev/block 链接、UDC 名、crypto HAL 服务、fastbootd 修正
recovery/root/system/etc/twrp.fstab    # TWRP 挂载表
recovery/root/system/etc/recovery.fstab# init + fastbootd 用（fs_mgr 格式）
recovery/root/system/bin/*             # fix-bcb.sh / rebootsystem.sh / rebootedl.sh / start-hal.sh /
                                       # start-keymaster.sh / twrp-crypto-check.sh / twrp-log-saver.sh
prebuilt/                              # 221 的 zImage/dtb/dtbo + crypto blobs
patches/0001..0004                     # TWRP 源码补丁（keymaster 4.1 / wrappedkey 等）
docs/01_OWW221_镜像解析.txt            # 官方镜像解析证据
docs/02_OWW221_原厂recovery.fstab.txt
docs/03_AVB对照.md                     # AVB 逐字段对照
docs/from-OWW251/                      # 251 树继承来的过程文档（参考用，机型信息是 251 的）
.github/workflows/build.yml            # 云编译 + AVB 对齐/校验
```
