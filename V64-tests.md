# 花园高地 V64 · 植物色彩与明暗

[正式工程](PlantDuel-Highlands-V64.rbxlx) · [快速练习](PlantDuel-V64-Practice.rbxlx) · [自动演示](PlantDuel-V64-Showcase.rbxlx)

[对比 V63 和 V64](Highlands-V64-Compare.html) · [四株合影](Highlands-V64-Cast.png) · [双发近景](Highlands-V64-DoubleField.png) · [表情图](Highlands-V64-Faces.png) · [投掷动作](Highlands-V64-Melon.png)

## 观察建议

用 Roblox Studio 打开快速练习版，按 F5。进入对局后先看双发射手从嘴根到眼睛下方的过渡，再看转向时嘴沿和脸颊的阴影。对比页可拖动滑块，左侧是 V63，右侧是 V64。

| 植物 | 这次的调整 |
| --- | --- |
| 豌豆射手 | 保留明亮的黄绿色。脸颊和嘴根共用一套渐变，嘴内逐层压暗。静止时去掉大块橙色，留下浅绿雀斑。 |
| 双发射手 | 头部和嘴口共用偏青的绿色调。接缝两侧受光方向一致，冠叶、花萼、茎和底叶的明暗逐渐过渡。 |
| 坚果 | 迎光面用蜜黄，暗面用焦糖棕，减少壳面碎斑。凹槽与破损边缘保留深色，果仁保持浅色。 |
| 西瓜投手 | 本体、投篮和果实使用相同的果皮色。条纹经过脸侧时逐渐变淡，切片由红色果肉过渡到浅色白瓤和绿皮。变形开口与投篮沿用相近的浅色边缘。 |

## 嘴根过渡检查

[模型对照记录](cards.v64.log)按两版相同的顶点编号比较。取嘴根区域带有指定法线、横坐标在 0.62 和 0.99 之间的嘴部顶点，在 0.115 个 Roblox 长度单位内找最近的脸颊顶点。分别计算每对顶点的红、绿、蓝通道绝对差，再对通道和点对取平均。通道范围为 0 到 255。这里衡量的是受光和部件着色前的顶点颜色，无法直接换算为屏幕上的视觉改善比例。

| 植物 | 采样点对 | V63 平均差 | V64 平均差 |
| --- | ---: | ---: | ---: |
| 豌豆射手 | 96 | 8.72 | 2.28 |
| 双发射手 | 104 | 12.54 | 3.96 |

[Studio 表情采样](studio-faces.v64.log)中，普通豌豆的头部与嘴口同为 `#FFFFFA`，双发同为 `#D0F1FF`。这是叠加在顶点颜色上的部件色。对照测试还检查了三角形连接、顶点坐标与自定义法线长度。三角形连接保持一致。双发嘴部计算中乘法的结合顺序产生了极小的舍入误差，全部受测网格的单轴最大差为 2.22 × 10⁻¹⁶，低于 10⁻¹² 的容差。

## 验证结果

12 组离线检查与 6 组本地 Roblox Studio 测试通过。

| 范围 | 检查内容 |
| --- | --- |
| [工程](highlands.v64.log) · [选角与模型](cards.v64.log) | 与 V63 核对场景、光照、选角卡片、动作和战斗规则。正式版、练习版与演示版的 12 个共用模块一致。 |
| [结构](model.v64.log) · [网格](shape.v64.log) · [西瓜](melon.v64.log) | 检查曲面封闭、三角形朝向、坚果破损档位、西瓜开口和投掷逻辑。 |
| [对战](combat.v64.log) · [视角](court-view.v64.log) · [场地](courts.v64.log) · [转向](steer.v64.log) · [回放](replay.v64.log) | 九组回放与历史记录相同，重复运行结果一致。 |
| [音频](audio.v64.log) · [飞溅](spray.v64.log) | 音效、汁滴、叶片和外壳碎片。 |
| [Studio 练习](studio-quickplay.v64.log) · [Studio 对战显示](studio-visual.v64.log) | 选角、瞄准、转向、受击、模型加载、茎叶连接、血条与对局清理。 |
| [Studio 表情](studio-faces.v64.log) · [Studio 西瓜投手](studio-melon.v64.log) | 18 个表情样本、闭眼高光、切片连投、大西瓜变形、减速区域和结算。 |
| [Studio 坚果](studio-nut.v64.log) · [Studio 受击](studio-surface.v64.log) | 格挡、元素球返还、连击、飞溅、低闪光设置与清理。 |

## 复现

在 PowerShell 7 中使用可运行的 `fengari.cmd` 和 Roblox Studio，确保待测 V64 工程未在 Studio 中打开。

```powershell
./build.ps1
./preview-practice.ps1
./preview-show.ps1
./test-v64.ps1
./test-v64.ps1 -StudioOnly -Studio visual,melon,faces,quickplay,nut,surface
./preview-faces.ps1
./preview-melon.ps1
./preview-cast.ps1
```

## 核验范围

对比图采用两版 Studio 实测姿势离线渲染，隐藏了战斗界面，实际光影与动作采样帧可能有差异。四株同框为展示用合影，实战仍为两株对战。演示版核对了共用模块，未单独运行完整演示流程。本轮未做手机真机或双客户端联机测试，未发布线上版本。

## 本地工程 SHA-256

| 工程 | 校验值 |
| --- | --- |
| PlantDuel-Highlands-V64.rbxlx | `2C592531486781746AD4F0027882DA5CDF0B7CF84559BE657BD3CD67E21315BF` |
| PlantDuel-V64-Practice.rbxlx | `1EBA4782868053C90E17A8F6C77192E298432928D2C03040383DC7F925FD12C4` |
| PlantDuel-V64-Showcase.rbxlx | `87717266BFEDB8B50DF1387E470927CC5F252924133D3A444BA9952F7806E846` |
