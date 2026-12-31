# 花园高地 V81 · 远程植物取消主动转向

[练习场](PlantDuel-V81-Practice.rbxlx)　[正式工程](PlantDuel-Highlands-V81.rbxlx)　[演示场](PlantDuel-V81-Showcase.rbxlx)　[源码和工程包](Highlands-V81-Sources.zip)

在 Roblox Studio 打开 V81 练习场，按 F5，点「切换单局」即可选择双方植物。

## 战斗操作

| 当前开放植物 | 开球后的移动 | 仍可操作 |
| --- | --- | --- |
| 豌豆射手、双发射手、椰子加农炮 | 无主动转向 | 瞄准、按住开火、切换开火模式 |
| 西瓜投手 | 无主动转向 | 选择落点、按住投掷、切换开火模式 |
| 火龙草 | 保留 WASD、拖动转向和点按掉头 | 两次转向，3.5 秒恢复一次。保留吐息瞄准和开火模式 |
| 坚果墙 | 保留专属冲刺 | Q 翻面、E 冲刺、触屏瞄准 |

远程植物仍可选择开球方向。碰墙反弹、植物碰撞、击退和后坐力保留。玩家和 AI 共用转向判定。远程植物不再显示转向次数、冷却条、拖动预览和脚下的移动箭头。攻击准星、落点提示、R 键和触屏开火模式按钮保留。伤害、射程、移速、生命和阳光价格沿用 V80。

隐藏植物保持隐藏。内部规则只给火龙草、小喷菇和菜问配置通用转向。菜问保留原本的冲刺。尚未开放的全场远程植物同样无法主动转向。

## 2026 年 12 月 15 日验证

- [双人对局](studio-steer.v81.log)在 Roblox Studio 使用两个本地客户端，固定起始位置、移速和发射时间。测试触屏西瓜投掷、双发鼠标瞄准和服务器拒绝直接转向请求。换局后验证火龙草斜向、拖动、点按、次数消耗与恢复，以及坚果冲刺。
- [练习场西瓜投手](studio-quickplay.v81.log)验证触屏选点、手动投掷、自动攻击及豌豆 AI。另用[双发射手](studio-feel.v81.log)验证点射、连发、取消和 R 键双向切换。
- [豌豆对椰子](studio-ranged.v81.log)检查开球方向、转向禁用、触屏点射和自动发射。大师难度椰子炮 AI 在没有转向次数的情况下正常蓄力开火。
- [离线输入](wasd.v81.log)和[战斗规则](steer.v81.log)检查双方位置、方向键组合、触屏、旧转向次数、五档 AI、开火模式、被动反弹与减速。Studio 使用模拟输入，未做手机真机测试。
- [完整回归](test.v81.log)通过。沿用 16 组旧回放输入，用 V80 跳过主动转向、移除转向次数后的结果作[独立对照](replay-v81.expected.txt)。V81 仍提交原回放的掉头指令，连续两次结果均与对照一致。未改写 V66 的原始对照文件。
- [版本核对](art.v81.log)确认正式工程只改动 Combat、CourtView 和 DuelClient，另 35 份脚本一致。三份 V80 工程原样保留。本版仅在本地生成，未发布到线上。

## 复测

PowerShell 7 下依次运行 `./build.ps1`、`./preview-practice.ps1`、`./preview-show.ps1`。安装 Fengari CLI 后运行 `./test-v81.ps1` 和 `./art-v81.spec.ps1`。装有 Roblox Studio 和项目音效时可运行 `./test-v81.ps1 -StudioOnly -Studio quickplay,feel,ranged,steer`。

| 工程 | SHA-256 |
| --- | --- |
| PlantDuel-Highlands-V81.rbxlx | 4B3E067A55429670A428E1B3436BD95B5BCBFB0261A3123C30D1AB2EBE8A7BBB |
| PlantDuel-V81-Practice.rbxlx | F7C8C6D2629F17B2B2D2096BEF840B1B413EF6EAA367C0F97EA4FADFE70785F0 |
| PlantDuel-V81-Showcase.rbxlx | 64E6B832BBA541E50EF6759B65560D0366AD7FA2109E73FC7DA91F1EB120DF37 |
