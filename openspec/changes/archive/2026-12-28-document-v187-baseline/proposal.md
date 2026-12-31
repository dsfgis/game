# V187 现行规格与历史分界

## Why

版本说明已发展到 V187，OpenSpec 中仅保留两批较早的未归档设计。开发者需要能从每个玩法追溯到生效条件、实际参数和可复验的案例，避免将早期原型当作当前规则。

## What Changes

- 按 V187 四份场地共用的行为补齐正式规格，单列八株出战植物和五株保留原型。
- 为旧设计、各版说明与现行规则建立可追溯索引，保留历史文件与原验收状态。
- 在项目协作规范中明确同次更新、同步评审与验证要求。

## Capabilities

### New Capabilities

- `plant-roster` 出战名册、生命与价格
- `plant-peashooter` 豌豆射手与撒豆成兵
- `plant-repeater` 双发射手与三相浮游炮
- `plant-wallnut` 坚果墙与三相护体
- `plant-melon` 西瓜投手与爆裂瓜雨
- `plant-snapdragon` 火龙草与炎龙逐珠
- `plant-coconut` 椰子炮与螺旋破城炮
- `plant-frost` 寒冰射手与霜镜双生
- `plant-firepea` 火焰豌豆射手与烈阳禁环
- `plant-puff` 小喷菇的保留原型
- `plant-cabbage` 卷心菜投手的保留原型
- `plant-bloomerang` 回旋镖射手的保留原型
- `plant-corn` 玉米投手的保留原型
- `plant-boxer` 菜问的保留原型
- `match-session` 报名、配对、开球与退场
- `match-draft` 组队、公共卡与补卡
- `round-economy` 阳光、部署、继承与整场胜负
- `arena-combat` 运动、碰撞、伤害与小局结算
- `battle-items` 战斗资源、限制状态与解除
- `energy-bean` 能量豆与无豆分支
- `player-controls` 瞄准、开火、转向与快捷键
- `bot-battle` 人机练习、难度与决策
- `spectator` 旁观与场次隔离
- `plant-inventory` 背包、图鉴与拥有记录
- `plant-progression` 经验、阶级与品质
- `plant-skins` 外观、形态与特效开关
- `garden-exploration` 宅邸、交通与花印
- `garden-court-visuals` 庭院布置、赛场尺寸与标识
- `plant-motion` 植物造型、动作与模型降级
- `combat-visual-feedback` 弹道、命中、血条与反馈
- `combat-audio` 战斗声音、混音与听众
- `match-presentation` 入场、终结、胜利与跳过
- `display-settings` 画质、操作辅助与减弱动态效果
- `studio-previews` 主场、练习、展示与背包入口

### Modified Capabilities

## Impact

只整理文档与协作约定。范围包括 OpenSpec、项目根目录的 AGENTS.md 和历史索引。维持游戏脚本、场地、资产、存档接口及旧变更原样。
