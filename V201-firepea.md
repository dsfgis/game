# V201 · 火焰豌豆射手满蓄修复

[游玩版](PlantDuel-V201-Practice.rbxlx) · [技能演示](PlantDuel-V201-Showcase.rbxlx) · [主场](PlantDuel-Highlands-V201.rbxlx) · [背包](PlantDuel-V201-Backpack.rbxlx) · [上一版](V200-firepea.md)

在本机 Roblox Studio 打开游玩版，按 **F5** 选择火焰豌豆射手，按 **R** 切换到半自动。对准斜侧墙，按住左键至少 **1.2 秒**，继续按住两秒再松开。满蓄期间脸颊应始终可见，炮口有一明一暗的金色火核。带能量豆时还可以按 **E** 检查烈阳禁环连发。

![同一时刻的满蓄头部](FirePea-Head-V201.png)

## 头部为什么会消失

满蓄鼓腮的形变强度可达到 1.138。原逻辑把它直接换算为第 8 个脸型，模型只有 7 个，所有脸型就会同时隐藏。现在脸型和嘴型只在各自有效范围内选取，鼓腮力度、炮口前探和后仰回弹仍随动作变化。精简模型会再映射到已加载的部件，基础模型一直保留可见头部。

同一路线 328 帧的头部缺失数从 **23 降至 0**。对照图两侧都取触发满蓄的第 248 个模拟时刻，约 4.13 秒。图和视频用本地 Studio 的动作和特效记录离线绘制，背景使用简化场地。

## 动作与音效

[近景回放](FirePea-V201.mp4) · [三折原速与三分之一慢放](FirePea-Ricochet-V201.mp4) · [与 V200 逐帧对照](FirePea-Frames-V201.png) · [造型预览](FirePea-V201.png)

![从蓄力、后坐到贯穿爆燃](FirePea-Combat-V201.png)

- [长按试听](FirePea-Hold-V201.wav)把固定路线最后一发的满蓄时间额外延长 1.5 秒，便于听清持续燃烧与松手收声。[原时序试听](FirePea-Charge-V201.wav)保留原有出膛时间。
- [三折贯穿](FirePea-Impact-V201.wav) · [MP3](FirePea-Impact-V201.mp3) · [三档直接命中](FirePea-Direct-V201.wav)。直接命中示例每次在出膛后 340 毫秒播放对应命中声，省略折返和飞行。
- [三版对比](FirePea-Compare-V201.wav)从第 0、3.25、6.50 秒起依次播放 V198、V200 和 V201。
- 短按不足 46 毫秒会跳过吸气。持续蓄力只播放一次吸入声，二档和三档各确认一次。满蓄低声渐入，按 0.48 秒的节奏随炮口起伏。松手、控制打断和视角切换会收声。
- 头焰的高亮根部和透明焰尖错开摆动。撞墙时火核压扁，离墙时拉开金线和分叉的橙红尾焰。镜头先顺着墙面法线偏移，再反向回弹。直接命中先压缩受击者，随后出现背面爆燃，格挡和护盾不会误播穿出效果。

| 三档反弹 | 常规压缩时间 | 两段震动总时长 | 弹出相对触墙的电平增量 |
| --- | --- | --- | --- |
| 第一次 | 24 毫秒 | 97 毫秒 | +1.87 dB |
| 第二次 | 32 毫秒 | 112 毫秒 | +3.32 dB |
| 第三次 | 39 毫秒 | 126 毫秒 | +4.51 dB |

电平来自固定路线的离线混音，比较触墙前段与冲刺段的均方根电平。贴墙时按实际剩余行程缩短音效。弹速、伤害、蓄力阈值和三档实际后坐距离 5、10、19 均沿用 V200。

## 本机使用与验证范围

本机 Studio 已核对 21 个音效文件。更换 Studio 版本后可解压[本机音效包](FirePea-Audio-V201.zip)，在解压目录运行 `.\install-studio-audio.ps1 -OnlySolar`。脚本只安装本地音效，遇到同名不同内容的文件会中止。线上素材和手机端仍需单独验证。

修复头部和声音后，四份本地场景均完成 Studio 测试。之后单独调整了光带满额时的两道碎光分配，普通画质让出头焰次要亮边，精简画质维持原优先级。该调整已通过离线压力测试。Studio 登录连接超时，最后这一步未在 Studio 内重测。视频取自调整碎光分配前的修复版，配音按记录混合，慢放段静音。未发布游戏。

[详细验收与限制](openspec/VERIFICATION.md) · [正式规格](openspec/README.md) · [开发变更](openspec/changes/refine-v201-firepea/proposal.md)

## 场景 SHA-256

| 文件 | 摘要 |
| --- | --- |
| [PlantDuel-Highlands-V201.rbxlx](PlantDuel-Highlands-V201.rbxlx) | `F37806E38B908E74F0D647260210B8525C4654324AFD827CD0920FF23DAC367A` |
| [PlantDuel-V201-Practice.rbxlx](PlantDuel-V201-Practice.rbxlx) | `269F4FC97694B0582A880003523448D88F95AEFD5D59F09D9EDFC9559ABA5372` |
| [PlantDuel-V201-Showcase.rbxlx](PlantDuel-V201-Showcase.rbxlx) | `631607D50C962D40ECADE6E6BD6A6F71C8683ECBF7BD305251501B8EE3EECED6` |
| [PlantDuel-V201-Backpack.rbxlx](PlantDuel-V201-Backpack.rbxlx) | `FEF0F8EFF966F4756249B330B48FA6837FB6E0A28B6F77079EA47F25D391819D` |
