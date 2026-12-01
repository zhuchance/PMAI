# Air724UG 短信转发 · 来电通知 · 语音信箱

> 基于 Air724UG（LuatOS-Air / RDA8910）的 4G 模块 Lua 脚本项目：把 SIM 卡收到的短信与来电事件
> 推送到多个通知渠道，并支持通过短信指令与 POWERKEY 菜单控制设备。
> 本仓库包含业务脚本与配套底层固件（`core/*.pac`）。

---

## 中文文档

### 1. 项目简介

设备插卡联网后常驻运行：新短信、来电、开机、SIM 插拔等事件会先进入本地消息队列，再由已启用的
通知渠道发出；断网时消息保留在队列中，联网后自动补发。除推送外，设备本身还提供 TTS 语音菜单，
可在没有网络的情况下通过按键查询状态、回拨电话、切换卡槽、重启或关机。

### 2. 功能特性

- **短信转发**：新短信进入队列后按配置的渠道推送，支持多渠道同时发送。
- **通知渠道**：`custom_post`、`telegram`、`pushdeer`、`bark`、`dingtalk`、`feishu`、`wecom`、
  `pushover`、`inotify`、`next-smtp-proxy`、`gotify`、`serverchan`，可按需启用多路。
- **来电通知与来电动作**：无操作 / 自动接听 / 挂断 / 接听后挂断 / 30 秒后自动接听。
- **白名单控制**：仅白名单号码可下发指令，支持切换卡槽（重启生效）与查询呼转状态。
- **语音播报**：TTS 播报菜单项、来电铃声、短信验证码。
- **POWERKEY 菜单**：扬声器 / 通话 / 麦克音量、全部静音、回拨电话、测试通知、网卡、短信播报、
  历史短信、来电动作、开机通知、流量 / 温度 / 时间 / 信号 / 内存 / 电压查询、状态指示灯、
  切换卡槽、重启、关机。
- **运维能力**：NTP 校时、定时查询温度与信号、SIM 热插拔检测、短信存储满自动清理。
- **虚拟 U 盘**：配合 `core` 目录下的底层固件，可在 `/usbmsc0` 保存历史短信，插 USB 后当 U 盘读取。

### 3. 目录结构

| 路径 | 内容 | 说明 |
|---|---|---|
| `core/` | `LuatOS-Air_V4029_*.pac` | 底层固件，需先用刷机工具烧录，支持虚拟 U 盘等功能 |
| `script/main.lua` | 启动入口 | 模块加载、音频通道、指示灯、SIM 热插拔、开机通知、`sys.run()` |
| `script/config.lua` | 用户配置 | 通知渠道、白名单、来电动作、短信播报等，由 `nvm` 持久化 |
| `script/lib/` | 官方驱动库 | `cc` 通话、`sms` 短信、`audio` 音频、`record` 录音、`net` 网络、`ril` AT 通道等 |
| `script/utils/` | 自封装工具 | `util_notify` 推送队列、`util_http` 同步 HTTP、`util_mobile` 运营商、`util_audio` 播放、`util_ntp` 校时 |
| `script/handler/` | 业务逻辑 | `handler_sms` 短信、`handler_call` 来电、`handler_powerkey` 按键菜单 |
| `script/audio/` | 提示音资源 | 铃声、短信提示音、接听/挂断录音 |

### 4. 配置说明（`script/config.lua`）

配置通过 `nvm.init("config.lua")` 加载并持久化到模块内部存储，修改后重新下载脚本即可生效。

| 配置项 | 说明 |
|---|---|
| `NOTIFY_TYPE` | 启用的通知渠道数组，可同时配置多个 |
| `PUSHDEER_KEY` / `BARK_KEY` / `DINGTALK_WEBHOOK` / `DINGTALK_SECRET` / `FEISHU_WEBHOOK` 等 | 各渠道的凭据，**仓库中均为占位符，需自行填写** |
| `CUSTOM_POST_URL` / `CUSTOM_POST_BODY_TABLE` | 自定义 POST，支持 `x-www-form-urlencoded` 与 `application/json`，`{msg}` 会被替换为通知内容 |
| `SMS_CONTROL_WHITELIST_NUMBERS` | 白名单号码；注释掉或留空则禁止所有远程控制 |
| `CALL_IN_ACTION` | `0` 无操作、`1` 自动接听、`2` 挂断、`3` 接听后挂断、`4` 30 秒后接听 |
| `SMS_TTS` | `0` 关闭、`1` 仅验证码、`2` 全部播报 |
| `AUDIO_VOLUME` / `CALL_VOLUME` / `MIC_VOLUME` | 音量等级，也可通过按键菜单调整 |
| `NOTIFY_RETRY_MAX` | 单条通知最大重试次数（默认 100，失败间隔 5 秒） |
| `LED_ENABLE` / `RNDIS_ENABLE` / `PIN_CODE` | 指示灯、RNDIS 网卡、SIM PIN 码 |

