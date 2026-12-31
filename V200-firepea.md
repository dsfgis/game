# V200 · 火焰射手的三次弹射和贯穿

[游玩版](PlantDuel-V200-Practice.rbxlx) · [技能展示](PlantDuel-V200-Showcase.rbxlx) · [高地主场](PlantDuel-Highlands-V200.rbxlx) · [植物背包](PlantDuel-V200-Backpack.rbxlx) · [上一版](V199-firepea.md)

**试玩**　在本机 Roblox Studio 打开游玩版，按 F5 选择火焰豌豆射手，按 R 切换半自动。按住左键约 1.2 秒再松开，朝斜侧墙发射，观察每次折返。带能量豆时用 E 开启烈阳禁环。技能展示版有固定的三折贯圈路线。

[原速和三分之一慢放](FirePea-Ricochet-V200.mp4) · [攻击演示](FirePea-V200.mp4) · [逐帧对照](FirePea-Frames-V200.png)

![出膛、后坐、反弹、流光以及贯穿](FirePea-Combat-V200.png)

## 听一次碰墙如何转成推进

- [三版同路线对比](FirePea-Compare-V200.wav)依次播放 V198、V199 和 V200，起点分别是 0、3.25、6.50 秒。每版 2.9 秒，间隔 0.35 秒。
- [V200 三折贯圈](FirePea-Impact-V200.wav) · [MP3](FirePea-Impact-V200.mp3)包含炮口、气流、触墙、弹射和爆燃。
- [三档直射](FirePea-Direct-V200.wav)依次播放一、二、三档。按实测音量和音调剪辑，每档出膛后固定间隔 340 毫秒播放命中，省略飞行、碰墙和附加爆燃。

| 三档折返 | 常规压缩 | 镜头两段的总时长 | V198 冲刺相对撞墙 | V199 | V200 |
| --- | --- | --- | --- | --- | --- |
| 第一次 | 24 ms | 97 ms | +4.50 dB | −4.31 dB | +0.48 dB |
| 第二次 | 32 ms | 112 ms | +6.86 dB | −6.54 dB | +1.41 dB |
| 第三次 | 39 ms | 126 ms | +10.91 dB | −1.64 dB | +3.04 dB |

数字比较固定路线离线整发试听中触墙后前 18 毫秒与变速窗口 40% 至 65% 的均方根电平。V200 三次触墙时的 45 至 180 Hz 电平均高于 V198。三次弹出相对触墙的 1.1 至 4.9 kHz 电平分别增加 3.63、6.31、11.04 dB。第三次破风声播放速率升至约 1.80 倍，随后回落到约 1.24 倍。整发峰值 −1.81 dBFS，直击最强的 10 毫秒比后续爆燃高 3.97 dB。各项均为数字音轨测量，实际听感受扬声器和播放设备影响。

## 操作和战斗表现

**发射与后坐**　炮口先前探，头部在约 60 至 78 毫秒达到后仰峰段。焰冠先收短再扬起，茎和叶片延后回弹。实际后坐距离仍为 5、10、19，原有减半条件不变。

**触墙与离墙**　每次碰墙有独立的实体短击和弹出声。镜头先沿法线偏移，再反向回弹。压扁的白金火核先射出，橙红外焰留在折点后被拉开，上一段暗焰与新亮边形成折角。普通与精简画质的火焰光带上限仍为 46 和 16 条，压力较大时优先保留弹头、主光带、折点和爆燃。

**近墙**　用下一段真实行程裁短压缩。起播前跳过多余静音，不加速整段音效。若留给离墙声的时间不超过 4 毫秒，只播碰墙声。新一次触墙、提前命中或终止只收住同一颗弹的前一段离墙声。短段容不下两段震动时优先保留触墙。没有等待特效的额外停顿。

**命中**　未被格挡或护盾拦下的三档或贯圈普通弹直接命中时，目标沿入射方向先下压再后仰。接触后约 24 毫秒贯穿亮线展开，约 60 毫秒喷出背面火焰，约 78 毫秒后扩散冲击和灼痕。穿出光不产生新子弹、额外伤害或碰撞。震动关闭、减弱动态和旁观仍按原设置执行。

## 本地资源和复核

本机已经独立安装 19 个声音。保留旧版工程及安装目录。更换机器或 Studio 安装版本时，可解压[音效包](FirePea-Audio-V200.zip)，在解压目录执行 `.\install-studio-audio.ps1 -OnlySolar` 后重新进入 Play。缺少专属音源时保留原来的兼容声音，额外的弹出声可以略过。线上使用需要配置有权限的声音资源。

[场景回归](release.v200.log) · [Studio](studio-solar-summary.v200.log) · [同步对照](sync.v200.log) · [单段音源](audio.v200.log) · [整发测量](work/FirePea200/flight-check.log) · [验收记录](openspec/VERIFICATION.md)

[发射动作](src/FlameCrown.luau) · [轨迹和事件](src/FirePea.luau) · [彗星与爆燃](src/FirePeaFX.luau) · [受击](src/ImpactFeedback.luau) · [声音播放](src/CourtAudio.luau) · [音源制作](solar-sfx-v200.cjs)

本机四个 Studio 场景及 48 项离线回归通过。V199 和 V200 固定路线中 328 帧目标位置、生命及原有 36 条短音的时点和类型一致。额外记录 6 次离墙起音。视频取用本次 Studio 记录进行离线渲染和混音，省略操作界面，慢放部分静音。未测手机真机扬声器、不同驱动的音频延迟、线上多人延迟和线上资产权限。未上传或发布游戏。

## 场景 SHA-256

| 文件 | 摘要 |
| --- | --- |
| [PlantDuel-Highlands-V200.rbxlx](PlantDuel-Highlands-V200.rbxlx) | `2CFA5DD7EBF26A94DF62858B0832744829316BCEC7E9F65DD612E438D771E245` |
| [PlantDuel-V200-Practice.rbxlx](PlantDuel-V200-Practice.rbxlx) | `37AEEFD8DFEDE38ECB9D5B1E1C979C4876C6576FD100B2ABC42945B93D05E10A` |
| [PlantDuel-V200-Showcase.rbxlx](PlantDuel-V200-Showcase.rbxlx) | `EEABEEB9CBF2C087418C153FD84B0290662AD90B7B0A44D360C889E02D341AA7` |
| [PlantDuel-V200-Backpack.rbxlx](PlantDuel-V200-Backpack.rbxlx) | `7979ED4AB5F4B1EE96BAD99CE594EB61D90694FEA7EAE3528799E2A50598B26F` |
