# V105 双发射手 · 空袭音效与独立冷却

[练习场](PlantDuel-V105-Practice.rbxlx)　[正式工程](PlantDuel-Highlands-V105.rbxlx)　[带声音的演示](V105-Drones.mp4)　[8 秒新旧音效对比](V105-Impacts.wav)　[项目说明](Highlands.md)

## 怎么打出冰火连击

用 Roblox Studio 打开 V105 练习场，按 **F5**，点「切换单局」，选择双发射手。开球后按 **E** 展开三座浮游炮。先按 **X**，看到冰晶越过弧顶开始俯冲时按 **C**。冰冻和高爆单独计时，冰弹冷却时仍然能发射高爆弹。触屏可以直接点对应按钮。

| 按键 | 使用效果 | 从本次使用到下次可用 |
| --- | --- | --- |
| Z 飞行 | 立即加速 35%，减伤 25%，持续 3 秒 | 6 秒，效果结束后再等 3 秒 |
| X 冰冻 | 引导弹命中后空袭，大冰弹直击触发 1 秒不可解除的冰封 | 4 秒 |
| C 高爆 | 蓝火弹命中后引导重炮斜砸，冰面上会扬起蒸汽和碎冰 | 5 秒 |

每场只能展开一次，每种弹药两发。服务器接受发射时开始冷却，落空也会消耗一发。冷却中重复操作不会扣弹，也不会重置计时。圆环逐格填满，剩余时间显示到 0.1 秒。弹药耗尽后不会自动补充。普通双发、反弹五连发、冰封时间、地面痕迹和技能伤害沿用 V104。

![三个按钮分别显示效果剩余时间和独立冷却](V105-Cooldown.png)

## 命中声音

录音来自提供的 2.76 秒视频。剪去开头约 0.265 秒静音，把爆响对齐炮弹落地的那一帧。两份新声音均为 44.1 kHz、16 位、单声道 WAV。

- [冰弹落地](Audio-V105/droneIce.wav)长 1.03 秒。炮响略微升调，低沉的冲击先收住，冰裂和细碎的冰晶声接着散开。
- [高爆落地](Audio-V105/droneBlast.wav)长 1.74 秒。保留原录音的爆响和碎屑尾音，叠加一层稍晚到达的低频回声。
- 两种引导弹命中时也加强了短促的敲击声。普通攻击使用原音量。空袭直击最响，溅射约为直击音量系数的 61%，落空约为 22%。观战保持静音。

[对比试听](V105-Impacts.wav)每两秒切换一次，依次是旧冰弹、新冰弹、旧高爆、新高爆。在同一增益下单独混合各自的落地声和回响，新版前 300 毫秒的均方根电平分别提高约 **13.9 dB** 和 **9.6 dB**。两者混合后的独立峰值均低于 −3 dBFS。数据来自[本地混音测量](impact-volume.v105.log)，设备音量和同时播放的其他攻击声会影响实际听感。

## 在 Studio 中使用

两份音效已安装到本机当前 Roblox Studio 的 `content/sounds/PlantDuelV105`。更换电脑或更新 Studio 后，如果音效目录发生变化，可在项目目录用 PowerShell 7 运行 `./install-studio-audio.ps1` 安装全部音效。仅补这两份时使用 `./install-studio-audio.ps1 -OnlyDrones`，随后重新开始 Play。

工程沿用 [CourtAudio](src/CourtAudio.luau) 的本地音库机制。需要在已发布的体验中播放同样的声音时，需为两个 WAV 配置可用的 Roblox 音频资产，并在 ReplicatedStorage 的 CourtAudio 模块中设置字符串属性 `droneIce` 和 `droneBlast`，值为相应的 `rbxassetid://` 地址。本次未向 Roblox 上传或发布音频，未配置资产时线上版本会使用兼容音效。

## 验证

- [离线检查](test.v105.log)共 42 项通过，含 16 组历史对战回放比对。[战斗测试](drones.v105.log)验证双席位、冷却结束前一帧、结束当帧、落空和耗尽后的行为。[声音与镜头测试](court-view.v105.log)验证同一命中只播放一次、直击和溅射的音量差、观战静音和镜头限幅。
- [Studio 实战](studio-airstrike.v105.log)验证 E、Z、X、C、重复输入、1 秒冰封及恢复、三种冷却和两份新音效。两段声音都从 V105 的本地目录加载，播放位置发生变化，播放响度大于零。
- [Studio 画面测试](studio-drones.v105.log)覆盖键盘与触屏按钮状态、标准视角、观战、关闭震动和减少闪烁。两轮全部直击仍合计 156 点基础伤害。触屏按钮使用模拟输入，未做手机真机测试。
- 演示使用预设走位和 Studio 采集的姿态、特效、按钮、浮字及镜头位移，在本地重新渲染并按触发时刻混音。慢动作回放保持音效原来的音高。场外环境与部分界面已简化。

在项目目录运行以下命令可复现测试、对比试听及视频。Studio 测试需要登录，运行前应关闭 V105 练习场。对比试听还使用保留的 V104 演示记录。

```powershell
./test-v105.ps1
./test-v105.ps1 -StudioOnly -Studio airstrike,drones
node capture-squad-v101.cjs --drones105
node compare-drone-audio-v105.cjs
node review-v85.cjs --drones105 --studio
```

音效制作脚本为 [create-drone-audio-v105.cjs](create-drone-audio-v105.cjs)，首个参数传入原录屏 MP4 路径。

## 文件 SHA-256

| 文件 | SHA-256 |
| --- | --- |
| PlantDuel-Highlands-V105.rbxlx | D1D4EE4158E34CCA08960EA8FE3505944CD7B8CF81A5473CF889811C69D2FF34 |
| PlantDuel-V105-Practice.rbxlx | 905CCCAC9CFE8B3FF5E0918EAF31B3F814053A8D77642D7915BCA34F399AE3C3 |
| PlantDuel-V105-Showcase.rbxlx | FEA63A3B535DC3F203678E71142FEC385E922B4F4339ED2D95109EE7DBE8E230 |
| droneIce.wav | A6A1B5658F69DE9291F2CB46AC7D8E2DEEC33A7EDF1489224FA974EE50BB6B40 |
| droneBlast.wav | E21E74B58C0E9E218C127D5AD80BC4FF3EED35359C3E1661AE2709D7BF0F1C20 |
