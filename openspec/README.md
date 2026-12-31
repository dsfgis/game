# 植物弹射对战 · 现行规格

**当前基准为 V222。** 共 34 份正式规格，包含 282 条要求和 432 个验收场景。火焰豌豆接入 B 版自然连贯音效，保留现有战斗数值和五阶表现。查阅[正式规格](specs)、[版本沿革](HISTORY.md)与[验证对照](VERIFICATION.md)。

## 快速查阅

- **本机游玩**　双击[打开游玩版](../打开游玩版.cmd)先检查当前 Studio 的音效，载入场景后按 F5。详见[本机声音复核](VERIFICATION.md)。

- **设计植物**　先核对[名册和数值](specs/plant-roster/spec.md)，再对照[能量豆](specs/energy-bean/spec.md)、[状态交互](specs/battle-items/spec.md)、[输入](specs/player-controls/spec.md)与[角色造型](specs/plant-motion/spec.md)。
- **核对对局**　按[报名](specs/match-session/spec.md)、[组队补卡](specs/match-draft/spec.md)、[部署与继承](specs/round-economy/spec.md)、[开战与超时](specs/arena-combat/spec.md)、[胜利与重赛](specs/match-presentation/spec.md)查阅。
- **回看版本**　[火焰豌豆 B 版](../V222-firepea.md) · [火焰蓄力与连续弹射](../V221-firepea.md) · [永夜白昼的前三发普通弹](../V220-frost.md) · [火焰豌豆的回弹与爆燃](../V219-firepea.md) · [冰锥与镜湖冲击](../V218-frost.md) · [火焰豌豆的焦痕与裂纹](../V217-firepea.md) · [火焰弹射与品质调整](../V216-firepea.md) · [永夜白昼的双生与镜湖](../V215-frost.md) · [火焰豌豆的模型与实录音效](../V214-firepea.md) · [普通火焰豌豆的蓄放与爆燃](../V213-firepea.md) · [细羽、冰纹与镜湖弧光](../V212-frost.md) · [永夜白昼的双生互动](../V211-frost.md) · [火焰豌豆的三次借墙与火焰吞没](../V210-firepea.md) · [永夜白昼的镜光与倒影](../V209-frost.md) · [火焰豌豆与三次弹射](../V208-firepea.md) · [镜湖双形态](../V207-frost.md) · [普通形态重制](../V206-firepea.md) · [蓄力增伤与后坐](../V205-firepea.md) · [弹射与贯穿音效](../V204-firepea.md) · [聚火、折返与焚尽](../V203-firepea.md) · [蓄力、弹射与火焰吞没](../V202-firepea.md) · [满蓄头部与攻击反馈](../V201-firepea.md) · [三折弹射和贯穿](../V200-firepea.md) · [炮响和重击](../V199-firepea.md) · [焰冠、彗星与直击](../V198-firepea.md) · [后坐与离墙猛冲](../V197-firepea.md) · [三档反弹与冲击](../V196-firepea.md) · [反弹、破风与受击爆燃](../V195-firepea.md) · [三档彗星与爆燃](../V194-firepea.md) · [焰冠、后坐和三折冲击](../V193-firepea.md) · [焰冠、折返与贯圈](../V192-firepea.md) · [六芒火环与爆燃](../V191-firepea.md) · [分叉火冠、流光与音效](../V190-firepea.md) · [火焰射手移动与流光](../V189-firepea.md) · [永夜白昼模型与演出](../V188-frost.md) · [火焰射手原说明](../V187-firepea.md) · [V187 冻结快照](changes/archive/2026-12-28-document-v187-baseline/specs) · [历版变更和缺号说明](HISTORY.md) · [逐项复核记录](VERIFICATION.md)。

### 全部可玩植物速查

| 品种 | 阳光 | 标准生命上限 | 基础移速 | 普攻间隔（秒） | 主要技能 |
| --- | ---: | ---: | ---: | ---: | --- |
| [豌豆射手](specs/plant-peashooter/spec.md) | 75 | 840 | 52 | 0.8 | 撒豆成兵 |
| [双发射手](specs/plant-repeater/spec.md) | 150 | 896 | 52 | 1.05 | 三相浮游炮 |
| [坚果墙](specs/plant-wallnut/spec.md) | 150 | 1260 | 72 | 接触触发 | 保龄球、三相护体 |
| [西瓜投手](specs/plant-melon/spec.md) | 200 | 1008 | 46.8 | 1.5 | 爆裂瓜雨 |
| [火龙草](specs/plant-snapdragon/spec.md) | 225 | 924 | 56 | 0.86 | 炎龙逐珠 |
| [椰子炮](specs/plant-coconut/spec.md) | 250 | 910 | 42 | 2.8 | 螺旋破城炮 |
| [寒冰射手](specs/plant-frost/spec.md) | 150 | 714 | 50 | 0.8 | 霜镜双生、最远换位 |
| [火焰豌豆射手](specs/plant-firepea/spec.md) | 200 | 784 | 52 | 0.8 | 烈阳禁环 |