短信指令（仅白名单号码生效）：

| 指令 | 作用 |
|---|---|
| `SIMSWITCH` | 切换到另一张 SIM 卡并重启 |
| `CCFC,?` | 查询所有呼转状态 |

### 5. 编译与烧录

1. 用刷机工具（Luatools 等）烧录 `core/LuatOS-Air_V4029_RDA8910_RFTIPMSTSVT_0x70000.pac`。
2. 用 LuatIDE 打开 `script/` 目录，下载脚本到模块 `/lua`。
3. 插入 SIM 卡与天线，开机后等待注册网络；开机约 1 分钟后发送开机通知。
4. 如需通话与语音播报，建议外接扬声器与麦克风。

### 6. 当前状态与已知问题

以下为对照代码核对后的实际情况，供二次开发参考：

- **语音信箱未接通**：脚本中没有任何 `record.start` 调用，`UPLOAD_URL`、`TTS_TEXT` 处于注释状态，
  留言录音与上传链路尚未实现。
- **来电动作 3 未实现**：`3`（接听后挂断）与 `1` 走同一分支，接通后统一在 `call_max_time`
  （300 秒）后挂断，无法立即挂断。
- **铃声被抑制**：来电时 `CALL_IN` 已置位，而 RING 上报只在 `CALL_IN` 为假时播放铃声。
- **短信播报未读取配置**：含「验证码」的短信会直接播报，不受 `SMS_TTS` 控制。
- **历史短信菜单无内容**：`LATEST_SMS` 从未赋值，`usbmsc.write` 未被调用。
- **短信控制指令不完整**：仅实现 `SIMSWITCH` 与 `CCFC,?`，文档中提到的 `CALL`、`SMS`、
  `CCFC` 设置/关闭未实现。
- **推送成功判定偏宽**：HTTP 状态码 200–499 均视为成功，地址填错时不会重试。

### 7. 安全提示

仓库内所有凭据（PushDeer、钉钉、飞书等）与手机号白名单均已替换为占位符。请在本地填入真实值后
再烧录，**不要将真实密钥提交到仓库**；一旦误提交，请到对应平台重置该密钥。

### 8. 参考资料

原项目使用教程：https://mizore.notion.site/air724ug-forwarder-227b5a41fa5f4be1bdd356275a31d277

---

## English Documentation

### 1. Overview

A Lua firmware project for the Air724UG 4G module (LuatOS-Air / RDA8910). The device forwards incoming
SMS and call events to one or more push services, and can be controlled either by whitelisted SMS
commands or by the on-board POWERKEY menu. The repository contains both the application scripts and the
matching base firmware (`core/*.pac`).

### 2. Features

- **SMS forwarding** — every new SMS enters a local queue and is pushed to the enabled channels.
- **Notification channels** — `custom_post`, `telegram`, `pushdeer`, `bark`, `dingtalk`, `feishu`,
  `wecom`, `pushover`, `inotify`, `next-smtp-proxy`, `gotify`, `serverchan`; several can run at once.
- **Call notification and call actions** — ignore / auto answer / hang up / answer then hang up /
  answer after 30 seconds.
- **Whitelist control** — only whitelisted numbers may send commands; SIM slot switching and call
  forwarding status queries are supported.
- **Voice feedback** — TTS menu prompts, ringtone, spoken SMS verification codes.
- **POWERKEY menu** — speaker / call / mic volume, mute all, call back, test notification, RNDIS,
  SMS readout, SMS history, call action, boot notification, traffic / temperature / time / signal /
  memory / voltage queries, status LED, SIM slot switching, reboot and power off.
- **Maintenance** — NTP time sync, periodic temperature and signal polling, SIM hot-plug detection,
  automatic cleanup of a full SMS store.
- **Virtual USB disk** — together with the provided firmware, SMS history can be stored under
  `/usbmsc0` and read from a PC.

### 3. Repository layout

