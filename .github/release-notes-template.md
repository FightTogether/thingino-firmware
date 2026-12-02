# Thingino 固件 {{RELEASE_VERSION}}

| 项目 | 值 |
| --- | --- |
| 固件版本 | `{{RELEASE_VERSION}}` |
| Release Tag | `{{TAG_NAME}}` |
| 构建日期 | {{DATE}} (UTC) |
| 分支 | `stable` |
| 提交 | `{{GIT_HASH}}` |
| 来源 | `firmware-stable` 工作流自动构建并发布 |

## 包含的文件

每个机型的 release assets 至少包含：

- `thingino-<机型>.bin` — 8 MiB 整片固件（U-Boot + env + kernel + rootfs + data），**编程器全片写用这个**
- `thingino-<机型>.bin.sha256sum` — SHA-256 校验文件
- 分组件镜像（Actions Artifacts）：`u-boot-lzo-with-spl.bin`、`uImage`、`rootfs.squashfs`、`rootfs.tar`

## 刷机前必读

1. **先校验再刷**：`shasum -a 256 -c thingino-<机型>.bin.sha256sum`，哈希不符不要写入。
2. **机型必须对上**：文件名中的 SoC / sensor / 网卡组合要与设备一致，不同机型分区布局不通用，切勿交叉刷写。
3. **本固件不含任何 WiFi 凭据**。首次启动后需串口执行 `wlan configure "SSID" "密码"`，再 `reboot` 使配置生效。
4. **编程器全片写请用 `.bin` 整片镜像**，不是 `uImage` 或 `rootfs.squashfs`；写入前先读出原片并留备份。
5. **首次上电不要插 TF 卡**：若卡内残留 `autoupdate-full.bin`，U-Boot 会再次自动刷写，覆盖刚写好的固件。
6. 刷完立刻验证：`fw_printenv -n bootdelay`（应能留出 Ctrl+C 中断启动的窗口）、`/etc` 是否可写（jffs2 overlay 正常挂载）、SSH 与预览画面是否正常。
7. overlay 分区必须不少于 **5 个擦除块（≥320 KiB）**。仓库构建守卫会在 data 分区过小时直接让构建失败；若启动日志出现 `jffs2: Too few erase blocks`，说明该固件不可用，请回退到上一个可用版本。
8. 远程 OTA 只适用于**分区布局未变**的升级；分区调整过的版本请整片写入，不要走 `sysupgrade`，否则会按旧偏移写错位。

## 变更记录

{{CHANGES}}

## 校验与追溯

- 所有 assets 的 SHA-256 可与 Actions 构建日志、`*.sha256sum` 交叉核对。
- 本说明由 `.github/scripts/generate-release-notes.sh` 自动生成，模板见 `.github/release-notes-template.md`。
- 若本次构建未全部成功，该 release 会保持 **pre-release**，不会被标记为 latest。