寒冰未携带能量豆时满血为 **756**。其余品种不因未携带获得独立数值强化。以上数值不含继承、控制、强化和装扮演出。场内距离与速度采用模拟单位及单位每秒，世界尺寸使用 studs。帧数按每秒 60 步换算。伤害默认指减免前的数值。

## 按系统查找

### 名册与数值口径

| 规格 | 关注点 | 要求 / 场景 |
| --- | --- | ---: |
| [出战名册、生命与价格](specs/plant-roster/spec.md) | 八株正式出战、满血、速度与价格、生命口径 | 3 / 5 |

### 八株可玩植物

| 规格 | 关注点 | 要求 / 场景 |
| --- | --- | ---: |
| [豌豆射手与撒豆成兵](specs/plant-peashooter/spec.md) | 普攻与计数、反弹五连发、留芽与激活、万豆归一、角色识别与收尾 | 5 / 8 |
| [双发射手与三相浮游炮](specs/plant-repeater/spec.md) | 独立双发轮次、离口改瞄与元素、三相浮游炮、引导与空袭、连发视觉与声音 | 5 / 9 |
| [坚果墙与三相护体](specs/plant-wallnut/spec.md) | 壳体与格挡、格挡资源、普通撞击、保龄球、三相护体、壳体演出 | 6 / 11 |
| [西瓜投手与爆裂瓜雨](specs/plant-melon/spec.md) | 载荷与蓄势、预判地面、落地分区、爆裂瓜雨、投掷表现 | 5 / 8 |
| [火龙草与炎龙逐珠](specs/plant-snapdragon/spec.md) | 龙息与灼烧、普通飞龙、炎龙逐珠、触龙与焚天龙陨、可见性 | 5 / 8 |
| [椰子炮与螺旋破城炮](specs/plant-coconut/spec.md) | 普通椰子炮、五片碎壳、破城炮起势、吸壳推墙、炮击表现 | 5 / 7 |
| [寒冰射手与霜镜双生](specs/plant-frost/spec.md) | 普通弹与冰锥、失温、无豆强化、霜镜双生、最远换位、冰霜表现、镜湖双形态的攻击和终结、V209 霜镜双生与换位、V211 双生命中与换位回响、V212 细羽弹与冰道范围、V215 双生冰羽与真实事件、V216 橙色品质和装扮隔离、V218 冬日冰锥与普通羽弹分流、V220 永夜白昼前三发普通攻击 | 14 / 28 |
| [火焰豌豆射手与烈阳禁环](specs/plant-firepea/spec.md) | 蓄力与取消、三档弹道、后坐与压制、烈阳禁环、同弹唯一结算、外观和信息边界、流光折返与余焰、烈阳禁环中的快速位移、三折冲刺与火星残迹、短距离撞墙喷流、三档借墙的变速与补偿、V200 反弹的分段时序、V201 压墙与实弹同步、V202 三档彗星折返、V203 三折弹射与实际行程、V204 火焰射手的命中辨识、V206 三档火焰、墙面余焰与穿圈、V208 普通火种与三次借墙、V210 满蓄借墙的节奏与落点、V213 普通火焰与命中边界、V214 普通形态的头部和嘴根、V216 紫色品质与三次出墙声、V217 墙面、烈阳禁环和弹着点的焦痕、V219 撞墙回弹、贯穿和火圈绽放的声音、V221 蓄满、三次弹射与贯穿的声音、V222 B 版蓄力与弹射的声音衔接 | 26 / 48 |

### 五株保留原型

