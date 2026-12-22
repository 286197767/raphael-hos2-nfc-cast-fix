# 关键日志证据（摘录）

设备：Redmi K20 Pro (raphael)，XenoOP HyperOS 2 A14 移植包（OS2.0.1.0.UKOCNXM，内核 4.14.339-openela-MiuiCX-V3-HyperOS）。

## 1. 投屏白屏（修复前）

来自 `cast_test3.log` / `cast_test5.log`（修复前，含用 K60E 同款 `com.xiaomi.mirror 16.03.30-25.10.29.1`、MiPlay `release1.3 / 2.2.5071811` 测试）：

```
E/QC2V4l2Codec( 1181): [avcE_13]  OPAQUE is not a supported pixel format!
E/QC2Comp     ( 1181): [avcE_13] configureCodec: Failed to set updated param Input::PixelFormat
W/QC2V4l2Codec( 1181): [avcE_13] unknown/unsupported param Output::SyncFrameInterval index = 0x52002005
W/QC2V4l2Codec( 1181): [avcE_13] unknown/unsupported param Output::PFrameCount index = 0x52008002
...
I/QC2Comp     ( 1181): [avcE_13] Stats: Works: Q(433)/Done(433)| Stream: 30.00fps 10.3Mbps
...
D/MiPlay_MIUI MiPlay_RTPSender: [onGetEstimateRttLostrateAndBuffertime] onGetEstimateInfo bufferTime[777]
D/MiPlay_MIUI MiPlay_RTPSender: [onGetEstimateRttLostrateAndBuffertime] drop onGetEstimateInfo bufferTime[777] RequestIDRFrame
D/MiPlay_MIUI MiPlay_RTPSender: [onGetEstimateRttLostrateAndBuffertime] drop onGetEstimateInfo bufferTime[777] dropRtpPacket[270]
D/MiPlay_MIUI MiPlay_RTPSender: [queueTSPackets] receive idr frame
...（bufferTime 777~1928ms 循环，请求 IDR → 丢 270 个 RTP 包 → 再请求）
```

已排除项：
- 未 root 的原版 `boot_HOS2.img` 下同样白屏（`cast_test3.log`）；
- 升级到 K60E 同款组件（互传 3.9.6 / mirror 16.03.30 / milink 16.3.6.0 / mi_connect 4.3.132.10，平板回报 MiPlay `release1.3 2.2.5071811`）后仍然白屏（`cast_test5.log`）；
- `force_desktop_mode_on_external_displays` 已为 0。

## 2. 投屏修复后

来自 `cast_test6.log`（删除 `c2.qti.avc.encoder` 条目并重启后）：

```
D/ScreenHardEncoder-0( 4342): createByType: OMX.qcom.video.encoder.avc
I/MediaCodec( 4342): [mId: 0] [video-debug-enc] configure: ClientName: ... ComponentName: OMX.qcom.video.encoder.avc
```

- 不再出现 `OPAQUE is not a supported pixel format` / `Input::PixelFormat` 报错；
- RTPSender 的 `bufferTime` 丢包死循环在起播数秒后停止，平板端画面正常显示、触控正常（用户确认）。

## 3. NFC 贴 MIFARE 卡崩溃循环（修复前）

```
I/ActivityManager: Process com.android.nfc (pid 22976) has died: pers PER
I/ActivityManager: Process com.android.nfc (pid 23077) has died: pers PER
I/ActivityManager: Process com.android.nfc (pid 23211) has died: pers PER
（约每 13 秒一轮；期间 dumpsys nfc mState=turning on）

Fatal signal 6 (SIGABRT) in tid 23072 (nfc@1.2-service)
  #01 pc ... /vendor/lib64/nfc_nci.nqx.default.hw.so (phNxpNciHal_write_unlocked(...))
  #02 pc ... /vendor/lib64/nfc_nci.nqx.default.hw.so (phNxpNciHal_write(...))
  #03 pc ... /vendor/bin/hw/vendor.nxp.hardware.nfc@1.2-service

Fatal signal 6 (SIGABRT) in tid 22999 (HwBinder:22976_), pid 22976 (com.android.nfc)
  Abort message: 'Failed HIDL return status not checked...'
  #01 pc ... NQNfcNci.apk!libsn100nfc-nci-v1.so (NfcHalDeathRecipient::serviceDied)
  ...
  #09 pc ... NQNfcNci.apk!libsn100nfc-nci-v1.so (rw_mfc_process_error)
  #10 pc ... nfc_process_quick_timer_evt
```

修复后（`vendor/etc/libnfc-nxp.conf` 中 `MIFARE_READER_ENABLE=0x00`）：

- NFC `mState=on` 稳定；贴手机、校园卡正常，贴平板可正常触发流转；
- 不再出现 `com.android.nfc` / HAL `SIGABRT` 循环；
- 代价：MIFARE Classic 读卡（门禁卡模拟类）不可用。
