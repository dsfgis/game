# V206 火焰豌豆射手 · 普通形态重制

[游玩版](PlantDuel-V206-Practice.rbxlx) · [展示版](PlantDuel-V206-Showcase.rbxlx) · [背包](PlantDuel-V206-Backpack.rbxlx) · [主场](PlantDuel-Highlands-V206.rbxlx) · [上一版](V205-firepea.md)

## 观看和试射

[攻击与终结短片](FirePea-Showcase-V206.mp4) · [只看终结](FirePea-Finale-V206.mp4) · [模型与蓄力](FirePea-V206.png) · [三档和反弹分镜](FirePea-Combat-V206.png) · [三圈近景](FirePea-Seal-V206.png)

短片使用本地 Studio 演示路线记录的角色姿态、镜头冲击、特效和声音事件离线渲染，采用复核镜头、简化场地和本地混音。游戏内的照明、透光、混响及机位以游玩版为准。短片后半段可观察三次借墙后的贯穿与吞没，最后的击败演出单独回放。

在 Roblox Studio 中打开游玩版并按 **F5**。选火焰豌豆射手，切到半自动后按住左键，松开可发射。触屏沿用按住拖动瞄准。就绪后蓄力到 1 秒进入二档，到 2 秒进入三档。携带能量豆时可按 **E** 发射三颗禁环弹。展示版会自动演示从点射到三折贯圈和终结的完整过程。

## 改动

- 普通形态使用渐变果皮、深色下颚、暖色瞳孔、反光火纹和带焦边的叶脉。焰冠向后和两侧展开，主舌和侧焰的颜色、透明度及摆动节奏不同。满蓄时露出面部，后坐动作由前探、回甩、叶片回弹组成。
- 一档为短尾火种，二档的旋转熔核带双股卷焰，三档逐次收紧、弹开并留下一段冷却的余焰。靠近墙面时提早显示部分压缩，冲刺和反射仍以实际接触时刻为准。
- 烈阳禁环由橙红逐层转金，二层起带逆向流光。穿圈时火焰向接触点聚拢，子弹带上白金侧焰。真身亮纹仍只对施法者显示。
- 未受阻直击时，目标沿子弹方向短暂倾斜。命中前沿、贯穿后焰与低频爆燃错开。击败时三股火焰缠绕，收成亮芯后爆开，留下六向焦痕和余火。
- 两秒吸气以原速播放，换档时保留短暂空隙。近墙发射声提前收尾。三次触墙和离墙独立调音，最终命中保留独立低频重音。战斗计时、移动、判定和伤害均沿用 V205，未加入五阶特效。

| 档位 | 就绪后蓄力 | 基础直击 | 仅擦圈 | 最大反弹次数 | 无阻挡后坐 |
| --- | --- | --- | --- | --- | --- |
| 一档 | 不足 1 秒 | 20 | 6 | 1 | 7 |
| 二档 | 1 至不足 2 秒 | 63 | 18.9 | 2 | 14 |
| 三档 | 至少 2 秒 | 90 | 27 | 3 | 26 |

烈阳禁环整局存在，半径为 14、20、26。未命中本体的擦圈弹仅结算一次，穿圈后直击只按命中段的 125% 计算。三折贯圈为 180 点减伤前伤害。详见[正式规格](openspec/specs/plant-firepea/spec.md)。

## 声音

[完整战斗试听](FirePea-Charge-V206.wav) · [三折贯穿试听](FirePea-Impact-V206.wav) · [独立音效包](FirePea-Audio-V206.zip)

当前电脑的 Studio 已安装这 24 个本地声音。更换 Studio 版本后若声音缺失，可解压声音包，按包内说明只安装本版声音。版本使用独立目录，保留 V204 音源。公开发布需要另行配置有权限的音频资产。

## 核对

[正式规格索引](openspec/README.md) · [验证记录](openspec/VERIFICATION.md) · [脚本回归](release.v206.log) · [Studio 记录](studio-solar-summary.v206.log)

| 场景 | SHA-256 |
| --- | --- |
| [PlantDuel-Highlands-V206.rbxlx](PlantDuel-Highlands-V206.rbxlx) | D30FD093F230B095CEF786D124B40E55E5E3C2A6D6870C8C06F7CA1E23403B39 |
| [PlantDuel-V206-Practice.rbxlx](PlantDuel-V206-Practice.rbxlx) | AD0AEE125A221A84F449F744EAFA3517D2A3B537E07619C264CB777713BFB8F4 |
| [PlantDuel-V206-Showcase.rbxlx](PlantDuel-V206-Showcase.rbxlx) | 538C219F5965A69DA7068E8ECC1ED557BD102907C133F67DEC2F68D921521B04 |
| [PlantDuel-V206-Backpack.rbxlx](PlantDuel-V206-Backpack.rbxlx) | 0874D1BE97364BB0292F0A64D562D0F382FB995C1ED5475ED39BD16685E69229 |
