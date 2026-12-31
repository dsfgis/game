# V203 火焰豌豆射手 · 聚火、折返与焚尽

[游玩版](PlantDuel-V203-Practice.rbxlx) · [展示版](PlantDuel-V203-Showcase.rbxlx) · [主场](PlantDuel-Highlands-V203.rbxlx) · [背包](PlantDuel-V203-Backpack.rbxlx) · [上一版](V202-firepea.md)

[完整预览](FirePea-Review-V203.mp4) · [原速和三分之一慢放](FirePea-Ricochet-V203.mp4) · [单看终结](FirePea-Finale-V203.mp4) · [V202 与 V203 同帧对照](FirePea-Frames-V203.png)

## 怎么试

在本机 Roblox Studio 打开游玩版，按 **F5**，选火焰豌豆射手。按 **R** 切到半自动，朝侧墙斜向瞄准。左键按到 **0.6 秒**进入二档，**1.2 秒**进入三档。满蓄后再等一会儿，观察脸颊、叶片和头焰，松手看后坐与反弹。带能量豆时，按 **E** 可测试烈阳禁环。展示版可以连续查看蓄力、火圈和击败演出。

![蓄满、发射、离墙到贯穿](FirePea-Combat-V203.png)

## 聚火与折返

- 按住时脸颊鼓起，炮口前探。二档轻压，临近满蓄时头焰先收紧再向上展开。按住不放时焰梢分叉、错开摆动，脸和炮口始终保持可见。松手时头部先后仰，叶片、茎和火焰依次回弹。
- 一档短促，二档拉出短焰，三档形成带有白热焰心的长彗星。金色流光绕着焰心前进。靠近墙面时火头压扁，离墙后重新拉长。余光和火星沿上一段轨迹逐渐熄灭。
- 触墙时先听到低沉的撞击，短暂收声后再弹出。正常行程下三次弹出声分别滞后约 **24、32、39 毫秒**。贴墙和短行程会缩短间隔，过早命中时取消尚未播放的弹出声。两次震动方向相反，保留关闭震动、减弱动态和旁观设置。
- 贯穿先在目标迎弹面短闪，再向目标身后喷出火花。直击和第二段爆燃各有重音。保留 V202 的按键、蓄力门槛、实际后坐位移、弹速、碰撞与伤害。

## 击败后的吞没

![地火引燃、包覆、收紧、爆燃和余烬](FirePea-Finale-V203.png)

火线贴地铺开，目标迎火的一面变亮，卷焰沿两侧升起。完整画质会复用焰冠已有的六簇立体火焰，轻量模式、减弱动态和缺少模型资源时保留曲线火焰。目标先保持可见约 0.2 秒，再隐入火中。主焰短暂收紧后爆开，留下亮裂痕、焦斑与灰烬。贯圈击败还会出现内收的火环。

演出第 **1.24 秒**命中，约 **1.63 秒**爆燃，**2.16 秒**结束。沿用胜负判定，演出全程不追加伤害。

## 声音与验证

[长按、松手与整套弹射](FirePea-Hold-V203.wav) · [三档直击](FirePea-Direct-V203.wav) · [三次反弹](FirePea-Impact-V203.wav) · [吞没声](Audio-V203/sunPyre.wav) · [V198、V202、V203 依次试听](FirePea-Compare-V203.wav)

用项目已有的音效和新合成的风声、燃烧声重制 **22 个本地音效**。参考视频用于对照动作与声画节奏。已在本机 Studio 独立目录安装并校验。换电脑或 Studio 更新后如未加载，可解压[音效包](FirePea-Audio-V203.zip)，在解压目录运行 `.\install-studio-audio.ps1 -OnlySolar`。保留游戏原有的缺失资源回退机制。

预览采用本地 Studio 采集的模型姿态、光带和特效位置离线绘制，使用简化场地和独立机位。攻击段按事件记录混音，终结段按演出时刻混入聚火、发射、命中、吞没和贯穿五个声音。长按试听把满蓄延长 1.5 秒，慢放段静音。实际游戏的灯光、光晕和混音会因设备而异。未发布游戏。

[验收与未测范围](openspec/VERIFICATION.md) · [正式规格](openspec/README.md) · [变更说明](openspec/changes/refine-v203-firepea/proposal.md)

## 场景 SHA-256

| 文件 | 摘要 |
| --- | --- |
| [PlantDuel-Highlands-V203.rbxlx](PlantDuel-Highlands-V203.rbxlx) | `FCFBC4B305A3CD7BC6DA78457F3055FE35B329FEA8EDCA6CE26A5A776C6F35BF` |
| [PlantDuel-V203-Practice.rbxlx](PlantDuel-V203-Practice.rbxlx) | `58AA462FBF2181660FC3A5C8173B4DA4D9AB05EDE480B9A0A9497B4FDCE8D833` |
| [PlantDuel-V203-Showcase.rbxlx](PlantDuel-V203-Showcase.rbxlx) | `2A3DB288A48458ED832FE30F7F2A211EEEA63F200E0367A64986A8D761C1B1C4` |
| [PlantDuel-V203-Backpack.rbxlx](PlantDuel-V203-Backpack.rbxlx) | `EDCCFB2C1726657EDF7218506702686D7253ABD429E639502FE0AC713E79AEB6` |