| 规格 | 关注点 | 要求 / 场景 |
| --- | --- | ---: |
| [小喷菇的保留原型](specs/plant-puff/spec.md) | 身份和短程射击、孢子引爆 | 2 / 2 |
| [卷心菜投手的保留原型](specs/plant-cabbage/spec.md) | 抛投、落空补击 | 2 / 2 |
| [回旋镖射手的保留原型](specs/plant-bloomerang/spec.md) | 投掷与回收、接住格挡 | 2 / 2 |
| [玉米投手的保留原型](specs/plant-corn/spec.md) | 发射循环、黄油限制 | 2 / 2 |
| [菜问的保留原型](specs/plant-boxer/spec.md) | 五拳判定、蓄势与突进 | 2 / 2 |

### 对局流程与共享战斗机制

| 规格 | 关注点 | 要求 / 场景 |
| --- | --- | ---: |
| [报名、配对、开球与退场](specs/match-session/spec.md) | 报名与互斥、场次状态、同时开球、继续与退出 | 4 / 4 |
| [组队、公共卡与补卡](specs/match-draft/spec.md) | 组队、公共卡、补卡、选卡时钟 | 4 / 5 |
| [阳光、部署、继承与整场胜负](specs/round-economy/spec.md) | 付款、胜方继承、收入与溢出、轮胜与冠军、平局与统计 | 5 / 5 |
| [运动、碰撞、伤害与小局结算](specs/arena-combat/spec.md) | 时间与空间、边界与脱困、本体碰撞、命中与记分、小局终止 | 5 / 5 |
| [战斗资源、限制状态与解除](specs/battle-items/spec.md) | 资源边界、减速分组、麻痹、冰封与钻头、护体和强制位移、持续伤与减免 | 5 / 5 |
| [能量豆与无豆分支](specs/energy-bean/spec.md) | 锁定携带状态、八种大招、无豆分支 | 3 / 4 |
| [瞄准、开火、转向与快捷键](specs/player-controls/spec.md) | 开球与瞄准、射击模式、转向、专属输入 | 4 / 4 |
| [人机练习、难度与决策](specs/bot-battle/spec.md) | 模式和难度、经济决策、可见信息、射手决策、其他四株 | 5 / 5 |
| [旁观与场次隔离](specs/spectator/spec.md) | 旁观范围、可公开数据、回收 | 3 / 3 |

### 背包与成长

| 规格 | 关注点 | 要求 / 场景 |
| --- | --- | ---: |
| [背包、图鉴与拥有记录](specs/plant-inventory/spec.md) | 背包入口、档案来源、搭配保存、测试试战、V216 背包卡片与详情的品质一致 | 5 / 6 |
| [经验、阶级与品质](specs/plant-progression/spec.md) | 经验与阶级、奖励与携带、植物品质、V216 寒冰与火焰品质互换 | 3 / 4 |
| [外观、形态与特效开关](specs/plant-skins/spec.md) | 可穿戴目录、形态选择、阶级与皮肤特效、实战一致性、永夜白昼的羽饰与霜面、V207 镜湖材质与专属开关、V209 天鹅的光影轮廓、V211 羽光与水面留白、V212 永夜白昼的羽片、霜纹与水光、V215 昼夜姿态与水面倒影、V218 冰晶羽饰和镜湖剪影、V220 普通冰棱与冰珠 | 12 / 18 |

### 花园与场地

| 规格 | 关注点 | 要求 / 场景 |
| --- | --- | ---: |
| [宅邸、交通与花印](specs/garden-exploration/spec.md) | 室内外通行、路径和交通、花印收集、环境陈设 | 4 / 5 |
| [庭院布置、赛场尺寸与标识](specs/garden-court-visuals/spec.md) | 十座赛场、坐标映射、报名台和标识 | 3 / 4 |

### 模型、特效、声音和版本入口

