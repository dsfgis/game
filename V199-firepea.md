# V199 · 火焰射手的炮响与重击

[游玩版](PlantDuel-V199-Practice.rbxlx) · [技能展示](PlantDuel-V199-Showcase.rbxlx) · [高地主场](PlantDuel-Highlands-V199.rbxlx) · [植物背包](PlantDuel-V199-Backpack.rbxlx) · [上一版](V198-firepea.md)

## 先听直射，再听反弹

| 试听 | 听什么 |
| --- | --- |
| [三档直射，2.90 秒](FirePea-Direct-V199.wav) | 按一、二、三档依次试听出膛和命中。用实测音量与音调剪辑，统一在 340 毫秒后命中，去掉飞行、弹墙和附加爆燃 |
| [三折贯圈，2.90 秒](FirePea-Impact-V199.wav) · [MP3](FirePea-Impact-V199.mp3) | 三档出膛、三次撞墙和加速、直击、后续爆燃 |
| [同路线前后对比，6.15 秒](FirePea-Compare-V199.wav) | 先听 V198，间隔 350 毫秒后，从 3.25 秒开始听 V199 |
| [配合动作回看](FirePea-V199.mp4) | 原速看直射、反弹、大招和最后的三折贯圈 |

**试玩**　在本机 Studio 打开 V199 游玩版，按 F5 选择火焰豌豆射手，按 R 切到半自动。面向对手点射，按住 0.6 秒或 1.2 秒再松开可听二、三档。想听三折贯圈可直接打开技能展示版。

## 变化

- **发射**　叠入炮口短击、下沉的气压声和火焰喷流。收窄吸气和持续破风的高频，为炮声腾出空间。
- **撞墙**　每次接触先有实撞，再短暂收声，最后带着碎裂声和升调气流射出。三档常规离墙点仍在接触后的 24、32、39 毫秒。
- **命中**　直接打中就有独立的重击。满足原有爆燃条件时，第一下收住后再滚出低频余响。大招连发和落印也增加了短击。
- **兼容**　保留原来 16 个声音事件对应的音源名称与时长，预先混合各层。专属音源缺失时，12 个攻击提示分别使用不同速度、音量和时长的内置落地声。完整音色需要本地新音源或已配置的资源。

## 声音复核

| 检查 | V199 相对 V198 的变化 |
| --- | --- |
| 前 130 毫秒的 45 至 180 Hz 均方根 | 一、二、三档出膛分别增加 5.26、6.10、7.64 dB，直击分别增加 12.52、7.56、3.97 dB |
| 触墙后头 18 毫秒的 180 至 600 Hz 均方根 | 从触墙时刻起算，三次分别增加 9.12、11.20、11.21 dB |
| 三折贯圈混音 | V199 直击最强的 10 毫秒均方根比紧随的爆燃窗口高 3.97 dB。整发样本峰值为 −1.38 dBFS，无数字削波 |

前两行比较未混合的单个原始 WAV，使用相同的二阶高通和低通滤波。第三行按实测的触发、音量与音高离线混合，直击取 10.43 至 10.50 秒，后续爆燃取 10.50 至 10.65 秒。频段能量变化不能直接换算为听感响度。

## 本地资源和验证

本机已安装 [V199 的 16 个 WAV](Audio-V199)。移机或 Studio 更换安装目录后，可解压[本地音效包](FirePea-Audio-V199.zip)，在解压目录运行 `.\install-studio-audio.ps1 -OnlySolar`，再重新进入 Play。脚本只添加和核对本版本目录，不覆盖旧文件。发布前仍需配置有权限的音频资产。

[声音合成](solar-sfx-v199.cjs) · [试听生成](review-audio-v199.cjs) · [声音测量](work/FirePea199/flight-check.log) · [四份文件对照](work/FirePea199/build-check.log) · [回归](release.v199.log) · [Studio](studio-solar-summary.v199.log) · [规格及验收](openspec/VERIFICATION.md)

四份场景中仅 CourtAudio 模块有变化。固定主场路线的 328 帧目标状态、328 帧震动、36 次短音和 117 条飞行声记录与 V198 相同。视频沿用 V198 的离线无声画面并按 V199 的实际事件重新配音。试听和重放均为离线混音。未在手机真机、线上多人环境或不同设备扬声器上试听，未上传或发布。

## 场景 SHA-256

| 文件 | 摘要 |
| --- | --- |
| [PlantDuel-Highlands-V199.rbxlx](PlantDuel-Highlands-V199.rbxlx) | `CC8680201D1EFFB0B599789232A90769514263477D7D41726F4782D0CBFC5A3E` |
| [PlantDuel-V199-Practice.rbxlx](PlantDuel-V199-Practice.rbxlx) | `B4565D04B4745D50C5C11735C36BEF4494F8E8DEB9A3603CA9B66763182AF4C1` |
| [PlantDuel-V199-Showcase.rbxlx](PlantDuel-V199-Showcase.rbxlx) | `2BDACB6370C41AFAEF6006450EF7ED3E251070E89D40B4DACD83251E30049B76` |
| [PlantDuel-V199-Backpack.rbxlx](PlantDuel-V199-Backpack.rbxlx) | `74E658E8CEB1BA03D41C476385934CDD82D762F4E59D02BF9D1F9E9AFBBC25C5` |
