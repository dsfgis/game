# 花园高地 V50 · 路面配色与落地清理

2026-12-15 · [Roblox Studio 工程](PlantDuel-Highlands-V50.rbxlx) · [与 V49 同机位对比](Highlands-V50-Compare.html) · [受击慢放](Highlands-V50-Juice.gif)

## 改动范围

| 区域 | 结果 |
| --- | --- |
| 受击 | [汁滴](src/JuiceEffects.luau)到达地面即隐藏。[场地特效](src/CourtSurface.luau)保留重击时弹起的颗粒，持续 120 到 160 毫秒。普通、寒冰、火焰、蓝火、雷电及击败都不再生成地面液斑。 |
| 花园与战斗场 | 参考草坪周围的暖米白石板，采用 `#E5DEC1`、`#EFE8CC`、`#EDE5CE`、`#F2EBD1`、`#ECE2C7`、`#E7E0CA` 六种相近色，保留原有铺装形状和接缝。 |
| 车道 | 横向车道和路口使用 `#8B97AD`，东侧车道使用稍深的 `#8392A7`。保留人行横道及方向标记。 |

## 验证记录

- [工程检查](highlands.v50.log)比对 V49 和 V50。花园中 2,017 个铺装部件改色。排除这些颜色属性后，整个 Workspace 与 V49 一致。灯光、植物、瞄准、服务器和战斗规则也与 V49 一致。
- [场地与受击](court-view.v50.log)在 30、60、120 帧每秒下检查落点、液滴隐藏、二次弹起和回收。普通命中不创建地面特效。精简模式和观战模式均检查粒子数量上限。
- [旧版](studio-surface.v49.log)和[新版](studio-surface.v50.log)均按相同时间采样。59 个画面样本中，五类地面斑迹累计可见记录从 203 条降到 0 条，空中汁滴、细粒、分离的小滴和弹起小滴的可见记录在两版中各有 406 条。同一个物体跨帧重复计数。反弹命中后 690 毫秒原有三摊汁渍，现已全部消失。
- 七组离线测试通过，涵盖战斗、表现、音效、场地、模型、造型和回放。[九组回放](replay.v50.log)与 V41 到 V49 各版一致。
- Roblox Studio 本地通过 [场景配色](studio-art.v50.log)、[受击表现](studio-surface.v50.log)、[画面与界面](studio-visual.v50.log)、[元素效果](studio-elements.v50.log)、[人机练习](studio-match.v50.log) 五组测试。

预览根据工程与 Studio 记录的变换数据在本地渲染。光影以实际运行设备为准。本次未做手机实机测试，未发布到线上。

## 在本机复查

在本目录用 PowerShell 7 执行，离线测试使用已配置的 Fengari。Studio 自动测试会打开和关闭独立的测试实例。

```powershell
./test-v50.ps1
./test-v50.ps1 -StudioOnly -Studio art,surface,visual,elements,match
./preview-duel.ps1 Court
./preview-impact.ps1 -Movie
```
