# V214 火焰豌豆的本体和火焰音效

[打开游玩版](打开游玩版.cmd) · [14 秒有声预览](FirePea-Showcase-V214.mp4) · [新旧音效对比](FirePea-Compare-V214.wav) · [核验记录](openspec/VERIFICATION.md)

改动限于普通形态。三档蓄力门槛、伤害、反弹路径、后坐位移、火圈判定、能量豆和对手数值沿用 V213，没有新增五阶特效。四个场景的游戏脚本只更新了 FlameCrown、GardenCast、FirePeaFX 和 CourtAudio。

## 看模型

[新版六视图](FirePea-V214.png) · [上版六视图](FirePea-V213.png) · [对战分镜](FirePea-Combat-V214.png) · [吞没分镜](FirePea-Finale-V214.png)

- 嘴根从脸颊向外收，明暗与红橙色随脸部一起变化。嘴沿留一小块暖色高光，内膛有更深的暗红和底部火光。弱化额头整片亮斑，保留两眼的高光和表情。
- 头焰有主焰、错开弯曲的侧焰和内部亮焰。四片叶子有独立的卷边、叶脉和起伏。简化模型保留主要轮廓。
- 满蓄松手时先打开嘴部，再释放鼓腮并回弹。在固定 30 帧回放中，松手附近的嘴部局部长度依次为 0.895、0.973、1.072。前两次变化约为 8.67% 和 10.17%。
- 一档保留小火种，二档有旋转的外焰。三档亮芯先窄后长，侧焰分成不同长度的两股。撞墙时亮芯先压窄，外焰贴墙铺开，反弹后往新的方向卷起。火星和残火不参与伤害。

## 听声音

[对比片段](FirePea-Compare-V214.wav) 从 V213 开始，约 4.96 秒切到 V214。两段使用同一路线。另有[蓄力到贯穿](FirePea-Charge-V214.wav)、[满蓄停留](FirePea-Hold-V214.wav)、[反弹与贯穿](FirePea-Impact-V214.wav)和[独立音效包](FirePea-Audio-V214.zip)。

两个素材来自玩家提供的录像。68d7e2bc 开头的文件提供 40 段，主要是进气、破风和爆燃。1c5a2e2d 开头的文件提供 24 段，用于燃烧和冲击。合计 64 段，剪接成 25 个本机音效。使用变速、滤波、音量包络和循环交叠，未额外生成鼓点、弹簧音或噪声层。带解说的 0d429e33 录像没有混入声音。[剪辑清单](work/FirePea214/cuts.csv)中的 fire 和 coal 依次对应上述两段素材。[制作脚本](solar-sfx-v214.cjs) 可在保留原素材时复验。

| 固定路线 | 触墙至出墙声 | 30 毫秒窗口的峰值均方根电平 |
| --- | --- | --- |
| 第一次反弹 | 45.03 毫秒 | −20.33 dBFS |
| 第二次反弹 | 65.06 毫秒 | −17.05 dBFS |
| 第三次反弹 | 85.08 毫秒 | −15.28 dBFS |
| 最终贯穿 | — | −11.75 dBFS |

此处是离线混音的相对强弱。短墙段沿用提前切入和命中时清理旧声的逻辑。声音包已安装至当前电脑 Studio 的 PlantDuelV214 目录。游玩入口会在启动前检查本地声音。没有向 Roblox 上传声音或发布游戏。

## 核对范围

已通过 58 项场景与脚本回归、15 组声音测试、25 个本机文件的一致性检查，以及 OpenSpec 严格校验。Studio 在本地游玩版副本加载完整网格和全部声音，完整、兼容、恢复完整三轮各检查 103 个姿态。Studio 编辑环境直接运行主场景的渲染模块，3 条路径共 1,098 个战斗样本，另有两组 66 帧吞没、近墙、旁观和精简显示。可见的角色位置及目标血量与上一份 Studio 固定路线逐帧相同。新回放的 43 个音效触发和 115 次飞行声变化与模拟记录一致。此渲染测试记录声音调用，未进行实时混音。Studio 的完整 PlaySolo 测试启动了服务端，等待客户端回传超时。此项、在局内多音轨同时播放时的听感和线上同步没有计为通过。

有声预览由当前版本脚本离线重放，包含 366 帧战斗和 66 帧终结。人物、对手、镜头、特效、命中与声音时间取自 V214 的 [Studio 本地渲染测试](work/FirePea214/studio-report.log)。另用独立模拟与 V210 存档核对战斗数据。[比对记录](work/FirePea214/capture-check.log)　材质、光照和声音混合为离线近似。未在手机真机上验收。

本版已同步[火焰豌豆](openspec/specs/plant-firepea/spec.md)、[植物动作](openspec/specs/plant-motion/spec.md)、[战斗特效](openspec/specs/combat-visual-feedback/spec.md)、[音效](openspec/specs/combat-audio/spec.md)、[终结演出](openspec/specs/match-presentation/spec.md)和[本机预览](openspec/specs/studio-previews/spec.md)。[严格校验记录](work/FirePea214/validate.log)

## 本机场景

游玩版保留自由选角，展示版默认火焰豌豆。

| 场景 | SHA-256 |
| --- | --- |
| [主场](PlantDuel-Highlands-V214.rbxlx) | C6F69BC00858ADFFC61173151734486DE725D8AED098E99B2BBECD262B9248E4 |
| [游玩版](PlantDuel-V214-Practice.rbxlx) | 55F816AC255881A534CDD66306B3A919CAC5B3FD01A5CA31FFAD9D9558CF3B5F |
| [展示版](PlantDuel-V214-Showcase.rbxlx) | CE7983EDD7AAD964346F9CE1E85E081DF8CBA37CBE3EB71997600DFA675ADC27 |
| [背包](PlantDuel-V214-Backpack.rbxlx) | 9B4F240C66544C9393776AB1A6A1BA898FF284B7F6BF07180EDA645E80897DFD |
