# V202 火焰豌豆射手 · 蓄力、三折弹射与火焰吞没

[游玩版](PlantDuel-V202-Practice.rbxlx) · [展示版](PlantDuel-V202-Showcase.rbxlx) · [主场](PlantDuel-Highlands-V202.rbxlx) · [背包](PlantDuel-V202-Backpack.rbxlx) · [上一版](V201-firepea.md)

[完整预览](FirePea-Review-V202.mp4) · [原速和三分之一慢放](FirePea-Ricochet-V202.mp4) · [单看终结](FirePea-Finale-V202.mp4) · [V201 与 V202 同帧对照](FirePea-Frames-V202.png)

## 怎么试

在本机 Roblox Studio 打开游玩版，按 **F5**，选火焰豌豆射手。按 **R** 切到半自动，朝侧墙斜向瞄准。左键按到 **0.6 秒**进入二档，**1.2 秒**进入三档。满蓄后再等一会儿，观察脸颊、叶片和头焰，松手看后坐与反弹。带能量豆时，按 **E** 可测试烈阳禁环。展示版可以连续查看蓄力、火圈和击败演出。

![蓄满、发射、离墙到贯穿](FirePea-Combat-V202.png)

## 蓄力和三次反弹

- 吸气时炮口前探。二档短促下压，满蓄后叶片向两侧支撑，焰冠从脸后向上卷。鼓腮和炮口的形变仍受可用脸型保护。松手立即发射，头先向后仰，茎叶和焰尾随后回弹。
- 三档彗星有向前收尖的白热核心、金橙外焰和两股错开游走的流光。飘落的火星沿实际走过的路线取样，每次撞墙都从新方向重新拉开拖尾。
- 三次触墙都有一记短促的撞击，压缩后弹开。正常行程下离墙声分别延迟约 **24、32、39 毫秒**。短段按实际行程缩短，快速命中时取消同一颗彗星未响的弹出声。镜头随墙面法线先震再回推，三次依次增强。关闭震动、减弱动态和旁观限制继续生效。
- 贯穿时从接触点打出白亮的短闪，火焰沿射入方向在目标背面展开。直击和第二段爆燃有单独的音量与震动。战斗的蓄力门槛、物理后坐、弹速、碰撞和伤害沿用 V201。

## 击败后的吞没

![火线引燃、卷起和熄灭](FirePea-Finale-V202.png)

采用参考视频的白热焰心、橙红外焰和贴地火线。满蓄时火焰缩在头部后方。终结命中后，火线沿脚下展开，火舌从四周包住目标。败者只轻微后挫，保持可见约 0.2 秒后逐渐隐入火中。随后火光收缩，留下焦痕和上升的灰烬。贯圈击败还会看到火环内收。

终结继续在第 **1.24 秒**命中，**2.16 秒**结束。火线只参与演出，没有额外伤害或操作。超时和不符合胜负条件的场合不触发。

## 声音与验证

[长按、松手与整套弹射](FirePea-Hold-V202.wav) · [三档直击](FirePea-Direct-V202.wav) · [三次反弹](FirePea-Impact-V202.wav) · [吞没声](Audio-V202/sunPyre.wav) · [V198、V201、V202 依次试听](FirePea-Compare-V202.wav)

用项目已有音效素材和合成声重做 **22 个本地音效**。参考视频用于对照动作与声画节奏。已在本机 Studio 独立目录安装并校验。换电脑或 Studio 更新后如未加载，可解压[音效包](FirePea-Audio-V202.zip)，在解压目录运行 `.\install-studio-audio.ps1 -OnlySolar`。保留游戏原有的缺失资源回退机制。

预览采用本地 Studio 采集的模型姿态、光带和特效位置离线绘制，使用简化场地和独立机位。攻击段按事件记录混音，终结段按演出时刻加入四个声音。长按试听把满蓄延长 1.5 秒，慢放段静音。实际游戏的灯光、光晕和混音会因设备而异。未发布游戏。

[验收与未测范围](openspec/VERIFICATION.md) · [正式规格](openspec/README.md) · [变更说明](openspec/changes/refine-v202-firepea/proposal.md)

## 场景 SHA-256

| 文件 | 摘要 |
| --- | --- |
| [PlantDuel-Highlands-V202.rbxlx](PlantDuel-Highlands-V202.rbxlx) | `E1EFCFB320AE8963DCA313696D16EB603EEDC1A9055C92C37AF44B1023696615` |
| [PlantDuel-V202-Practice.rbxlx](PlantDuel-V202-Practice.rbxlx) | `4303236539029AE1B6833BFF6D15F08BA29EAE40C776AD416FFD516D6D8B1984` |
| [PlantDuel-V202-Showcase.rbxlx](PlantDuel-V202-Showcase.rbxlx) | `EDA0F1B1BBDD40E9E236ACE2698A1A90DDA278380BF9354FC9A412E5DA328A19` |
| [PlantDuel-V202-Backpack.rbxlx](PlantDuel-V202-Backpack.rbxlx) | `6EE4AF5AC26FC29E0B064FFC7D6954635DFFA7D4066B917C058AA9070D98B101` |
