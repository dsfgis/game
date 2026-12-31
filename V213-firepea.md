# V213 火焰豌豆 · 蓄力、借墙与爆燃

[打开游玩版](打开游玩版.cmd) · [有声演示](FirePea-Showcase-V213.mp4) · [声音前后对比](FirePea-Compare-V213.wav) · [验证对照](openspec/VERIFICATION.md)

本版接在 [V212 寒冰射手](V212-frost.md) 后。火焰豌豆只更新普通形态。没有加入五阶特效。伤害、蓄力时长、后坐位移、反弹速度曲线、碰撞判定与能量豆规则保持原值。

## 看和听

- [14.39 秒有声预览](FirePea-Showcase-V213.mp4) 从短按和分档蓄力开始。约 7.9 秒进入最后一轮蓄力，10.4 秒起连续借墙，11.7 秒贯穿，12.2 秒转入独立终结镜头。
- [同一段攻击的声音对比](FirePea-Compare-V213.wav) 先播 V210，停顿 0.6 秒，约第 5 秒开始 V213。两段保留各自实际混音增益。
- [延长满蓄试听](FirePea-Hold-V213.wav) 在最后一次开火前额外保持 1.5 秒，便于听循环衔接。此延长只用于试听。
- [三次弹射与贯穿](FirePea-Impact-V213.wav) 单独截出最后 2.4 秒。

| 观察位置 | 本版处理 |
| --- | --- |
| [焰冠与炮口](FirePea-V213.png) | 焰根和内芯亮，外焰偏橙红，顶端逐渐透出背景。蓄力时两侧流火沿嘴部下方聚集，满蓄前光芯缩小，锁定时翻开。 |
| [三档弹道](FirePea-Combat-V213.png) | 弹头压墙后先弹出亮芯，再拉出两股长短不同的尾焰。压缩声叠加不同重量的弹射声和破风，下一次接触会压低同一颗弹的尾声。 |
| [火圈](FirePea-Seal-V213.png) | 六个火舌的根部跟着真实边界走。外焰随移动偏向后方，火星逐渐变暗。 |
| [贯穿与终结](FirePea-Finale-V213.png) | 贯穿后短促地向地面散火。终结时先包围目标，再回吸、上冲和向外铺开，留下短暂余火。 |

## 声音与安装

从本次提供的参考片段中截取短段火声、气流和冲击，经过滤波、变速和包络调整，与工程原有火焰、爆炸和少量弹射音混合。25 个 WAV 单独保存在 [Audio-V213](Audio-V213)。本机已完成逐文件校验，旧音源仍保留。

[独立安装包](FirePea-Audio-V213.zip) 附安装说明，适用于只补装 V213 火焰音效的本机 Studio。完整项目仍可用原游玩入口。音效未上传或发布。线上资产和手机外放需另行验收。

## 验证与复现

[58 项回归](release.v213.log) 覆盖四场景脚本核对和 54 项本地检查。[近墙等 15 个混音案例](work/FirePea213/mix-check.log) 与 [弹射时序](work/FirePea213/timing.log) 均通过。固定路线三次反弹与最后命中的 30 毫秒峰值均方根电平依次约为 −16.62、−13.88、−13.12、−8.31 dBFS。[测量记录](work/FirePea213/levels.log)

Studio 后台停在登录页，未取得本版的实机场内录像和出声结果。演示为离线渲染，使用本版代码与模型、旧版同路线的角色姿势和镜头。场地、辉光、透明度排序及空间混音与客户端可能有差异。项目内可运行 [回归脚本](test-v213.ps1) 加 `-Suite` 和 [离线预览脚本](review-solar-v213.ps1)。音源重建使用 [合成脚本](solar-sfx-v213.cjs)，可用环境变量 `SOLAR_FIRE_REF` 指向原参考文件。

同步了[火焰豌豆](openspec/specs/plant-firepea/spec.md)、[模型与动作](openspec/specs/plant-motion/spec.md)、[战斗反馈](openspec/specs/combat-visual-feedback/spec.md)、[战斗音效](openspec/specs/combat-audio/spec.md)、[终结演出](openspec/specs/match-presentation/spec.md)和[本机预览](openspec/specs/studio-previews/spec.md)六份规格。[严格校验记录](work/FirePea213/validate.log)

## 本地场景

游玩版保持自由选角，展示版默认火焰豌豆。主场与背包分别保留原入口。

| 场景 | SHA-256 |
| --- | --- |
| [主场](PlantDuel-Highlands-V213.rbxlx) | 84E9502605AD56A95112B7BD207D511261F1641B02C09A342FE1E73D987E406A |
| [游玩版](PlantDuel-V213-Practice.rbxlx) | 1C530BB3B6CA032BEA5805EE4ED498C03A2C67156A52341FDA3021CD9779F5FD |
| [展示版](PlantDuel-V213-Showcase.rbxlx) | 76DE200BA3D80FB73014E7AB5EC5BB668143CA9C1CBB4DB549C326DD97D23639 |
| [背包](PlantDuel-V213-Backpack.rbxlx) | 17C1035D2AB3B6F172D517076FED1AF1BBE47F26DCDF8E4E41FFDB88FEEAB143 |
