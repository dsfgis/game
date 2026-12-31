# V192 · 火焰豌豆射手

[游玩版](PlantDuel-V192-Practice.rbxlx) · [展示版](PlantDuel-V192-Showcase.rbxlx) · [高地主场](PlantDuel-Highlands-V192.rbxlx) · [背包](PlantDuel-V192-Backpack.rbxlx)

[新旧声画对比](FirePea-Compare-V192.mp4) · [原速预览](FirePea-V192.mp4) · [三分之一速度慢放，无声](FirePea-Slow-V192.mp4) · [三折贯圈试听](FirePea-Impact-V192.wav)

在 Studio 打开游玩版，按 F5，选火焰豌豆射手。R 切换自动和半自动。按住鼠标左键，攻击就绪后蓄力 0.6 秒进入二档，1.2 秒进入三档，松手发射。携带能量豆可按 E 释放烈阳禁环。展示版默认播放完整连招、贯圈和胜利演出。

## 火圈内的快速位移

V191 在坚果翻滚或火焰射手后坐时访问了作用域外的环心，导致该帧特效绘制中断。V192 从当帧绘制函数取得有效环心，在圆环后侧画两道拖痕。缺少目标位置时暂不画拖痕，位移结束后收回。

[修复前的报错](work/FirePea192/before.log) · [逐帧检查](render.v192.log) · [本机 Studio 测试](studio-solar-summary.v192.log)

## 攻击和烈阳禁环

![蓄力、折返与贯圈](FirePea-Combat-V192.png)

- 一档保留短火尾，二档熔核带旋转火纹。三档沿行进方向压缩，焰芯向后拉长，外层火丝逐段脱落。
- 每次折返，弹头在墙边压缩，来路留下灼痕，新方向喷出速度线。焰芯从橙金向白金变化，最亮的阶段留给第三折。
- 圆环仍按半径 14、20、26 判定。弹体触及环边时，两股火流沿圆周分开。贯穿时六道光从焰角对应的圆周位置向敌人汇聚。余焰随目标移动，焰角不计入碰撞。
- 重击先在接触点闪亮，再穿向目标背面。约 62 毫秒后炸开不规则火浪，炭屑、火星和焦痕逐步消退。贯圈击败演出用加速彗星和六个向外破开的焰片收尾。
- [技能规则](openspec/specs/plant-firepea/spec.md) 保留原本蓄力、攻速、能量豆、飞行速度、后坐和伤害。火圈统一在首次命中 5 秒后消失。三折满蓄贯圈仍为 60 点减伤前伤害。

[火圈近景](FirePea-Seal-V192.png) · [三档攻击与模型对照](FirePea-V192.png)

## 模型与声音

![待机、满蓄和后坐](FirePea-Atelier-V192.png)

Blender 六条曲线控制焰冠轮廓，内芯、外焰与脱落的火星使用不同的节奏。双眼和眼睑围绕同一位置变化，炮口、脸颊和叶片随蓄放变形。双眼姿态、叶尖卷曲、果皮斑点和炮口内侧反光可在[同角度对比](FirePea-Model-V192.png)中查看。

[焰冠曲线](FirePea-Crown-V192.blend) · [三组静态模型](FirePea-Model-V192.blend) · [网格检查](model.v192.log)

音效沿用项目已有的爆燃、破裂、喷气和碰撞素材，重剪并叠加短促压力声。三次反弹的长度依次为 194、170、137 毫秒。按 10 毫秒窗口测量，满蓄直击最强窗口始于 10 毫秒。附加爆燃由 V191 的 250 毫秒提前至 70 毫秒。此值描述原速音源，设备输出延迟另计。

[WAV 试听](FirePea-Impact-V192.wav) · [MP3 试听](FirePea-Impact-V192.mp3) · [15 个短音与安装脚本](FirePea-Audio-V192.zip) · [时长与峰值](audio.v192.log)

本机 Studio 的独立目录 PlantDuelV192 已安装并验证 15 份文件。更新 Studio 后若安装目录变动，可在解压目录运行 `.\install-studio-audio.ps1 -OnlySolar`。该参数只补充本版火焰短音，遇到同名不同内容会停止。没有上传至 Roblox，缺少音源时沿用兼容声音。

## 验证

[验证对照与脚本](openspec/VERIFICATION.md) · [场景及逻辑回归](release.v192.log) · [Studio 记录](studio-solar-summary.v192.log) · [回放核对](sync.v192.log)

原速视频按本机 Studio 记录离线渲染，采用简化场地、灯光和声音混合。视频靶子从 840 点降至 664.8 点，展示版另设生命以触发击败。Blender 静态预览使用摄影灯。手机真机和公网多人尚未验证。

## 场景 SHA-256

| 文件 | SHA-256 |
| --- | --- |
| [PlantDuel-Highlands-V192.rbxlx](PlantDuel-Highlands-V192.rbxlx) | `3E3D9E6BDFDA81FC7362605DF7AF66C4206B48212726A3271BE0D002F74457E5` |
| [PlantDuel-V192-Practice.rbxlx](PlantDuel-V192-Practice.rbxlx) | `FD17C869D12A006C0571A239D9689BBD986A1CE785FBE532CF7CFE112F7BB331` |
| [PlantDuel-V192-Backpack.rbxlx](PlantDuel-V192-Backpack.rbxlx) | `F7A7A1462C90D5E48B3D79C6B044EA6E00465E3B56C1C2C9C12C4EA26D138DAE` |
| [PlantDuel-V192-Showcase.rbxlx](PlantDuel-V192-Showcase.rbxlx) | `78FF8CA9F654CDABF11E47CAC28D7F4E192D6D5F06F2110ACB5A911B61942D21` |
