# Redmi K20 Pro (raphael) — XenoOP HyperOS 2 (Android 14) 投屏白屏 + NFC 崩溃 修复集

目标包：XenoOP HyperOS 2 | Redmi K20 Pro | Android 14（Legacy/Ext4，NFC 版，2025-03-23 构建，`OS2.0.1.0.UKOCNXM`，内核 `4.14.339-openela-MiuiCX-V3-HyperOS`）。

这是对移植包 **vendor 配置** 的两处最小修改，不需要重编内核/系统，root（APatch/其他）或未 root 均可操作（需要能写入 `/vendor`）。两个修复可独立使用。

---

## 修复 1：妙享桌面 / 流转 / 投屏 → 平板白屏（触控正常）

**现象**：小米互传文件互传正常、NFC 贴平板能触发流转、平板能触控手机，但平板一直是白屏。刚刷完包、未 root 时同样存在。

**根因**：投屏默认使用 codec2 硬编 `c2.qti.avc.encoder`，在该移植包上初始化异常：

```
QC2V4l2Codec: [avcE_xx] unknown/unsupported param Output::SyncFrameInterval index = 0x52002005
QC2V4l2Codec: [avcE_xx] OPAQUE is not a supported pixel format!
QC2Comp:      [avcE_xx] configureCodec: Failed to set updated param Input::PixelFormat
QC2V4l2Codec: [avcE_xx] unknown/unsupported param Output::PFrameCount index = 0x52008002
```

编码流不正常，平板收端缓冲估计走高，手机端 MiPlay `RTPSender` 陷入死循环：

```
onGetEstimateInfo bufferTime[777~1928]
drop onGetEstimateInfo ... RequestIDRFrame
drop onGetEstimateInfo ... dropRtpPacket[270]
receive idr frame
```

平板一直拿不到可解码画面 → 白屏。已排除：root/模块（未 root 原版 boot 复现）、NFC/桌面模式设置、互传组件版本（升到 K60E 同款 `com.xiaomi.mirror 16.03.30-25.10.29.1`，内置 MiPlay `release1.3 / 2.2.5071811`，与平板完全一致，仍白屏）。

**修复**：删除 `vendor/etc/media_codecs_c2.xml` 中 `<MediaCodec name="c2.qti.avc.encoder" type="video/avc"> ... </MediaCodec>` 整块（23 行）。系统投屏编码自动回退到旧 OMX 硬件编码器 `OMX.qcom.video.encoder.avc`。

**验证**：重启后日志：

```
ScreenHardEncoder-0: createByType: OMX.qcom.video.encoder.avc
```

不再出现 OPAQUE/PixelFormat 报错，`bufferTime` 丢包死循环消失，平板画面正常显示、触控正常。

**副作用**：全局移除了 codec2 的 H.264 硬编（HEVC `c2.qti.hevc.encoder` 未动）。依赖 H.264 的录屏 / 相机 H.264 录像 / 视频通话会改用 `OMX.qcom.video.encoder.avc` 或软件编码，可能略增耗电/发热；投屏本身走的仍是 OMX 硬件编码。

---

## 修复 2：NFC 贴 MIFARE 卡（门禁卡等）→ NFC 反复崩溃

**现象**：贴普通手机 / 部分卡正常，但贴 MIFARE 类卡时 NFC 失效、`com.android.nfc` 约每 13 秒重启一次，状态卡在 `turning on`。

**根因**：`NQNfcNci`（`libsn100nfc-nci-v1.so`）MIFARE 流程走到 `rw_mfc_process_error()` → HAL 写数据失败；旧 NXP HAL 在 `phNxpNciHal_write_unlocked()` 直接 `SIGABRT`；`com.android.nfc` 随之 `SIGABRT`（`NfcHalDeathRecipient::serviceDied`）。

**修复**：`vendor/etc/libnfc-nxp.conf` 第 30 行：

```
-MIFARE_READER_ENABLE=0x01
+MIFARE_READER_ENABLE=0x00
```

**验证**：贴手机、校园卡、平板触发流转均正常，NFC 不再崩溃（`mState=on` 稳定）。

**副作用**：NXP MIFARE Classic reader 被关闭，MIFARE 门禁卡读取/模拟类功能不可用（普通 NFC-A/B/F、NDEF、碰一碰流转正常）。如需恢复 MIFARE 读取，还原该文件即可（但 MIFARE 卡崩溃问题会回来）。

---

## 仓库内容

```
vendor/etc/media_codecs_c2.xml   直接替换用（修复 1 后）
vendor/etc/libnfc-nxp.conf       直接替换用（修复 2 后）
orig/vendor/etc/                 原版基线文件（用于还原 / 生成 patch）
patches/*.patch                  两个文件的 unified diff
scripts/apply-to-device.sh       用 adb + su 在已开机设备上写入两处修复并重启
scripts/revert-on-device.sh      还原两处 vendor 配置并重启
docs/evidence.md                 关键日志摘录（修复前后）
```

## 应用方法

前提：手机已开 root ADB（APatch `su` 或任意可写 `/vendor` 的 root），`/vendor` 可以 `mount -o remount,rw /vendor`。

```sh
# 在仓库根目录，连好 adb 后
sh scripts/apply-to-device.sh
```

或手动：

```sh
adb push vendor/etc/media_codecs_c2.xml /data/local/tmp/mc2.xml
adb push vendor/etc/libnfc-nxp.conf     /data/local/tmp/libnfc-nxp.conf
adb shell "su -c 'mount -o remount,rw /vendor; \
  cp /data/local/tmp/mc2.xml /vendor/etc/media_codecs_c2.xml; \
  cp /data/local/tmp/libnfc-nxp.conf /vendor/etc/libnfc-nxp.conf; \
  chmod 644 /vendor/etc/media_codecs_c2.xml /vendor/etc/libnfc-nxp.conf; \
  restorecon /vendor/etc/media_codecs_c2.xml /vendor/etc/libnfc-nxp.conf; \
  sync; mount -o remount,ro /vendor; reboot'"
```

还原：

```sh
sh scripts/revert-on-device.sh
```

（或手动把 `orig/vendor/etc/*` 推回对应位置，`chmod 644` + `restorecon` + `reboot`。）

## 注意

- 重新刷这个移植包 / 刷回 vendor 分区会覆盖这两处修改；白屏与 NFC 崩溃会回来，重新应用即可。
- 两处修改只涉及 `vendor/etc` 下两个文本配置文件；`chmod 644` 与 `restorecon` 要保持（SELinux 上下文 `u:r/object_r:vendor_configs_file:s0` 类，`restorecon` 会自动设对）。
- 修复 1 不需要 root 存在于开机流程中；APatch 等 root 方案与本修复互不影响。
- 本仓库仅包含配置文本与补丁，不包含任何 Xiaomi 专有二进制/ROM 镜像；ROM 本体请从原作者（XenoOP / Telegram @miuimind_raphael）获取。
