# V188 寒冰射手「永夜白昼」

[19 秒声画回放](Frost-Winter-V188.mp4) · [双形态模型](Frost-Atelier-V188.png) · [技能对照](Frost-Overview-V188.png) · [双形态终结](Frost-Coda-V188.png) · [失温与换位慢放](Frost-Twins-Slow-V188.mp4)

在 [V187](V187-firepea.md) 上更新寒冰射手棱彩皮肤，保留火焰豌豆和已有数值。所有游戏模型随场景交付，运行时无需 Blender。

## 看效果

| 入口 | 适合检查 |
| --- | --- |
| [展示](PlantDuel-V188-Showcase.rbxlx) | 默认五阶白昼。用形态按钮切换永夜、原生和白昼，观察双分身与终结 |
| [练习](PlantDuel-V188-Practice.rbxlx) | 在出战界面选寒冰射手与永夜白昼，可亲自试普通弹、冰锥、失温与换位 |
| [背包](PlantDuel-V188-Backpack.rbxlx) | 检查形态、穿戴、阶级和装扮特效开关 |
| [主场](PlantDuel-Highlands-V188.rbxlx) | 常规报名和对战 |

### 羽饰与霜面

每种形态用六条主羽曲线，沿左右两侧展开。每侧上、中、下三组羽片随呼吸及发射回弹错开。白昼用舒展的银白羽尖，永夜用上扬的蓝黑羽尖。保留原有鼓腮、蓝色嘴腔与环状后冰晶。在头颊上分开主反光和下缘透光，叶缘与晶面使用不同的亮度和过渡。

[白昼姿势](Frost-Poses-Dawn-V188.png) · [永夜姿势](Frost-Poses-Night-V188.png) · [可编辑工程](Winter-Atelier-V188.blend)

### 常规攻击与终结

| 环节 | 变化 |
| --- | --- |
| 弹体 | 刻出冰棱尖端，在弧形拖尾上移动短高光，给永夜留出暗面 |
| 普通命中 | 先闪出接触面切光，三片短冰羽迅速收束，留出下一击的空间 |
| 强化冰锥 | 从贯穿的远侧错时展开八片长羽，压低脚下冰道亮度，去除重复冰面 |
| [白昼终结](Frost-Finale-Dawn-V188.png) | 冰萼逐对绽开，镜片向外散开，银白天鹅残影向上展开 |
| [永夜终结](Frost-Finale-Night-V188.png) | 晶刃收拢，天鹅斜向俯冲，双道冷光切入冰湖 |
| 触地 | 按主纹、分叉、余光依次展开。完整画质下为六道主纹、十二道支纹，精简模式保留关键动作 |

没有更改伤害、控制、携豆分支、层数、换位、分身判定或音频资源。失温仍延迟 0.3 秒，终结主冲击落在片段开始后 1.10 秒。

## 文件与复核

- [Blender 5.3.1 工程](Winter-Atelier-V188.blend) 保存模型、顶点色、法线、双形态灯光、三个机位和默认隐藏的 00 曲线集合。展示姿势由 Studio 的第 48 帧关节记录生成，完整动作由游戏驱动。Blender 使用独立灯光，回放根据 Studio 采样重绘，使用固定靶和简化背景，均与 Roblox 实机画面有差异。
- [羽片曲线](V188-review/feathers.py) 在 Blender 里生成可编辑的五控制点曲线。编辑后保存工程，在项目根目录使用 `blender --background Winter-Atelier-V188.blend --python V188-review/feathers.py -- --rebake` 导出 [492 个截面](V188-review/guides.luau)。将内容替换到 [GardenSkin](src/GardenSkin.luau) 中从 `-- Blender guide bake V188` 开始至 `-- Frosted glass and a pair` 之前的区段，再运行打包脚本。曲线数据嵌在游戏内，不依赖外部网格服务。
- [动作](src/GardenCast.luau) · [特效](src/FrostFX.luau) · [展示入口](preview-show.luau) · [Studio 模型导出](export-winter-v188.cjs) · [材质与布景](V188-review/scene.py)。重新打开工程烘焙的曲线与游戏内采样一致，详见 [检查记录](V188-review/check-atelier.log)。
- [发布检查](release.v188.log) 核对四版各 75 个脚本项、V187 文件摘要与 44 项回归。[Studio 摘要](studio-frost-summary.v188.log) 覆盖两种形态、展示、练习、换装、移动预设和网格拒绝共七组。移动预设与网格拒绝各覆盖 11 种植物和皮肤搭配。手机真机、多人公网负载未测。
- [时序检查](sync.v188.log) 按 60 Hz 逻辑每两帧采样。两种形态均核对了接触、满层、换位、破镜、分支冰纹和收尾声音。[音画信息](reel.v188.log) 记录 568 帧，30 fps，音频峰值 −2.8 dB。
- 正式规格见 [寒冰射手](openspec/specs/plant-frost/spec.md)、[外观与形态](openspec/specs/plant-skins/spec.md) 和 [Studio 入口](openspec/specs/studio-previews/spec.md)。

## V188 文件校验

| 场景 | SHA-256 |
| --- | --- |
| PlantDuel-Highlands-V188.rbxlx | A49CD5648B3E4CD395D7FEDFE863EA8885940550E82200843EAD9493968AF862 |
| PlantDuel-V188-Backpack.rbxlx | 6E0901315102577C5CFBDD315FEEE4AB3184AE47FD2A8AFE9E5C7B5DF7B195FD |
| PlantDuel-V188-Practice.rbxlx | 3767F8DE5454795F5AF9A4AF0DA6A4262767FCE05B4C0EC37E6E3A34DE4B71F3 |
| PlantDuel-V188-Showcase.rbxlx | 77AAF0F1687DF89B557E1480963AE03812953253A3FFA933CB76B69C661A9065 |