| 规格 | 关注点 | 要求 / 场景 |
| --- | --- | ---: |
| [植物造型、动作与模型降级](specs/plant-motion/spec.md) | 模型识别、位移与局部动作、攻击时钟、模型降级与恢复、火焰射手蓄放动作、火焰射手的焰冠与蓄力表情、焰冠流动与后坐惯性、飞行期间的焰冠细节、V200 满蓄的发射和回弹、V201 火焰的表皮和惯性、V202 火焰吸气和回弹、V203 鼓腮、蓄满与火焰惯性、V206 火焰豌豆的火冠与受力动作、永夜白昼的姿态与蓄势、V208 火焰豌豆的眉眼与焰冠、V209 昼夜双生姿态、V210 火焰豌豆的茎长与发射动作、V211 昼夜呼吸与联动反冲、V212 滑行、转身与收羽的先后、V213 焰冠分层与蓄力收束、V214 鼓腮到开口的过渡、V215 双生的跟随与惯性、V218 双生蓄势与反作用 | 23 / 33 |
| [弹道、命中、血条与反馈](specs/combat-visual-feedback/spec.md) | 弹道与危险区、血量与技能面板、区分命中、镜头与触觉、火焰借墙和受击反馈、六芒火环的点燃与贯穿、火焰射手的分段震动、火焰直击的受力与爆燃、V200 折返和背面爆燃、V201 弹射接触与贯穿、V202 流火与定向冲击、V203 白热焰心与折返流光、镜湖连击的受击与镜头、V208 火焰直击与擦圈的区别、V209 冰锥与双生冲击、V210 彗星、离墙冲击和受击、V211 寒冰直击、协击与镜头反馈、V212 纤细羽轴与断续冰纹、V213 彗星的热芯与离墙火痕、V214 彗星亮芯与沿墙展开的火焰、V215 羽片体积与原版冰道细节、V217 地面裂纹的冷却与显示优先级、V218 冰锥棱面与羽饰、V220 普通弹的飞行与命中 | 24 / 41 |
| [战斗声音、混音与听众](specs/combat-audio/spec.md) | 加载与回退、触发和听众、防止重复播放、混音避让、火焰蓄放与借墙分层、V192 火焰撞击与爆燃同步、火焰射手的撞击与喷射声、V199 火焰射手的炮响和重击、火焰弹的连续破风、V200 重击与离墙弹射分轨、V201 连续蓄力和攻击音、V202 火焰射手的聚能和焚烧声、V203 吸气、离墙和吞没分层、V204 火焰弹出与直击的对比、V206 火焰豌豆的原速蓄力与近墙避让、V207 镜湖独立音源与声部优先级、V208 火焰豌豆分段重音、V209 恢复 V206 寒冰音色、V210 火焰、弹射和爆燃的分层、V211 以 V206 为底的昼夜应答、V212 水光与旧音色的同步、V213 火焰豌豆的蓄放与弹射声、V214 取自两段录像的火焰音效、V215 完整采用 V206 寒冰声音、V216 火焰撞墙与弹出分开混音、V219 火焰碰撞定位、分层与回退、V221 火焰的持续声与贯穿混音、V222 B 版分事件混音和弹道归属 | 28 / 51 |
| [入场、终结、胜利与跳过](specs/match-presentation/spec.md) | 入场、跳过与同意、终结资格与节奏、收尾动作、V202 火焰吞没终结、V203 地火蔓延和吞没、V204 火焰吞没的终结声、V206 受击与烈阳终结、V207 天鹅破晓与镜湖葬月、V208 烈焰收拢与翻卷、V209 霜尽天明与镜湖葬月、V210 火焰吞没的收束、V211 双生交接与原地终结、V212 双生弧光与前后层次、V213 火焰吞没与贴地火浪、V214 贯穿和终结声音的区分、V215 晨光和月影交错、V218 镜湖冲击与回落 | 18 / 33 |
| [画质、操作辅助与减弱动态效果](specs/display-settings/spec.md) | 本机配置、闪光与精简、模型与操作 | 3 / 3 |
| [主场、练习、展示与背包入口](specs/studio-previews/spec.md) | 主场和练习、背包、展示、版本核对、V188 双形态演示入口、V189 火焰移动演示、V192 火焰射手场景回归、V193 反弹与动作回归、V194 彗星与爆燃回归、V195 彗星飞行反馈验收、V196 变速与音画反馈验收、V197 后坐与冲刺验收、V198 发射和连贯受击验收、V199 火焰射手攻击声音验收、V200 反弹音画验收、V201 四入口检查、V202 火焰吞没回归、V203 火焰射手演出复验、V204 火焰弹声音对照、V205 火焰射手蓄力与后坐验证、V206 火焰豌豆普通形态交付、V207 镜湖双形态交付、V208 火焰豌豆普通形态复验、V209 四场景与声音入口、V210 四个入口与音效复核、V211 四场景与双形态验证、V212 四场景和动作复查、V213 游玩与声音安装、V214 本机 V214 与离线回放、V215 双生展示及旧版对照、V216 保留寒冰展示并切换本地火焰声库、V217 火焰焦痕回放和游玩入口、V218 冰锥与终结的版本复查、V219 本机火焰声库与等响度复核、V220 普通攻击对照和四个入口、V221 火焰声库、长按与回弹对照、V222 B 版声库和本机回放 | 37 / 52 |