| Path | Content | Description |
|---|---|---|
| `core/` | `LuatOS-Air_V4029_*.pac` | Base firmware; flash it first to enable features such as the virtual USB disk |
| `script/main.lua` | Entry point | Module loading, audio channel, LEDs, SIM hot-plug, boot notification, `sys.run()` |
| `script/config.lua` | User configuration | Channels, whitelist, call action, SMS readout; persisted by `nvm` |
| `script/lib/` | LuatOS drivers | `cc` calls, `sms`, `audio`, `record`, `net`, `ril`, and more |
| `script/utils/` | Helper modules | `util_notify` queue, `util_http` synchronous HTTP, `util_mobile`, `util_audio`, `util_ntp` |
| `script/handler/` | Business logic | `handler_sms`, `handler_call`, `handler_powerkey` |
| `script/audio/` | Audio assets | Ringtone, SMS tone, pickup and hang-up recordings |

### 4. Configuration (`script/config.lua`)

The file is loaded by `nvm.init("config.lua")` and persisted in the module's internal storage; changes
take effect after the scripts are downloaded again.

| Option | Description |
|---|---|
| `NOTIFY_TYPE` | Array of enabled channels; multiple entries are allowed |
| `PUSHDEER_KEY` / `BARK_KEY` / `DINGTALK_WEBHOOK` / `DINGTALK_SECRET` / `FEISHU_WEBHOOK` … | Channel credentials — **all placeholders in this repository, fill in your own** |
| `CUSTOM_POST_URL` / `CUSTOM_POST_BODY_TABLE` | Custom POST; supports form-encoded and JSON bodies, `{msg}` is replaced with the message |
| `SMS_CONTROL_WHITELIST_NUMBERS` | Whitelisted numbers; comment out or leave empty to disable remote control |
| `CALL_IN_ACTION` | `0` do nothing, `1` auto answer, `2` hang up, `3` answer then hang up, `4` answer after 30 s |
| `SMS_TTS` | `0` off, `1` verification codes only, `2` read every SMS |
| `AUDIO_VOLUME` / `CALL_VOLUME` / `MIC_VOLUME` | Volume levels; also adjustable from the key menu |
| `NOTIFY_RETRY_MAX` | Maximum retries per message (default 100, 5 s apart) |
| `LED_ENABLE` / `RNDIS_ENABLE` / `PIN_CODE` | Status LED, RNDIS network interface, SIM PIN |

SMS commands (whitelisted numbers only):

| Command | Effect |
|---|---|
| `SIMSWITCH` | Switch to the other SIM slot and reboot |
| `CCFC,?` | Query all call forwarding status |

### 5. Build and flash

1. Flash `core/LuatOS-Air_V4029_RDA8910_RFTIPMSTSVT_0x70000.pac` with Luatools or an equivalent tool.
2. Open `script/` in LuatIDE and download the scripts to `/lua` on the module.
3. Insert the SIM card and antenna; the boot notification is sent about one minute after power-on.
4. A speaker and microphone are recommended for calls and voice prompts.

### 6. Current status and known issues

Verified against the source code; useful before extending the project:

- **Voicemail is not wired up** — there is no `record.start` call anywhere, and `UPLOAD_URL` /
  `TTS_TEXT` are commented out, so recording and uploading messages are not implemented.
- **Call action 3 is not implemented** — `3` follows the same path as `1`; after the call is answered it
  is hung up only after `call_max_time` (300 s).
- **Ringtone is suppressed** — `CALL_IN` is set before the RING URC arrives, so the ringtone branch
  never runs.
- **SMS readout ignores configuration** — SMS containing a verification code is always spoken,
  regardless of `SMS_TTS`.
- **SMS history menu is empty** — `LATEST_SMS` is never assigned and `usbmsc.write` is never called.
- **Incomplete SMS commands** — only `SIMSWITCH` and `CCFC,?` exist; the documented `CALL`, `SMS`
  and `CCFC` set/disable commands are missing.
- **Lenient success detection** — HTTP 200–499 is treated as success, so a wrong URL is never retried.

### 7. Security notes

All credentials (PushDeer, DingTalk, Feishu, …) and phone numbers in this repository have been replaced
with placeholders. Fill in your own values locally before flashing and **never commit real secrets**;
if a key has been committed by mistake, rotate it on the provider's console.

### 8. Reference

Original tutorial: https://mizore.notion.site/air724ug-forwarder-227b5a41fa5f4be1bdd356275a31d277