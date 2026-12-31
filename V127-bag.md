# V127 植物背包文字调整

[背包试玩](PlantDuel-V127-Backpack.rbxlx) · [正式花园](PlantDuel-Highlands-V127.rbxlx) · [练习](PlantDuel-V127-Practice.rbxlx) · [演示](PlantDuel-V127-Showcase.rbxlx)

在 Studio 打开背包试玩工程后按 F5。试玩记录仅在 Studio 内生效。正式花园按 B 或点击「植物背包」进入，查看未拥有的植物请切换到「植物图鉴」。

![背包界面预览](V127-Backpack.png)

预览根据 Studio 采样的实际文字宽高、控件位置与模型重绘，系统字形和光照会有差异。上一版预览按字号上限估算，漏掉了运行时文字偏小的问题。

## 字体调整

之前的单行标签配置使自动缩放失效，实际字号停在默认的 8。现在标题、正文、卡片名和操作按钮各自指定字号，整页随背包缩放。小屏幕会额外放大说明与状态文字。屏幕外层的背包入口根据按钮的可用宽高单独调整。

| Studio 实测文字高度 | 旧版 1366 × 720 | 新版 1366 × 720 | 新版 360 × 590 |
| --- | --- | --- | --- |
| 背包标题 | 8 px | 38 px | 20 px |
| 详情植物名 | 8 px | 32 px | 17 px |
| 卡片植物名 | 8 px | 23 px | 12 px |
| 经验等级 | 8 px | 21 px | 12 px |
| 携带状态 | 8 px | 18 px | 11 px |
| 大盾牌数字 | 8 px | 52 px | 27 px |

## 验证

- [Studio 字体检查](studio-type-v127.spec.luau) 覆盖六档横竖屏尺寸、六株植物、空背包、图鉴、选队倒计时、未解锁阶级与待保存搭配。18 组场景共检查 987 个可见文字标签，另测 3 种入口按钮尺寸。[改动前](studio-type-before.v127.log) · [改动后](studio-type.v127.log)
- [工程比对](test-v127.ps1) 确认四个文件相对 V126 仅变更 PlantBag。经验、品质、皮肤、拥有关系及对战规则沿用 [V126](V126-bag.md)。[测试结果](test.v127.log)
- 界面预览可用 [Studio 采样](studio-bagview-v127.spec.luau) 的输出运行 `node review-bag-v126.cjs studio-bagview.v127.log` 生成。

| 文件 | SHA-256 |
| --- | --- |
| PlantDuel-Highlands-V127.rbxlx | FD6DC5532382DF2222FCB70D62102D38E27C17B123199503BFF80872CEC13BB1 |
| PlantDuel-V127-Backpack.rbxlx | 309132BC688E3A704C5CC179B54D7BEC63E28786E54ED58E50FC1B301D6691F3 |
| PlantDuel-V127-Practice.rbxlx | F3EBB4E2D0830F9758C31F7878FDE9AD49A8803172C167ACEFE07FD12A290D90 |
| PlantDuel-V127-Showcase.rbxlx | DE3DBF7868456AE57478FF39F483EB276263E448347CF0C8528D1FD9DEAF30F2 |
