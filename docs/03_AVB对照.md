# OWW221 AVB 对照（官方 recovery.img vs 本树产物）

用户要求：**AVB 必须和官方 recovery 一模一样**。官方 `oww221 recovery.img` 的嵌入 vbmeta 是：

| 字段 | 官方 oww221 recovery.img | 本树（自编） | 一致？ |
| --- | --- | --- | --- |
| vbmeta 位置 | footer 末尾：offset 26537984 / size 2240 | 同位置结构（offset = 无 vbmeta 的镜像长度） | ✅ 结构一致 |
| algorithm_type | 2 = `SHA256_RSA4096` | `BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096` | ✅ |
| rollback_index | 1 | `BOARD_AVB_RECOVERY_ROLLBACK_INDEX := 1` | ✅ |
| flags | 0 | 不设 `--flags`（BoardConfig 里刻意删掉了 251 树的 `--flags 3`） | ✅ |
| rollback_index_location | 0 | `..._LOCATION := 0`；且 add_hash_footer 对非 chained 的 recovery 不传 loc | ✅ |
| release_string | `avbtool 1.1.0` | 同一份 AOSP/TWRP 11 的 avbtool | ✅ |
| descriptor #1 | hash: partition=`recovery`, sha256, salt 32 B, digest 32 B, image_size | 同（image_size 为自编镜像自己的未签名长度） | ✅ 类型/长度一致，digest 因镜像内容不同而不同 |
| descriptor #2 | property: `com.android.build.recovery.fingerprint` = `qti/monaco_go/monaco_go:11/RKQ1.220916.001/6:user/release-keys` | 同 key / 同值（`twrp_OWW221.mk` 的 `BUILD_FINGERPRINT` 就是这串） | ✅ |
| 额外 descriptor | 无 | 无 | ✅ |
| 签名公钥 | OPPO 的 key（1032 B，sha256 前缀 83ea2b96…） | AOSP `external/avb/test/data/testkey_rsa4096.pem`（同样 1032 B） | ❌ 无法一致（没有 OPPO 私钥） |
| salt / digest / 签名值 | — | — | ❌ 必然不同（salt 随机、内容不同、私钥不同） |

## 之前 251/231/261 自编镜像和官方 221 不一样的地方

1. **TeamWin 的 `build/make` 会给 recovery 的 vbmeta 额外塞两条 property 描述符**：
   ```
   --prop com.android.build.boot.os_version:$(PLATFORM_VERSION)
   --prop com.android.build.boot.security_patch:$(PLATFORM_SECURITY_PATCH)
   ```
   所以之前自编镜像的 vbmeta 里有 3 条 property（`recovery.fingerprint` + `boot.os_version=11` +
   `boot.security_patch=2099-12-31`），官方 221 只有 `recovery.fingerprint` 一条。
   → workflow 里的 **Align recovery AVB with stock OWW221** 步骤会在 repo sync 之后用 sed 把
   `build/make/core/Makefile` 里 `BOARD_AVB_RECOVERY_ADD_HASH_FOOTER_ARGS` 的那两行删掉，
   并断言只剩一条 `--prop`。
2. **`recovery.fingerprint` 的值**：之前是 `BUILD_FINGERPRINT := OPPO/OWW251/...`（机型指纹），
   官方 221 是平台指纹 `qti/monaco_go/monaco_go:11/RKQ1.220916.001/6:user/release-keys`。
   → 221 的 `twrp_OWW221.mk` 里 `BUILD_FINGERPRINT` 直接写官方这串；
   用户可见的 `ro.build.fingerprint` 仍由 `TW_OVERRIDE_SYSTEM_PROPS` 覆盖为 `OPPO/OWW221/...`。
3. **`PLATFORM_SECURITY_PATCH`**：251 树写 2099-12-31（twrpdtgen 模板残留），
   官方 221 default.prop 是 `ro.build.version.security_patch=2024-03-05` → 221 写 `2024-03-05`。
4. `BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3` 只作用于 `vbmeta.img`（不是 recovery 的嵌入 vbmeta），
   221 不需要，也不该有（官方 flags=0）→ BoardConfig 里删掉。

workflow 的 **Verify AVB matches stock OWW221 recovery** 步骤会在构建完成后用
`avbtool info_image` + 一段 Python 读字节，断言：alg=2 / rollback=1 / flags=0 / loc=0 /
release=`avbtool 1.1.0` / 只有一条 `com.android.build.*` property 且值为 qti/monaco_go 指纹、
没有 `boot.os_version` / `boot.security_patch`；不满足直接 fail，不会上传不一致的镜像。