## 更新和回查

每次更新遵循 [AGENTS.md 的游戏更新与 OpenSpec 同步要求](../AGENTS.md)。修改运行行为时同步更新受影响的正式页、这里的速查表与页数、验证对照及版本沿革。保留历史原文、未完成项和归档快照。

| 版本 | 变更记录 | 复核依据 |
| --- | --- | --- |
| V222 | [火焰豌豆 B 版](../V222-firepea.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v222.log) · [试听对照](../FirePea-Compare-V222.wav) · [有声预览](../FirePea-V222.mp4) |
| V221 | [火焰蓄力、回弹与贯穿](../V221-firepea.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v221.log) · [三版回弹](../FirePea-Bounce-V221.wav) · [有声预览](../FirePea-V221.mp4) |
| V220 | [永夜白昼的前三发普通弹](../V220-frost.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v220.log) · [同机位对比](../Winter-Compare-V220.png) · [慢放](../Winter-Shot-V220.mp4) |
| V219 | [火焰豌豆的回弹与爆燃](../V219-firepea.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v219.log) · [等响度试听](../FirePea-Compare-V219.wav) · [有声预览](../FirePea-V219.mp4) |
| V218 | [永夜白昼的冰锥和终结](../V218-frost.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v218.log) · [冰锥对照](../Winter-Compare-V218.png) |
| V217 | [火焰豌豆的焦痕与裂纹](../V217-firepea.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v217.log) · [近景](../FirePea-Scars-V217.png) · [有声预览](../FirePea-V217.mp4) |
| V216 | [火焰弹射与品质调整](../V216-firepea.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v216.log) · [等响度试听](../FirePea-Compare-V216.wav) |
| V215 | [寒冰射手的双生与镜湖](../V215-frost.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v215.log) · [大招与终结](../Winter-Lake-V215.mp4) |
| V214 | [火焰豌豆的模型与实录音效](../V214-firepea.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v214.log) · [有声预览](../FirePea-Showcase-V214.mp4) |
| V213 | [火焰豌豆的火焰和声音](../V213-firepea.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v213.log) · [有声预览](../FirePea-Showcase-V213.mp4) |
| V212 | [永夜白昼的羽弹与弧光](../V212-frost.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v212.log) · [动作检查](../work/Frost212/geometry.log) |
| V211 | [永夜白昼的双生互动](../V211-frost.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v211.log) · [Studio](../studio-winter-summary.v211.log) |
| V210 | [火焰豌豆的蓄放与三次借墙](../V210-firepea.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v210.log) · [Studio](../studio-solar-summary.v210.log) |
| V209 | [霜尽天明与镜湖葬月](../V209-frost.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v209.log) · [Studio](../studio-winter-summary.v209.log) |
| V208 | [焰冠、三折与直击重音](../V208-firepea.md) | [验证范围](VERIFICATION.md) · [脚本](../release.v208.log) · [Studio](../studio-solar-summary.v208.log) |
| V207 | [天鹅破晓与镜湖葬月](../V207-frost.md) | [场景复核](VERIFICATION.md) · [脚本](../release.v207.log) · [Studio](../studio-winter-summary.v207.log) |
| V206 | [普通形态重制](../V206-firepea.md) | [验证范围](VERIFICATION.md) · [回归](../release.v206.log) |
| V205 | [蓄力增伤与后坐](../V205-firepea.md) | [验证范围](VERIFICATION.md) · [Studio](../studio-solar-summary.v205.log) · [对局](../V205-firepea-balance.csv) · [回归](../release.v205.log) |
| V204 | [弹射与贯穿音效](../V204-firepea.md) | [验证范围](VERIFICATION.md) · [Studio](../studio-solar-summary.v204.log) · [声画](../sync.v204.log) · [音源](../audio.v204.log) · [回归](../release.v204.log) |
| V203 | [聚火、折返与焚尽](../V203-firepea.md) | [验证范围](VERIFICATION.md) · [Studio](../studio-solar-summary.v203.log) · [动作](../sync.v203.log) · [音源](../audio.v203.log) · [回归](../release.v203.log) |
| V202 | [蓄力、弹射与火焰吞没](../V202-firepea.md) | [验证范围](VERIFICATION.md) · [Studio](../studio-solar-summary.v202.log) · [动作](../sync.v202.log) · [音源](../audio.v202.log) · [回归](../release.v202.log) |
| V201 | [满蓄头部与攻击反馈](../V201-firepea.md) | [验证范围](VERIFICATION.md) · [修复后 Studio 测试](../work/FirePea201/head-fix/studio.log) · [动作](../sync.v201.log) · [音源](../audio.v201.log) · [回归](../release.v201.log) |
| V200 | [三折弹射和贯穿](../V200-firepea.md) | [验证对照](VERIFICATION.md) · [Studio](../studio-solar-summary.v200.log) · [音画](../sync.v200.log) · [音源](../audio.v200.log) · [回归](../release.v200.log) |
| V199 | [炮响和重击](../V199-firepea.md) | [验证对照](VERIFICATION.md) · [Studio](../studio-solar-summary.v199.log) · [整发](../sync.v199.log) · [音源](../audio.v199.log) · [回归](../release.v199.log) |
| V198 | [焰冠、彗星与直击](../V198-firepea.md) | [验证对照](VERIFICATION.md) · [Studio](../studio-solar-summary.v198.log) · [音画回放](../sync.v198.log) · [声音](../audio.v198.log) · [回归](../release.v198.log) |
| V197 | [后坐与离墙猛冲](../V197-firepea.md) | [验证对照](VERIFICATION.md) · [Studio](../studio-solar-summary.v197.log) · [变速测试](../work/FirePea197/tests/solar-surge-v197.txt) · [回放](../sync.v197.log) · [声音](../audio.v197.log) · [回归](../release.v197.log) |
| V196 | [三档反弹与冲击](../V196-firepea.md) | [验证对照](VERIFICATION.md) · [Studio](../studio-solar-summary.v196.log) · [变速测试](../work/FirePea196/tests/solar-surge-v196.txt) · [回放](../sync.v196.log) · [声音](../audio.v196.log) · [回归](../release.v196.log) |
| V195 | [反弹、破风与受击爆燃](../V195-firepea.md) | [验证对照](VERIFICATION.md) · [Studio](../studio-solar-summary.v195.log) · [同步](../sync.v195.log) · [音效](../audio.v195.log) · [回归](../release.v195.log) |
| V194 | [三档彗星与爆燃](../V194-firepea.md) | [验证对照](VERIFICATION.md) · [Studio](../studio-solar-summary.v194.log) · [同步](../sync.v194.log) · [音效](../audio.v194.log) · [回归](../release.v194.log) |
| V193 | [火焰射手与三折冲击](../V193-firepea.md) | [验证对照](VERIFICATION.md) · [Studio](../studio-solar-summary.v193.log) · [同步](../sync.v193.log) · [音效](../audio.v193.log) · [回归](../release.v193.log) |
| V192 | [火圈位移修复与重击](../V192-firepea.md) | [验证对照](VERIFICATION.md) · [Studio](../studio-solar-summary.v192.log) · [同步](../sync.v192.log) · [音效](../audio.v192.log) · [回归](../release.v192.log) |
| V191 | [六芒火环、焰冠与命中](../V191-firepea.md) | [验证对照](VERIFICATION.md) · [Studio](../studio-solar-summary.v191.log) · [同步](../sync.v191.log) · [音效](../audio.v191.log) · [回归](../release.v191.log) |
| V190 | [分叉火冠、流光与音效](../V190-firepea.md) | [验证对照](VERIFICATION.md) · [回放](../sync.v190.log) · [网格](../model.v190.log) · [短音](../audio.v190.log) · [回归](../release.v190.log) |
| V189 | [火焰射手移动与流光](../V189-firepea.md) | [验证对照](VERIFICATION.md) · [轨迹](../movement.v189.log) · [Studio 记录](../studio-solar-summary.v189.log) · [回归](../release.v189.log) |
| V188 | [永夜白昼羽饰与双形态终结](../V188-frost.md) | [验证对照](VERIFICATION.md) · [Studio 记录](../studio-frost-summary.v188.log) · [时序检查](../sync.v188.log) |
| V187 | [建立正式基准](changes/archive/2026-12-28-document-v187-baseline/proposal.md) · [整理原则](changes/archive/2026-12-28-document-v187-baseline/design.md) · [完成清单](changes/archive/2026-12-28-document-v187-baseline/tasks.md) | [验证对照](VERIFICATION.md) · [版本说明](../V187-firepea.md) |

两批早期变更保留原状态。遇到相同能力名，查当前行为以本索引链接的正式页为准，查历史意图以对应版本原文为准。
