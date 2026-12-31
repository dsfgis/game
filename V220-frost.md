# V220 寒冰射手「永夜白昼」的前三发普通弹

[同机位对比](Winter-Compare-V220.png) · [低阶、五阶与第四发](Winter-Volley-V220.png) · [出膛与命中](Winter-Shot-V220.png) · [双形态慢放](Winter-Shot-V220.mp4)

在 Roblox Studio 打开[展示场](PlantDuel-V220-Showcase.rbxlx)，按 F5。先看白昼连续发射四次，再切换永夜。切到一阶可以看到低阶冰珠。需要自己瞄准时可进入[本版练习场](PlantDuel-V220-Practice.rbxlx)。[本机游玩入口](打开游玩版.cmd)默认跟随工程当前版本。

## 还原范围

V207 开始[镜湖重塑](V207-frost.md)。本次从 [V206 原场景](PlantDuel-Highlands-V206.rbxlx)取回每轮第 1 至 3 发的普通攻击。白昼使用银白晶面，永夜使用深蓝晶面。短翼、折光、尾流和直接命中的收放遵循当时的弹体表现。

| 项目 | V220 的表现 |
| --- | --- |
| 前三发，五阶特效开启 | V206 的切面冰棱、旋转晶芯、两侧小翼与双股尾流。满尺寸缩放为 2.38 × 0.832 × 0.832。白昼与永夜尾流上限分别为 7.034 和 6.46 stud |
| 前三发，低阶或未开启五阶特效 | V206 的八切面冰珠和两侧短翼，缩放为 1.20 × 1.026 × 1.026 |
| 普通弹命中与落空 | 命中时晶面短暂压缩，短羽和碎冰散开，尾流回收。保留格挡和分身跟射分支。普通弹撞墙收尾，保留原声音事件 |
| 第四发 | 延续 [V218](V218-frost.md) 的短冰矛和五阶长冰锥，含锥肩羽片、侧刃、撞墙碎晶及穿透冰芯 |
| 冰道 | 保留 V211 内部流光、冰面和几何细节，继续去掉外层长方形 |
| 其余内容 | 沿用 V219 的形态归属、角色动作、失温、分身、换位、大招、镜湖终结、声音与战斗数值。原生寒冰及火焰豌豆不变 |

缩放值为绘制参数。命中判定仍由原战斗模块控制。对比图左列是 V219，右列是 V220。上排白昼，下排永夜。慢放使用 Studio 每秒 30 帧的姿态和弧线采样，每种形态取 24 帧并以每秒 12 帧离线绘制，合计 4 秒。短片静音，未展示对局界面。实际光照、透明度和声音以 Studio 为准。

## 对照与复验

- [寒冰射手](openspec/specs/plant-frost/spec.md) · [皮肤](openspec/specs/plant-skins/spec.md) · [战斗视觉反馈](openspec/specs/combat-visual-feedback/spec.md) · [场景入口](openspec/specs/studio-previews/spec.md)
- [规格索引](openspec/README.md) · [版本沿革](openspec/HISTORY.md) · [验证记录](openspec/VERIFICATION.md) · [构建脚本](rebuild-winter-v220.ps1)
- [同输入视觉与声音检查](winter-geometry-v220.spec.lua)将普通弹和 V206 比较，把第四发、冰道及周身光效和 V219 比较。声音比较采用两版相同的事件与监听位置。

以 [V219](V219-firepea.md) 的四份已核对场景为底稿，只更新 FrostFX 和 GardenSkin。本机验证不覆盖移动真机和线上多人网络，未发布至线上。

| 本机场景 | SHA-256 |
| --- | --- |
| [主场](PlantDuel-Highlands-V220.rbxlx) | 3CD73BE7E6B8F1B8A3918A8C4747BF5A452E6F4BD9EBB66B71C666411978E29F |
| [练习场](PlantDuel-V220-Practice.rbxlx) | 83400CF4BCB1F2F2B8B328346A30A0672F1E2B8584F015D73E0D3400808D4926 |
| [展示场](PlantDuel-V220-Showcase.rbxlx) | 18A44DBD939B242461BF4D1DCE3A5AC1F60447795630CB3F6CF5C6C2110A7021 |
| [背包](PlantDuel-V220-Backpack.rbxlx) | 3C16FA365AB193B9AB22D5A71AF2DF25EDB019FAA67E32C6CAAB226D5F0DACC2 |
