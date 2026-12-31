# 花园高地 V52 · 战斗反馈

2026-12-15 · [本地工程](PlantDuel-Highlands-V52.rbxlx) · [同一时刻对比](Highlands-V52-Compare.html) · [四分之一速慢放](Highlands-V52-Juice.gif) · [音效试听](Highlands-V52-Impacts.wav)

## 体验变化

- [飞溅形态](src/SprayShapes.luau)和[汁滴运动](src/JuiceEffects.luau)让大滴沿运动方向收尖，随后分出小滴。碎叶带弧度，坚果使用棱角碎壳和浅色果仁。落地后不留汁渍，命中时不加白色闪屏或放射线。
- [受击力度](src/ImpactFeedback.luau)按同轮确认命中的次数递增。普通五连击的峰值姿态依次保持 16、19、23、31、49 毫秒，反弹另有加重。只改变显示姿态。伤害、瞄准、弹道和血量更新延续 V51。
- [动作与结算](src/PlantEffects.luau)让头部先受力，叶片随后摆回。最后一击令可见血量归零后，先压缩 150 毫秒，再触发第二波飞溅，败方弹起倒下，胜方连续轻跳两次。超时结束不会触发该飞溅。
- [音效](src/CourtAudio.luau)随连击逐步升调，第四击和第五击加入低音。试听按普通命中、反弹命中、坚果被击败、五连击的顺序播放，时长 4.5 秒。
- 普通与精简模式的飞溅部件上限分别为 96 和 32，给第五击及击败效果保留空间。客户端预建三种形状，精简模式或网格不可用时使用椭球。

## 本地验证

| 检查 | 结果 |
| --- | --- |
| [工程结构](highlands.v52.log) | V51 场景和光照保留。植物模型、显示设置、瞄准、战斗规则与服务器逻辑通过比对。 |
| [战斗](combat.v52.log) · [回放](replay.v52.log) · [场地](courts.v52.log) | 九组固定对局逐行比对 V41 至 V51 的回放记录，结果一致。 |
| [客户端](court-view.v52.log) · [音频](audio.v52.log) | 连击乱序与重复消息、同一帧多次命中、第五击和击败的粒子预留、落地清理、观战和减少闪光设置通过。 |
| [植物](model.v52.log) · [形状](shape.v52.log) · [飞溅网格](spray.v52.log) | 汁滴、卷叶、碎壳均为闭合网格，分别含 216、80、56 个三角面。 |
| Studio [受击采样](studio-surface.v52.log) · [画面](studio-visual.v52.log) | 以第 2、1、4、5、3 发的顺序命中，每次重复发送一次，确认只计五次且末击最强。击败后 140 毫秒尚无第二波，150 毫秒出现。70 个采样时刻共记录 2,970 条可见部件数据，未检出旧汁渍、命中线条或白芯部件。 |
| Studio [坚果](studio-nut.v52.log) · [元素](studio-elements.v52.log) | 防御阶段、格挡与恢复、四组双发共八次命中、减速、解冻、血量显示和粒子清理通过。 |
| Studio [练习对局](studio-match.v52.log) · [音频](studio-audio.v52.log) | 练习、瞄准同步、五连发、飞行、撞墙反弹、双方血量和退出通过。14 项音频、两个席位及命中低音和延后滴声通过。 |

对比图和慢放用 Studio 记录的变换数据与本地模型离线渲染，实际光照和材质以游戏为准。试听按客户端的时间、音量和音高混合本地音频。未测试手机实机帧率，未发布到线上。[原工程](PlantDuel-Highlands-V51-Final.rbxlx)和[源文件备份](Highlands-V51-Sources.zip)已保留。

## 复查命令

在本目录使用 PowerShell 7、本机的 Fengari 和 Roblox Studio。先关闭 V52 的编辑窗口，避免测试与手工编辑争用同一工程。

```powershell
./test-v52.ps1
./test-v52.ps1 -StudioOnly -Studio surface,visual,elements,nut,match,audio
./preview-impact.ps1 -Movie
./preview-impact-audio.ps1
```

