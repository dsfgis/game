# 版本验证对照

[正式规格索引](README.md) · [版本沿革](HISTORY.md) · [V187 原版验收说明](../V187-firepea.md)

## V222 火焰豌豆 B 版自然连贯音效

[版本说明](../V222-firepea.md) · [试听对照](../FirePea-Compare-V222.wav) · [游玩预览](../FirePea-V222.mp4)

- [脚本回归](../release.v222.log)通过 62 项。四个场景与 V221 的脚本对照仅有 CourtAudio 和 FirePeaFX 变化。覆盖两发子弹交错、近墙、弹射取消、双方和旁观者、兼容声音以及其它植物。另有[弹道归属](../work/FirePea222/checks/solar-contact-v222.txt)和[入口安装测试](../work/FirePea222/launcher.log)。
- 本机 Studio 的[声音](../work/FirePea222/shipped/sound.log)、[固定路线](../work/FirePea222/studio-report.log)和[练习场](../work/FirePea222/shipped/practice.log)均通过。29 个录音可加载，19 个兼容冲击音已核对。满蓄用同一声源跨过循环，检查松手、取消和转旁观的回收。
- [路线对照](../work/FirePea222/capture-check.log)核对 366 帧、43 次声音事件和 115 个飞行采样。[混音测量](../work/FirePea222/timing.log)使用这些触发重新混合独立录音。延长满蓄与 B 版试听均为 −24.0 LUFS，重混真峰值 −3.9 dBTP。普通路线的三次回弹以 22 毫秒窗口测量，依次为 −19.25、−16.75、−16.43 dBFS，贯穿第二次冲击为 −11.30 dBFS。
- [正式规格检查](../work/FirePea222/validate.log)共 57 项通过。旧版增量包含已同步条目的提示，未在本次修改旧归档。手机、线上多人和设备实际扬声器听感尚未验证。未发布游戏。

## V221 火焰豌豆的蓄力、三次回弹与贯穿

[四份场景及摘要](../V221-firepea.md) · [蓄力对比](../FirePea-Pressure-V221.wav) · [三版回弹](../FirePea-Bounce-V221.wav) · [连招对比](../FirePea-Compare-V221.wav) · [有声预览](../FirePea-V221.mp4)

| 核验 | 结果 | 证据 |
| --- | --- | --- |
| 寒冰射手交付 | 核对 V220「永夜白昼」的四份场景和对应 Studio 副本、61 项回归和交付记录。V221 保留 FrostFX 和 GardenSkin。复跑 32 组输入，736 次寒冰播放请求与 V219 的原记录相同 | [基准](../work/FirePea221/frost-baseline.log) · [交付检查](../work/Frost220/doc-check.log) · [形态、镜湖与声音](../work/FirePea221/winter.log) |
| 构建与玩法 | 比对四份场景中的各 76 个脚本，运行时只改 FirePeaFX 与 CourtAudio。62 项回归通过。带豆和无豆共 24 组对战，21,600 步与 V220 相符 | [脚本](../test-v221.ps1) · [回归](../release.v221.log) · [对战](../work/FirePea221/duels.log) |
| 素材 | 从五段用户视频剪取火焰、气流、冲击与碎屑，结合 V216 和 V219 音效重剪 24 个，沿用 5 个。用原片重新计算并逐文件比对 | [剪辑记录](../work/FirePea221/edits.csv) · [生成核对](../work/FirePea221/sound-files.log) · [文件摘要](../work/FirePea221/bank.json) |
| 安装及本机 Studio | 新目录的 29 个文件已安装并实际起播。检查 19 个兼容声音、10 个定位声源、近墙截短、取消和回收。同一个满蓄声源跨过 3.22 秒循环点。另测过选角、背包、开局、蓄力、松手、大招和自动模式 | [安装](../work/FirePea221/install.log) · [新旧版启动](../work/FirePea221/launcher.log) · [声音](../work/FirePea221/shipped/sound.log) · [游玩](../work/FirePea221/shipped/practice.log) |
| 连续接触 | 直击与快速贯穿、同次事件重复到达、格挡、擦圈、弹道结束、近墙及专属录音缺失均覆盖。缺失时恢复普通直击的强度 | [混音](../work/FirePea221/checks/solar-mix-v216.txt) · [接触与听众](../work/FirePea221/checks/solar-contact-v221.txt) |
| 固定回放 | 366 帧中的 43 次播放及 115 次飞行参数与独立回放一致。撞墙、绽放和贯穿焦痕正常。三种视角共 1,098 个对战采样，完整画质下 1 帧达到原有的 535 件显示上限 | [对照](../work/FirePea221/capture-check.log) · [镜头](../work/FirePea221/studio-report.log) · [焦痕](../work/FirePea221/marks.log) |
| 试听指标 | 按 20 毫秒窗口、2 毫秒步长测量，三次回弹重音各与 V216 相差 2 毫秒。贯穿 30 毫秒峰值比第三弹高 4.24 分贝。三圈间低于 −46 dBFS 的 5 毫秒窗口合计从 105 毫秒降到 0 | [复验脚本](../review-solar-v221.ps1) · [时序](../work/FirePea221/timing.log) · [电平](../work/FirePea221/levels.log) |
| 规格 | 34 份正式规格，279 条要求，426 个验收场景。严格校验共 57 项通过 | [日志](../work/FirePea221/validate.log) |

预览沿用 V217 同路线无声画面，按 V221 本机 Studio 事件离线配音。蓄力对比单独延长满蓄 4.1 秒以试听完整循环。录音为单声道，未验证手机扬声器、线上多人时延或耳机定位。未向 Roblox 发布游戏或上传音效。

## V220 寒冰射手「永夜白昼」前三发普通攻击

[版本及四份场景](../V220-frost.md) · [V219 与 V220 对照](../Winter-Compare-V220.png) · [低阶、五阶和第四发](../Winter-Volley-V220.png) · [命中分镜](../Winter-Shot-V220.png) · [慢放](../Winter-Shot-V220.mp4)

| 核验 | 结果 | 依据 |
| --- | --- | --- |
| 版本边界 | 核对 V206、V219 原场景和 V220 四份本地文件。V219 每个入口的 76 份脚本中只更新 FrostFX 与 GardenSkin。保留原版声音、大招、换位、终结和战斗判定 | [构建](../rebuild-winter-v220.ps1) · [核对脚本](../winter-docs-v220.cjs) |
| 晶面和材质 | 旧版普通攻击使用的 15 个独立模型与 V206 的顶点、颜色、法线和三角面相符。原有 72 个共享模型与 V219 一致，角色光效在背包内单独对照 | [离线检查](../winter-offline-v220.cjs) · [模型与效果记录](../work/Frost220/geometry.log) |
| 飞行和穿透 | 前三发对照 V206，第四发对照 V219，各 216 组。另对照穿透 48 组、背包 80 组和冰道 112 组。覆盖两形态、两个阶级分支、两种显示设置、本体和两种分身 | [采样方法](../winter-geometry-v220.spec.lua) · [逐项记录](../work/Frost220/geometry.log) |
| 直接命中 | 出膛 128 组，直击、格挡和跟射各 224 组。16 组撞墙检查确认两种弹体均保留事件，只有第四发绘制落点碎晶 | [记录](../work/Frost220/geometry.log) |
| 对局与场景 | 同输入完成 24 组对局，累计 21,600 个模拟步。Studio 主场检查前三发和第四发顺序、双形态、原生、旁观、镜像和减弱动态 | [对局比对](../work/Frost220/parity.log) · [主场](../work/Frost220/verified/lake.log) |
| 其他入口 | 练习场测试瞄准、松手与换位，展示场测试切换形态、阶级、分身和终结，背包场复查启动、切页、卡片与退出 | [练习](../work/Frost220/verified/practice.log) · [展示](../work/Frost220/verified/stage.log) · [背包](../work/Frost220/verified/bag.log) |
| 音效 | 本机 149 个声音资源全部加载并试播。寒冰模块 31 处播放调用与 V206 一致。以相同事件、时间、配置和听众比较 V219 与 V220，32 组输入的 736 次播放请求相符 | [本机声库](../work/Frost220/sound.log) · [同输入比对](../work/Frost220/geometry.log) |
| 预览 | 按 Studio 两种形态的普通攻击采样离线绘制，48 帧，12 帧每秒，4 秒静音慢放，完整解码 | [绘制记录](../work/Frost220/render.log) · [解码记录](../work/Frost220/media.log) |
| 脚本回归 | 61 项通过，含寒冰攻击、分身、声音、火焰豌豆、背包与其他植物 | [复验脚本](../test-v220.ps1) · [全部结果](../release.v220.log) |
| 规格 | 同步 4 页。现有 34 份正式规格、276 条要求、418 个验收场景。严格校验通过 57 项 | [严格校验](../work/Frost220/strict.log) |

两次独立运行 Studio 的分身命中时刻存在差异，声音对照使用固定输入的播放请求。慢放不作为声音或设备帧率的依据。本次未测试移动真机和线上多人网络，未发布游戏或上传音效。

## V219 火焰豌豆的回弹、贯穿与烈阳禁环

[版本及场景摘要](../V219-firepea.md) · [等响度试听](../FirePea-Compare-V219.wav) · [有声预览](../FirePea-V219.mp4)

| 核验 | 结果 | 证据 |
| --- | --- | --- |
| 构建与对战 | 以 V218 为基准，运行时仅更改 FirePeaFX 与 CourtAudio。四个场景核对内嵌源文件和上一版摘要，61 项检查通过 | [脚本](../test-v219.ps1) · [结果](../release.v219.log) |
| 取样与安装 | 29 个文件中有 13 个使用原片剪辑。新旧版分目录，检查重复安装和同名异内容保护 | [剪辑表](../work/FirePea219/edits.csv) · [声库](../work/FirePea219/sound-files.log) · [启动](../work/FirePea219/launcher.log) · [本机](../work/FirePea219/install.log) |
| 事件与听众 | 覆盖近墙、远墙、取消、擦圈后直击、格挡、末次撞墙、普通重击和贯穿，分别检查发射方、受击方和观战 | [事件](../work/FirePea219/checks/solar-contact-v219.txt) · [原弹射回归](../work/FirePea219/checks/solar-mix-v216.txt) |
| 本机 Studio | 游玩副本实际加载并启动 29 个音效，另测 19 个兼容音、8 个位置声源、三次绽放、去重和回收。验证选角、背包、开局、蓄放、开大与自动模式 | [声音](../work/FirePea219/shipped/sound.log) · [游玩](../work/FirePea219/shipped/practice.log) |
| 镜头与焦痕 | Studio 三组视角包含 1,098 个对战采样。固定路线的 366 帧中，六次撞墙、三次火圈及普通命中和贯穿焦痕均有记录，1 帧到达 535 件显示上限 | [回放](../work/FirePea219/studio-report.log) · [焦痕](../work/FirePea219/marks.log) |
| 时序与力度 | 对照 V217 同路线，366 帧的时刻和血量、115 次飞行音参数、43 次声音触发的时刻、通道与起播偏移一致。独立回放核对 V219 音色、增益和音高。三次反弹后的最响 20 毫秒窗口与 V216 对齐，贯穿的 30 毫秒峰值比第三弹高 4.69 分贝 | [事件对照](../work/FirePea219/capture-check.log) · [时序](../work/FirePea219/timing.log) · [力度](../work/FirePea219/levels.log) |
| 规格 | 34 份正式规格，272 条要求，410 个验收场景。严格校验 57 项通过 | [严格校验](../work/FirePea219/validate.log) |

试听用固定路线的单声道离线混音。预览沿用 V217 的同路线无声画面并配上按 V219 事件重混的声音。未验证手机扬声器、线上多人同步、耳机方位感或其他电脑的声音资源。此次未发布游戏或上传音频。

## V218 寒冰射手「永夜白昼」的冰锥与终结

[四份场景与摘要](../V218-frost.md) · [同机位对照](../Winter-Compare-V218.png) · [飞行分镜](../Winter-Spike-V218.png) · [终结分镜](../Winter-Lake-V218.png) · [有声预览](../Winter-Lake-V218.mp4)

| 核验 | 结果 | 证据 |
| --- | --- | --- |
| 构建及回归 | 从核验过的 V217 四份场景重新构建。只更新 FrostFX 与 WinterLake，保留火焰豌豆焦痕及原混音。60 项检查通过 | [检查脚本](../test-v218.ps1) · [结果](../release.v218.log) |
| 对战一致性 | V217 与 V218 在相同输入下完成 24 组对局，共 21,600 个模拟步，战斗状态一致 | [对局记录](../work/Frost218/parity.log) |
| 冰锥、羽片及终结 | 排除新增羽饰后，两形态低阶短矛、五阶冰锥、侧刃、尾流和穿出冰芯与 V211 的抽样一致。普通羽弹与 V217 一致。12 组终结覆盖镜像数、两个朝向与减弱动态，结束后回收特效 | [几何与动作](../work/Frost218/geometry.log) |
| 本机 Studio 主场 | 两种画幅，白昼和永夜分别覆盖零、单、双镜像、旁观、精简、减弱动态与原生外观。另以对战机位复查两种形态的飞行 | [主场](../work/Frost218/verified/lake.log) · [对战机位](../work/Frost218/verified/combat.log) |
| 其他本机场景 | 展示场检查形态、阶级和终结，练习场检查选角、瞄准与松手，背包场检查卡片、详情和退出 | [展示场](../work/Frost218/verified/stage.log) · [练习场](../work/Frost218/verified/practice.log) · [背包场](../work/Frost218/verified/bag.log) |
| 冰道及声音 | 冰道保留 V211 内部效果，去掉外侧矩形。V206 的 31 处播放调用、技能与终结声轨核对通过。白昼 208 条、永夜 209 条播放记录与 V215 一致 | [源版本比对](../work/Frost218/origin.log) · [声音记录](../work/Frost218/audio.log) |
| 短片 | 使用 Studio 对战采样、终结三维姿态与实机声音事件离线合成，238 帧完整解码 | [媒体检查](../work/Frost218/media.log) |

本版仅在本机 Studio 和离线环境复核。未进行移动真机、线上联机测试或线上发布。

## V217 火焰豌豆的焦痕与裂纹

[版本与场景摘要](../V217-firepea.md) · [三处近景](../FirePea-Scars-V217.png) · [有声回放](../FirePea-V217.mp4)

| 核验 | 结果与范围 | 记录 |
| --- | --- | --- |
| 交付 | 四份 V216 摘要一致。四份 V217 各 76 个脚本，仅 FirePeaFX 与 GardenFX 内容改变。60 项回归通过。 | [脚本](../test-v217.ps1) · [记录](../release.v217.log) |
| 位置和冷却 | 专项覆盖四面墙、四个角、贴角直击、三档命中、移动后不拖动焦痕、贯穿、重复事件、溅射和 18 次密集触发。修复了墙角焦底被裁掉和单测没有场地池时报错。 | [用例](../solar-scars-v217.spec.lua) · [专项](../work/FirePea217/scars.log) · [镜头](../work/FirePea217/checks/solar-camera-v210.txt) |
| Studio | 完整、精简减弱和旁观三组共 1,098 帧，最终剩余血量均为 402.4。部件峰值分别为 535、197、206。完整视角有一帧达到场地上限，余量不足会截去低优先级细节。 | [采集](../studio-bench-v217.spec.luau) · [摘要](../work/FirePea217/studio-report.log) · [焦痕帧](../work/FirePea217/scar-frames.log) |
| 启动方式 | Studio 游玩版服务器确认选角、蓄力、松开、三连发和自动攻击。新旧入口与已装声音包核对通过。 | [游玩](../work/FirePea217/shipped/practice.log) · [入口](../work/FirePea217/launcher.log) |
| 声音与玩法 | 对照 V216 固定路线的 366 帧血量、115 条飞行声及 43 个触发。另验近墙等 15 组声音分支。 | [对比](../work/FirePea217/capture-check.log) · [声音时序](../work/FirePea217/sound-review.log) · [分支](../work/FirePea217/checks/solar-mix-v216.txt) |
| 规格 | 34 份正式规格，共 263 条要求和 393 个验收场景。严格校验 56 项通过。 | [校验日志](../work/FirePea217/validate.log) |

[预览脚本](../review-solar-v217.ps1)使用 Studio 记录的变换和声音事件，在本地离线渲染和混音。视频完成 [366 帧解码](../work/FirePea217/decode.log)。本次没有重做声音、五阶或平衡，没有发布到线上。未测试手机真机、线上多人网络或实际扬声器听感。

## V216 火焰弹射与品质调整

[版本说明与四份场景](../V216-firepea.md) · [等响度试听](../FirePea-Compare-V216.wav) · [12 秒有声预览](../FirePea-V216.mp4)

| 核验 | 结果与范围 | 记录 |
| --- | --- | --- |
| 场景和回归 | V215 四份文件的摘要均未变。正式场景只切换 PlantBook 的两项品质和 CourtAudio 的本机火焰目录。四份各 76 个脚本，共 58 项检查通过。 | [核验脚本](../test-v216.ps1) · [回归](../release.v216.log) |
| 背包 | Studio 在卡片和详情中都核对了寒冰橙色 B75518、火焰紫色 8045AD。棱彩皮肤和经验未变。 | [界面记录](../work/FirePea216/shipped/bag.log) · [目录](../work/FirePea216/tests/backpack.txt) |
| 实际操作 | Studio 通过选角、开局、蓄力、松开、三连发和自动攻击。寒冰展示独立复测通过昼夜形态、三株同屏和镜湖终结到胜利。 | [游玩](../work/FirePea216/shipped/practice.log) · [寒冰展示](../work/FirePea216/shipped/stage.log) |
| 声音文件 | 21 个重混、4 个保留，25 个均可重复构建并与本机安装目录匹配。默认入口与 V215、V206 及安装冲突保护通过。 | [剪辑](../work/FirePea216/edits.csv) · [核对](../work/FirePea216/audio-check.log) · [安装](../work/FirePea216/audio-install-check.log) · [旧入口](../work/FirePea216/launcher.log) |
| 回放与渲染 | Studio 编辑模式独立渲染 1,098 个战斗样本及两组终结。固定路线的 366 帧位置、血量与原记录一致。43 个音效触发和 115 次飞行声变化与旧路线一致。 | [直接渲染](../work/FirePea216/studio-report.log) · [事件核对](../work/FirePea216/capture-check.log) |
| 强弱与时序 | 两段试听均为 −22 LUFS。第三次弹出的重音从触墙后 181 毫秒移至 123 毫秒，贯穿比第三跳强 3.56 分贝。15 组近墙、直击与双方同时射击检查通过。 | [电平](../work/FirePea216/levels.log) · [时序](../work/FirePea216/timing.log) · [分支](../work/FirePea216/mix-check.log) |
| 客户端复测 | 25 个声音均可在本机 Play 中启动。15 种缺失资源回退、三次短段偏移与即时取消、独立飞行声、满蓄和取消均通过。 | [复测](../work/FirePea216/shipped/sound.log) |
| 文档 | 6 份正式规格已同步，共 34 份、260 项要求和 387 个场景。56 项严格校验通过。 | [变更](changes/mix-v216-firepea/proposal.md) · [校验](../work/FirePea216/validate.log) |

综合 Play 测试未返回完整客户端结果，改用独立渲染、声音、游玩、背包和展示测试。并行运行时一次[声音测试](../work/FirePea216/sound-concurrent.log)未在 126 毫秒后确认已删除对象，一次[寒冰展示](../work/FirePea216/stage-concurrent.log)在终结前停止记录。串行声音复测保留 126 毫秒要求，记录到 18 毫秒静音、44 毫秒删除。展示复测延长外部等待，未调整胜利时点及游戏逻辑。高负载下的清理时间还需关注。有声预览复用 V214 固定路线画面与 V216 实测事件，声音离线混合。未验证手机真机或线上多人。

## V215 寒冰射手「永夜白昼」

[版本与场景摘要](../V215-frost.md) · [羽弹冰道对比](../Winter-Compare-V215.png) · [双生预览](../Winter-Lake-V215.mp4)

| 核验 | 结果和边界 | 证据 |
| --- | --- | --- |
| 四个场景 | 58 项通过，包括四份构建的脚本和 V214 摘要。每份 76 个脚本。24 组同输入对照共 21,600 个模拟步，含带豆和无豆。 | [结果](../release.v215.log) · [对照](../work/Frost215/parity.log) |
| 羽弹和冰道 | 核对两种形态的普通弹和冰锥尺寸、主分身、低阶、穿透、七种冰道长度与消失。路径代码与 V211 仅差外框和直边。 | [几何采样](../work/Frost215/geometry.log) · [历史源码核验](../work/Frost215/origin.log) |
| 本机演出 | Studio Play 分别检查双镜像、减弱动态下的单镜像、旁观零镜像、关闭特效。两种镜头宽高比为 1.6 和 0.5625。第一镜活动段沿视线移动约 2.76 和 2.74，双弧的纵深约为 −3.48 至 +3.67。普通画质投影和半透明曲面使用已有特效预算。 | [开镜和镜湖](../work/Frost215/review/lake.log) · [另一个机位](../work/Frost215/review/combat.log) |
| 实机入口 | 练习验证移动追瞄、拖拽释放、换位冷却、召镜和三体。展示从五阶白昼切换永夜、原生、阶级、双镜像终结和胜利。背包打开、植物详情与退出通过。 | [练习](../work/Frost215/review/practice.log) · [展示](../work/Frost215/review/stage.log) · [背包](../work/Frost215/review/bag.log) |
| 原声和跨角色 | 对照 V206 的 31 处寒冰播放调用、开镜、换位、终结序列。白昼、永夜各记录 208、209 次触发。实际局内未使用 V207 追加声音。最终练习场 145 份本地模板均可加载和静音播放，包含 25 份 V214 火焰豌豆与保留的 68 份冬季资源。火焰豌豆蓄力、松开、三连发和自动射击通过。 | [试听与事件检查](../winter-listen-v215.cjs) · [声音模板实测](../work/StudioAudio/sound-215.log) · [启动器](../work/Frost215/launcher.log) |

视频使用本版脚本采样的三维姿态、网格和弧线离线渲染，配合实机事件与本地原声。视频中的对手沿用 V211 未改动的中立模型姿态。试听未模拟 Studio 音效均衡器、设备扬声器和空间混音。未测试线上多人、手机真机或不同显卡上的实测帧率。

## V214 普通火焰豌豆的本体和声音

[版本说明与场景摘要](../V214-firepea.md) · [有声预览](../FirePea-Showcase-V214.mp4) · [前后声音对比](../FirePea-Compare-V214.wav)

| 核验 | 结果和边界 | 证据 |
| --- | --- | --- |
| 场景与回归 | 58 项通过。四个场景各 76 个脚本，保留 V213 场景及校验值，未改玩法脚本。 | [脚本](../test-v214.ps1) · [结果](../release.v214.log) |
| 头嘴接缝 | 完整 7×13 和简化 3×5 组姿态，每对 72 点，共 7,632 点。检查局部位置、法线和颜色。 | [姿态检查](../solar-rig-v214.lua) · [回放](../work/FirePea214/review.log) |
| Studio 模型 | 游玩版副本在 Studio 编辑环境加载完整模型与 25 个本机音源。完整、兼容和恢复完整三组各 103 帧，保持单一可见头部。 | [测试](../studio-probe-v214.spec.luau) · [记录](../work/FirePea214/shipped/probe.log) |
| 战斗与终结 | Studio 编辑环境直接运行主场景的渲染模块，3 条路径共 1,098 个战斗样本，另有两组 66 帧吞没、近墙、旁观和精简显示。可见的角色位置及目标血量与上一份 Studio 固定路线逐帧相同。新回放的 43 个音效触发和 115 次飞行声变化与模拟记录一致。此渲染测试记录声音调用，未进行实时混音。 | [渲染测试](../studio-bench-v214.spec.luau) · [记录](../work/FirePea214/studio-report.log) · [回放比对](../work/FirePea214/capture-check.log) |
| 音效素材 | 两段录音共 64 次取样。V214 的 25 个本地文件可重建，内容与安装目录一致。 | [清单](../work/FirePea214/cuts.csv) · [重建](../work/FirePea214/audio-check.log) · [安装](../work/FirePea214/audio-install-check.log) |
| 音效节奏 | 15 组近墙、直击和双方同时发射通过。完整出墙延时分别为 45.03、65.06、85.08 毫秒。固定路线中贯穿比第三次反弹高 3.54 dB。 | [分支](../work/FirePea214/mix-check.log) · [时序](../work/FirePea214/timing.log) · [电平](../work/FirePea214/levels.log) |
| 显示与安装 | 双射手压力测试中光束数未超过完整 46 和轻量 16。已检验当前入口、旧入口、重复安装与同名文件保护。 | [特效上限](../work/FirePea214/tests/solar-stress-v210.txt) · [入口](../work/FirePea214/launcher.log) |
| 规格 | 六份正式规格更新，共 34 份、248 条要求、361 个场景。严格校验 54 项通过。 | [校验](../work/FirePea214/validate.log) |

Studio 的完整 PlaySolo 测试启动了服务端，等待客户端回传超时。此项、在局内多音轨同时播放时的听感和线上同步没有计为通过。 预览采用 V214 的姿态与战斗事件，材质、灯光和声音为离线重放。没有发布到线上，未在手机真机验证。

## V213 火焰豌豆普通形态

[版本说明与场景摘要](../V213-firepea.md) · [14 秒有声预览](../FirePea-Showcase-V213.mp4) · [V210 与 V213 同一路线声音对比](../FirePea-Compare-V213.wav)

| 检查 | 结果与范围 | 记录 |
| --- | --- | --- |
| 四个场景 | 四份 V212 摘要保持一致。V213 各有 76 个脚本。游戏内改动为 FlameCrown、FirePeaFX、CourtAudio，展示入口另切换默认植物。 | [核对脚本](../test-v213.ps1) · [58 项全部通过](../release.v213.log) |
| 游戏与模型 | 54 项脚本覆盖蓄力、近墙、火圈、后坐和寒冰等角色。全模、精简与兼容模式检查头部和嘴部。双射手同屏时分别维持 46 和 16 条曲线上限。 | [头部和嘴部](../work/FirePea213/tests/solar-poses-v210.txt) · [短段](../work/FirePea213/tests/solar-surge-v210.txt) · [同屏](../work/FirePea213/tests/solar-stress-v210.txt) |
| 回放 | 离线脚本运行本版战斗与火焰模块，沿用 V210 同一路线的角色姿势、镜头和蓄力提示时刻。366 帧战斗的目标血量及 33 个战斗音效时间与原路线吻合，另采样 66 帧终结。固定焰冠记录顺序后两次文件相同。 | [回放脚本](../solar-replay-v213.cjs) · [结果](../work/FirePea213/replay.log) · [画面与声音](../work/FirePea213/timing.log) |
| 力度与时序 | 25 个 WAV 可逐个重新生成和比对。三段弹出素材的有效起点约在撞墙后 45、65、85 毫秒。完整路线第三次反弹和最终贯穿的 30 毫秒峰值均方根电平差约 4.8 分贝。近墙、直击与双方通道分离 15 例通过。 | [音频](../work/FirePea213/audio-check.log) · [混音测试](../work/FirePea213/mix-check.log) · [固定路线](../work/FirePea213/levels.log) · [频段](../work/FirePea213/bands.log) |
| 安装与入口 | 模拟目录覆盖完整安装、旧版保留、同名冲突和独立包。本机入口静态检查通过，25 个安装文件逐个与源文件相同。 | [启动检查](../work/FirePea213/launcher.log) · [本机](../work/FirePea213/check-entry.log) · [音效校验](../work/FirePea213/audio-install-check.log) |
| 待验证 | 本机 Studio 后台停在登录页，已关闭本次窗口。未取得 V213 场景内实机测试结果。离线画面采用简化场地和近似透明混合，音量为离线混音，未验证在线多人、手机、外放和真实设备帧率。 | [本地 Studio 检查脚本](../studio-check-v213.ps1) · [预览解码](../work/FirePea213/decode.log) |

## V212 寒冰射手「永夜白昼」细羽与湖面弧光

[版本与四场景摘要](../V212-frost.md) · [同机位对照](../Winter-Compare-V212.png) · [攻击近景](../Winter-Volley-V212.png) · [有声预览](../Winter-Lake-V212.mp4)

| 检查 | 当前证据与边界 | 记录 |
| --- | --- | --- |
| 四场景 | 主场、练习、背包、展示各 76 项脚本。核对本版源码、上版摘要、实际修改的四个模块与本机测试副本。文件相同只说明交付内容一致。 | [版本回归](../test-v212.ps1) · [结果](../release.v212.log) |
| 对战 | 58 项检查通过，含四场景和 54 项脚本。V211 与 V212 对照 24 组、21,600 步，涵盖两种带豆选择及豌豆、火焰豌豆、坚果和寒冰对局。所检查的战斗状态一致。 | [输入对照](../winter-parity-v212.cjs) · [结果](../work/Frost212/parity.log) |
| 网格与弹体 | 检查 72 份曲面、透明度、五阶和低阶、镜像弹、穿透、7 种长度的冰道和到期清理。白昼主羽普通弹宽约 0.346，冰锥宽约 0.514。 | [曲面](../work/Frost212/tests/frost-winter-v212.txt) · [透明度](../work/Frost212/tests/frost-veil-v212.txt) · [离线采样](../winter-geometry-v212.spec.lua) |
| 演出 | 离线运行大招和终结。两形态各核对正常双镜、反向无镜、反向减弱动态单镜。镜像最大前后跨度约 3.82，减弱动态时约 1.26。检查弧光接点、前后深度、败者消失及收尾。 | [运行入口](../winter-offline-v212.cjs) · [逐项结果](../work/Frost212/geometry.log) |
| 本机 Studio | V212 练习场客户端成功预载 145 份音源，含 68 份镜湖与 25 份火焰音源。选择、背包入口、火焰豌豆练习、手动及自动流程通过。后续单独的寒冰主场、战斗、练习、展示和背包测试均停在 Studio 登录连接阶段，未获得通过记录。未测移动端和线上房间。 | [练习与音源](../work/Frost212/sound.log) · [启动器测试](../work/Frost212/launcher.log) · [待复验入口](../studio-check-v212.ps1) · [场景汇总工具](../studio-verify-v212.ps1) |
| 声音与预览 | 对照 V206 和本版预载，十二份基础音源的来源及长度一致。混音逻辑、大招和终结声音表与 V211 一致。离线试听采用 V211 实测声音事件。预览使用 V212 动作和曲面，沿用旧对手中性姿态，按每秒 30 帧采样 238 帧。客户端实际播放、材质和性能仍需实机检查。 | [音源](../work/Frost212/originals.log) · [混音](../work/Frost212/mix.log) · [电平](../work/Frost212/levels.log) · [重投影](../preview-lake-v212.cjs) |
| 规格 | 7 页新增 7 条要求和 14 个场景。共 34 页、236 条要求、337 个场景。严格校验 54 项通过，0 项失败。保留历史增量中与正式页同名的提示。 | [严格校验](../work/Frost212/strict.log) · [文档审计](../winter-docs-v212.cjs) |

本版离线复查可依次运行 `node winter-offline-v212.cjs`、`node winter-audio-v212.cjs --use-v211-cues` 和 `node winter-docs-v212.cjs --offline`。Studio 完整验证继续使用独立的场景检查，离线结果不会写入 Studio 实测记录。

## V211 寒冰射手「永夜白昼」双生互动

[版本与 SHA-256](../V211-frost.md) · [有声预览](../Winter-Lake-V211.mp4) · [大招](../Winter-Twins-V211.png) · [终结](../Winter-Lake-V211.png)

| 检查 | 本机结果 | 记录 |
| --- | --- | --- |
| 场景 | 主场、练习、背包和展示各 76 项脚本。四个交付场景与本地 Studio 实测副本的 SHA-256 逐份相同，V210 原场景与历史记录相符 | [四场景摘要](../studio-winter-summary.v211.log) · [核对脚本](../studio-verify-v211.ps1) |
| 回归 | 58 项通过，含四个场景及 54 项脚本。覆盖形态、62 份曲面、音效、冻结、协击、换位和其他植物。对比 V210 与 V211 在同输入下对战豌豆、火焰豌豆、坚果及寒冰，含两种带豆选择。24 组配对合计 21,600 步，所查战斗状态一致 | [汇总](../release.v211.log) · [回归入口](../test-v211.ps1) · [对照](../winter-parity-v211.cjs) · [记录](../work/Frost211/parity.log) |
| 换位和镜像 | 检查旧弹、被格挡、新弹首次回响、过期、穿出与镜像生成，以及对手视角色彩。练习场覆盖背包、三体、追瞄期间的按住和松开、两次实际 Q 及冷却。首轮第二次换位等候超时，复测为测试镜像预留安全距离，生产判定保持原样 | [边界用例](../winter-voices-v211.spec.lua) · [练习脚本](../studio-frost-practice-v211.spec.luau) · [记录](../work/Frost211/shipped/practice.log) |
| 镜湖 | 两形态各四组通过。普通、精简与减弱动态、旁观、关特效均检查。按 9∶16 与 16∶10 检查取景。核对 0 至 2 个终结投影及其颜色、双向接羽、消散和倒影回收。未出现补射、击飞或独立天鹅部件。按每秒 30 帧，主影在两种 E 各 5 帧，白昼与永夜终结分别 8、7 帧。完整终结效果池占用峰值分别 242 和 210 | [主场脚本](../studio-lake-v211.spec.luau) · [主场日志](../work/Frost211/shipped/lake.log) |
| 本机音源 | V206 所用 12 个攻击音色逐项核对来源、时长与当前播放记录。首次冰锥召镜仍有受压、断裂、穿出和散落。V211 预载 145 个模板，其中 68 个镜湖、25 个火焰。实测火焰豌豆蓄力、连发和自动攻击。隔离目录复测启动器，旧文件冲突时保留并停止 | [逐项结果](../work/Frost211/originals.log) · [预载](../work/Frost211/sound.log) · [启动器](../work/Frost211/launcher.log) |
| 重音 | 取同一增益离线试听中各段最强的 150 毫秒均方根电平。普通直击白昼 −19.90、永夜 −18.17 dBFS。E 为 −15.77、−15.57 dBFS。终结为 −14.32、−13.94 dBFS。两段试听峰值均低于 0 dBFS。数据仅用于比较事件强弱 | [时序](../work/Frost211/mix.log) · [电平](../work/Frost211/levels.log) · [白昼](../Winter-Dawn-V211.wav) · [永夜](../Winter-Night-V211.wav) |
| 攻击近景 | 额外使用主场副本复放两种形态并采样，镜头按攻击阶段重新取景。依次对照普通弹、冰锥、穿出、六层、Q 和协击 | [攻击近景](../Winter-Volley-V211.png) · [换位与协击](../Winter-Link-V211.png) · [采样](../studio-v211-frames.cjs) · [记录](../work/Frost211/shipped/combat.log) |
| 素材与预览 | 按 Studio 记录离线重绘，短片为 960 × 600、每秒 30 帧，共 238 帧，单声道，完整解码通过。两份试听各 13 秒，按实际事件和采样偏移重新混音。实时均衡、材质叠加、空间声场和设备输出以客户端为准 | [重绘脚本](../preview-lake-v211.cjs) · [试听脚本](../winter-mix-v211.cjs) · [解码记录](../work/Frost211/media.log) |

OpenSpec 严格校验通过 54 项，失败 0 项。原有未归档增量内有 19 条同名要求已存在的提示，保留原始记录。[严格校验日志](../work/Frost211/strict.log)

测试限于本机 Roblox Studio、脚本和离线渲染。尚未在手机真机、线上多客户端或弱网下验证。美术品质与「王牌绅士」的主观比较留给实际体验。

## V210 火焰豌豆射手普通形态

[版本与 SHA-256](../V210-firepea.md) · [有声预览](../FirePea-Showcase-V210.mp4) · [动作对照](../FirePea-Neck-V210.png) · [独立反弹试听](../FirePea-Impact-V210.wav)

| 检查 | 结果 | 记录 |
| --- | --- | --- |
| 构建和旧版 | 58 项通过。主场、游玩、背包和展示各含 76 个脚本项，四个 V209 旧文件的摘要保持一致。保留寒冰的换位、双生、音效与特效检查 | [脚本](../test-v210.ps1) · [结果](../release.v210.log) |
| 发射动作 | 5,149 次离线姿态检查，30、60、120 帧各 16 个松手相位。Studio 对完整与基础模型各检查 103 个蓄放姿态。三种战斗视角合计 1,098 帧单头部可见，1,206 次茎长检查在 1.472 至 1.979 之间 | [姿态](../work/FirePea210/tests/solar-poses-v210.txt) · [错帧和双人](../work/FirePea210/tests/solar-stress-v210.txt) · [同路线 366 帧](../work/FirePea210/motion-check.json) |
| 飞行与反馈 | 30 至 240 步下的动静目标、角落、环内后坐、离墙 1 至 6 帧命中通过。低速分别为 132、78、26，峰值为 385、495、650。普通与轻量各 72 帧压力测试保留核心与展开后的拖尾。检查 39 组时序、同帧命中、观察席、镜头关闭与减弱动态 | [弹道](../work/FirePea210/tests/solar-surge-v210.txt) · [曲线池](../work/FirePea210/tests/solar-pool-v210.txt) · [反馈](../work/FirePea210/tests/solar-camera-v210.txt) |
| Studio 本机副本 | 四份最终副本与各自交付文件 SHA-256 一致。主场三个视角均到达三圈并剩余 402.4 生命。完整与精简演出各检查 66 个吞没采样。展示到胜利，游玩从选择、蓄力到大招与自动，背包检查翻页和详情 | [校验](../studio-verify-v210.ps1) · [汇总](../studio-solar-summary.v210.log) · [采样](../work/FirePea210/shipped/capture-check.log) |
| 音源与混音 | 当前 145 个模板全部加载并静音起播，含 25 个 V210 音源与 68 个 V207 镜湖音源。全量模拟安装含兼容文件共 209 个。独立安装包 25 个 WAV，覆盖保护检查通过。15 组近墙和听众隔离通过。贯圈命中峰值比第三次弹射高 4.48 分贝 | [启动检查](../work/FirePea210/launcher.log) · [实际预载](../work/FirePea210/practice-audio.log) · [生成复核](../work/FirePea210/audio-check.log) · [混音](../work/FirePea210/mix-check.log) · [分贝](../work/FirePea210/levels.log) |
| 重绘 | Studio 的 366 个战斗采样和 65 个终结画面合为 431 帧，画面与事件沿用实测次序。场地、灯光、音频空间和取景有简化 | [解码记录](../work/FirePea210/decode.log) · [战斗分镜](../FirePea-Combat-V210.png) · [吞没分镜](../FirePea-Finale-V210.png) |

初轮发现旧测试在压缩期查找全部尾迹，以及低帧前探、第三次冲击波可见时间不足。已分开验证收拢和展开并延长前探、弹出后的显示时间。初次主场捕获超时，第一次音源校验遇到场景重建，均在最终版本重跑。游玩日志出现一次外部资源 16658205823 连接失败，四份场景均无此编号的直接引用，独立声音复测未复现。未验证手机真机、线上多人和外放效果，未发布。

可复验命令包括 `./test-v210.ps1 -Suite`、`node solar-sfx-v210.cjs --verify`、`node verify-mix-v210.cjs`、`node check-impact-v210.cjs` 和 `openspec validate --all --strict`。[严格校验记录](../work/FirePea210/validate.log)共 54 项通过，0 项失败。

## V209 寒冰射手「永夜白昼」

[交付文件与 SHA-256](../V209-frost.md) · [有声短片](../Winter-Lake-V209.mp4) · [大招分镜](../Winter-Twins-V209.png) · [终结分镜](../Winter-Lake-V209.png)

| 检查 | 结果 | 记录 |
| --- | --- | --- |
| 交付一致性 | 主场、练习、展示与背包各含 76 项脚本。四份场景均与 Studio 执行的副本逐一比对 SHA-256。V208 四份旧版仍与原交付摘要相符 | [汇总](../studio-winter-summary.v209.log) · [核对脚本](../studio-verify-v209.ps1) |
| 玩法与回归 | 对比 V208 与 V209，寒冰对豌豆、火焰豌豆、坚果和寒冰，组合带豆与无豆、三种起始距离。24 场配对共 21,600 步，所查战斗状态逐步相同。58 项回归全部通过，含四项场景核对 | [对照脚本](../winter-parity-v209.cjs) · [对局记录](../work/Frost209/parity.log) · [回归](../release.v209.log) |
| 主场与镜头 | 两种形态各四组通过。核对本体与分身、旁观、精简与减弱动态、关闭特效，终结实际投影 0 至 2 个。按 9∶16 和 16∶10 计算镜头中心取景。目标没有沿弹道飞离，倒影按时清除 | [主场脚本](../studio-lake-v209.spec.luau) · [采样](../work/Frost209/shipped/lake.log) |
| 天鹅意象 | 每秒 30 帧采样，完整模式的两种 E 各有 5 帧出现光痕，两种终结各有 6 帧。检查了实体头、眼、喙、胸部、长颈与镜笼未生成。永夜 2.04 秒收羽，2.10 秒向内破裂。原生终结仍为 2.02 秒 | [终结分镜](../Winter-Lake-V209.png) · [光影透明度测试](../frost-veil-v209.spec.lua) |
| 展示、练习、背包 | 展示实测白昼、永夜、原生、阶级、双生、三株和胜利。练习实测两形态、按住重新接管瞄准、换位、冷却和召唤。背包实测打开、翻页、火焰豌豆卡片详情和退出 | [展示](../work/Frost209/shipped/stage.log) · [练习](../work/Frost209/shipped/practice.log) · [背包](../work/Frost209/shipped/bag.log) |
| V206 声音 | 12 个原有效果音在 V206 寒冰源码中有引用，两个版本的本机音源路径和时长相同。白昼采集到 218 次正音量播放，其中 194 次使用 V206 的声音。永夜为 216 次中的 191 次。数量按本次固定路线统计，不代表混音响度 | [音源对照](../work/Frost209/originals.log) · [时序验证](../work/Frost209/tests/winter-voices-v209.txt) · [离线混音](../work/Frost209/mix.log) |
| 本机声音与火焰豌豆 | 练习副本逐一验证 144 个本机模板已加载、时长有效、静音起播成功，含烈阳 24 个和镜湖 68 个。复测火焰豌豆蓄满、释放、开大和自动操作。模拟完整安装保留 184 个兼容文件，重复检查不重写，冲突文件可保留 | [实测](../work/StudioAudio/sound-209.log) · [预检](../work/Frost209/launcher.log) |
| 音画预览 | 238 帧，960 × 600，每秒 30 帧。取两种形态各 35 帧大招和 84 帧终结，按实际几何与播放事件离线重绘及混音。场地、机位、面部和透光简化。两段 13 秒试听共用同一增益 | [白昼](../Winter-Dawn-V209.wav) · [永夜](../Winter-Night-V209.wav) · [解码](../work/Frost209/media.log) |

复验使用 `.\test-v209.ps1 -Suite`、`node winter-parity-v209.cjs`、`.\studio-check-v209.ps1 -Take lake`（另测 stage、practice 和 bag）、`.\studio-verify-v209.ps1`、`.\check-studio-sound.ps1 -Version 209`、`node winter-audio-v209.cjs` 和 `openspec validate --all --strict`。[严格校验](../work/Frost209/strict.log)共 54 项通过，0 项失败。旧变更重复添加已存在要求的归档提示继续保留。所有 Studio 运行均使用本机副本。未验证手机真机、线上多人及不同设备外放，未发布。

## V208 火焰豌豆射手普通形态

[四场景与 SHA-256](../V208-firepea.md) · [模型对照](../FirePea-V208.png) · [有声预览](../FirePea-Showcase-V208.mp4)

| 检查 | 结果 | 记录 |
| --- | --- | --- |
| 源码与回归 | 57 项通过，含四份场景的脚本和旧版摘要核对。覆盖 V207 镜湖、受击镜头、近墙和转角、低细节显示、三档战斗及其他角色 | [脚本](../test-v208.ps1) · [回归](../release.v208.log) |
| 主场 | 两套模型各 103 次蓄放采样，三种视角合计 1,098 个采样仅有一个头部。三种视角都显示三圈、剩余 402.4 生命。零至三次反弹的无圈直击均通过，终结采样 66 次 | [结果](../studio-solar-summary.v208.log) · [录制核对](../work/FirePea208/shipped/capture-check.log) |
| 展示、游玩、背包 | 展示到胜利，游玩选择、蓄满、释放、大招及自动模式，背包翻页和详情均通过。首轮旧练习副本超时，后续用最终文件独立复测两次均通过。四份被测文件与交付文件摘要一致 | [本机核验脚本](../studio-verify-v208.ps1) · [含声音的游玩复测](../work/FirePea208/practice-audio.log) |
| 声音 | 本机 144 个模板逐一载入并静音起播，含 V208 的 24 个烈阳和 V207 的 68 个镜湖音源。模拟全量安装核对 184 个文件。15 组触发和避让通过 | [预检](../work/FirePea208/launcher.log) · [触发](../work/FirePea208/mix-check.log) · [采样](../work/FirePea208/audio-check.log) |
| 音画 | 固定路线采集 366 个时刻，离线混合 44 次声音事件。三次弹射逐次增强，末次弹出至直击相差 3.92 dB。合成短片可解码 431 帧 | [混音](../work/FirePea208/levels.log) · [分镜](../FirePea-Combat-V208.png) · [终结](../FirePea-Finale-V208.png) |

复验命令为 `.\test-v208.ps1 -Suite`、`.\studio-regression-v208.ps1`、`.\studio-verify-v208.ps1`、`.\check-studio-sound.ps1 -Version 208` 和 `openspec validate --all --strict`。Studio 检查均针对本机副本。[严格校验](../work/FirePea208/validate.log)共 54 项通过，0 项失败。历史增量中的同名要求保留归档提示。短片使用采集数据离线重绘简化场地与机位。未验证手机真机、线上多人或不同设备外放，未发布。

## V207 本机 Studio 音效修复

最近的 Studio 背包测试副本记录了 144 个不同的声音读取失败。新安装目录没有项目音效。部分声音随后回退到水声和落地声。补齐后分别以 V206、V207 正式游玩版的未保存副本检查，手动打开时应使用[项目游玩入口](../打开游玩版.cmd)。

| 检查 | 结果 | 依据 |
| --- | --- | --- |
| 安装与更新 | 模拟新旧版本，完整安装核对 160 个文件，含 16 个旧版兼容文件。重复执行不重写，保留冲突文件。烈阳单包仍为 24 个。实际启动已核对 V207 正式练习窗口 | [安装测试](../test-studio-audio.ps1) · [记录](../work/StudioAudio/install.log) |
| 原始故障 | V207 实测加载的文件逐一匹配原 144 个失败路径。V206 对应其中 76 个。两份场景与原版摘要相同 | [故障清单](../work/StudioAudio/failed-before.txt) · [路径及版本](../work/StudioAudio/paths.log) |
| 游玩场景 | V207 共 144 个声音，V206 共 76 个。两次均有 24 个烈阳音效，V207 另有 68 个镜湖音效。逐一校验载入、时长、文件名和静音开始播放，再复测选择、背包、蓄满、释放、大招及自动模式 | [测试脚本](../check-studio-sound.ps1) · [V207](../work/StudioAudio/sound-207.log) · [V206](../work/StudioAudio/sound-206.log) |

复验可运行 `.\test-studio-audio.ps1` 和 `.\check-studio-sound.ps1 -Version 207`，第二条可换为 206。直接打开场景文件会跳过安装检查。上述验证限本机 Studio，未检验用户外放设备、手机或在线发布环境。

## V207 寒冰射手「永夜白昼」镜湖重塑

[场景与 SHA-256](../V207-frost.md) · [终结对照](../Winter-Lake-V207.mp4) · [脚本回归](../release.v207.log) · [Studio 记录](../studio-winter-summary.v207.log)

| 检查 | 观察结果 | 依据 |
| --- | --- | --- |
| 打包与正式规格 | 四份文件与当前源码逐项核对，49 项脚本回归通过。OpenSpec 严格校验 54 项通过、0 项失败。沿用项目对历史增量已同步的提示，未归档旧版变更 | [打包与脚本](../release.v207.log) · [严格校验](../work/Frost207/strict.log) |
| 火焰豌豆基准与玩法 | 先核对 V206 四场景摘要与本机实测记录。带豆与无豆各对阵普通豌豆、火焰豌豆、坚果、寒冰，距离 60、120、150。24 组相同输入的前 15 秒共 21,600 个模拟时刻，比较位置、生命、装填、层数、换位、分身位置和在途弹体等结果，未见差异。排除新增表现事件及其流水号 | [脚本](../winter-parity-v207.cjs) · [记录](../work/Frost207/parity.log) |
| 连打与边界 | 六个距离下第四发和第八发冰锥各命中一次、正常铺路并到墙。120 单位时第 337 帧首次满层与起势同帧，370 帧贯穿并生成镜像。保留 V177 原验收，V207 对照每个形态的 23 个历史曲面并验证 3 个新增曲面及法线 | [时序](../work/Frost207/tests/winter-v207.txt) · [网格](../frost-winter-v207.spec.lua) · [优先级](../work/Frost207/tests/frost-priority-v180.txt) |
| 终结 | 两种形态分别检查完整、精简且减弱动态、旁观、停用皮肤特效。按 30 Hz 采样，0 至 2 个分身，画幅比 9∶16 与 1.6，核对目标留在镜头、冲击前不淡出、无旧终结弹、冲击后消散。白昼与永夜完整模式池内物件采样峰值分别为 268 与 292 | [场景测试](../studio-lake-v207.spec.luau) · [几何记录](../work/Frost207/shipped/lake.log) · [预览程序](../preview-lake-v207.cjs) |
| 声音 | 本机 Studio 加载 68 个 V207 独立源。两种形态均调用普通弹、冰锥、满层、换位、大招、触镜和崩裂等关键音。音频压缩包逐项比对原始 WAV | [声音包](../Winter-Audio-V207.zip) · [源程序](../winter-foley-v207.cjs) |
| 入口与交付 | 展示可切换白昼、永夜、原生与阶级，完整镜湖演出后进入胜利。练习复用历史 V188 输入夹具检查 Q 追瞄、松手、冷却和三体，背包复用历史翻页与选卡测试。四个 V207 Studio 副本与交付文件摘要一致 | [展示](../studio-stage-v207.spec.luau) · [练习](../studio-frost-practice-v188.spec.luau) · [交付复核](../studio-verify-v207.ps1) |

短片与分镜使用本地镜头和演出几何采样离线重绘，简化表情、环境、反射和分身。不同画幅采用投影检查，未做手机真机、公网多人负载或公开音频资产发布验证。

## V206 火焰豌豆射手普通形态重制

[本地版本与场景校验](../V206-firepea.md) · [全套回归](../release.v206.log) · [Studio 实测](../studio-solar-summary.v206.log) · [攻击与终结预览](../FirePea-Showcase-V206.mp4)

| 检查 | 观察结果 | 依据 |
| --- | --- | --- |
| 范围及玩法 | 4 个场景核对及 52 个脚本用例通过。沿用 V205 蓄力、直击、后坐、禁环擦伤与真身可见范围，未新增五阶表现 | [按键](../work/FirePea206/tests/solar-ask-v205.txt) · [禁环](../work/FirePea206/tests/solar-reveal-v205.txt) · [后坐](../work/FirePea206/tests/solar-surge-v205.txt) |
| 模型与动作 | 完整和基础模型各检查 103 个姿态，覆盖 3 秒长按和松手。三条视角记录共 1,098 个战斗采样均只显示一个头部 | [姿态](../work/FirePea206/tests/solar-poses-v206.txt) · [造型预览](../FirePea-V206.png) |
| 三档与禁环 | 普通、精简和旁观各记录 366 个连续时刻，均完成三次折返，目标剩余生命均为 402.4。核对光带转角、穿圈侧焰和镜头反冲 | [拖尾上限](../work/FirePea206/tests/solar-pool-v206.txt) · [镜头](../work/FirePea206/tests/solar-camera-v206.txt) · [分镜](../FirePea-Combat-V206.png) |
| 音效 | Studio 载入并启动 24 个声音，测试蓄力中止与短距离折返。另有 15 组混音检查通过。三次弹射与贯穿的 30 毫秒均方根电平依次为 −15.25、−12.40、−9.63、−5.70 dBFS，取自离线试听段 | [声音检查](../work/FirePea206/audio-check.log) · [三折试听](../FirePea-Impact-V206.wav) |
| 击败和入口 | 两种画质各记录 66 帧吞没、淡出及余烬。展示完成胜利演出，练习场覆盖手动蓄放、大招与自动模式，背包可翻页、查看和退出。四份交付场景已核对本地测试副本 | [捕获检查](../work/FirePea206/shipped/capture-check.log) · [终结预览](../FirePea-Finale-V206.mp4) |

本地复验可在项目目录运行 `.\test-v206.ps1 -Suite`、`.\studio-regression-v206.ps1` 和 `.\studio-verify-v206.ps1`。声音检查使用 `node solar-sfx-v206.cjs --verify`、`node verify-mix-v206.cjs` 与 `node check-impact-v206.cjs`。短片使用 Studio 的姿态和战斗事件记录离线渲染及混音，实机照明、相机与声音以场景为准。覆盖本地 Studio 的精简模式，未进行手机真机或公网联机验收。

## V205 火焰豌豆射手蓄力重击与整局禁环

[本地版本与场景校验](../V205-firepea.md) · [分组对战](../V205-firepea-balance.csv) · [变更内容](changes/adjust-v205-firepea-charge/proposal.md)

| 检查 | 观察结果 | 依据 |
| --- | --- | --- |
| 就绪与档位 | 60 Hz 下第 59、60、119、120 帧分别触发一、二、二、三档。基础直击 20、63、90，冷却仍为 0.8 秒。五档电脑难度、近中远三种距离均测试 | [按键及蓄力](../work/FirePea205/tests/solar-ask-v205.txt) |
| 后坐 | 30、60、120、240 Hz 下，静止空场分别为 7、14、26，环内减半。另测正常横移、顺向及贴墙提前停止 | [分帧](../work/FirePea205/tests/solar-surge-v205.txt) · [战斗](../work/FirePea205/tests/solar-game-v205.txt) |
| 火圈 | 三档普通弹在折射前后首次擦圈均只结算基础伤害的 30%。验证叠圈不重复、直击优先、末墙取高、五秒后有效、对局结算清除 | [碰撞](../work/FirePea205/tests/solar-reveal-v205.txt) · [画面及减弱动态](../work/FirePea205/tests/solar-render-v205.txt) |
| 真身识别 | 双方互换座位，验证只打到分身不挂圈、一真两影与最远换位。在本机 Studio 用真实场景副本另行检查换位前后及六秒后的位置。施法者看到三道亮纹共六段，防守者和旁观者只看到火圈 | [Studio 三个视角](../work/FirePea205/reveal/solar.log) |
| 演示 | 展示靶血量 420。点射 20、单折 75.6、双折 126、大招三颗各 12、三折贯圈 180。验证背包、游玩、展示和主场四份场景副本与交付文件一致 | [展示路线](../work/FirePea205/showcase.log) · [本机四入口](../studio-solar-summary.v205.log) |
| 回归 | 4 个场景与 52 项离线回归共 56 项通过。Studio 三个视角共 1,098 个游玩采样，完整和精简画质光带峰值为 46、16 | [回归](../release.v205.log) · [回放](../work/FirePea205/shipped/capture-check.log) |
| 胜率 | 每版 8,064 场，同难度、双向换位。分别读取 V204、V204 配新版电脑决策、V205。V205 无豆 3,122 胜、带豆 2,826 胜，每种 4,032 场。平局计入分母 | [测试脚本](../firepea-balance-v205.cjs) · [运行记录](../work/FirePea205/duels.log) |
| 正式规格 | 火焰射手、寒冰射手、电脑决策、道具解除、动作、音效与本地预览同步。34 份正式规格与完整 54 项严格检查通过 | [规格校验](../work/FirePea205/spec-validation.log) · [全量校验](../work/FirePea205/validate.log) |

测试为本机 Studio 和离线模拟。未进行线上真人对战、手机真机与实际网络延迟验证。保留 V204 和既有音效包，未发布到线上。

## V204 火焰豌豆射手弹射与贯穿音效

[游玩与文件校验](../V204-firepea.md) · [同画面对比](../FirePea-AB-V204.mp4) · [结果试听](../FirePea-Contacts-V204.wav) · [终结回放](../FirePea-Finale-V204.mp4)

| 检查 | 结果 | 依据 |
| --- | --- | --- |
| 场景与回归 | 4 个新场景及 V203 哈希核对、50 组离线检查全部通过。运行时代码调整集中在火焰射手声音事件和战斗声音模块 | [构建和测试](../release.v204.log) |
| 本机 Studio | 主场、游玩、展示和背包均通过。验证了蓄力、发射、近墙裁剪、取消弹出、旁观、终结和场景切换 | [四场景记录](../studio-solar-summary.v204.log) |
| 最终声音复测 | 末次调整只更换第三次弹出和三档命中两份音频。本机重新验证 24 个本地声音、14 个兼容重击、3 组短墙和两份文件的播放进度。压缩包与安装目录逐个核对一致 | [本机复测](../work/FirePea204/recheck/solar.log) · [文件核对](../work/FirePea204/package-check.log) |
| 同一路线对照 | 与 V203 对比，连续 328 帧目标位置与生命、7 次生命变化、32 次非蓄力声音事件一致，另有 10 次蓄力声音事件。检查两次终结、吞没和清理 | [回放对照](../sync.v204.log) |
| 攻击声音 | 三次反弹最强 30 毫秒均方根依次为 −14.59、−12.70、−9.48 dBFS，直击 −5.54 dBFS。直击比第三折高 3.94 分贝，250 至 6000 赫兹下高 3.12 分贝。独立 10 毫秒比较中直击比随后爆燃高 4.69 分贝 | [各版测量](../work/FirePea204/flight-check.log) |
| 回放与受击 | 录像使用事件时间离线混音。四段视频与新旧对照均通过解码。固定的三折路线只覆盖直击，另用独立事件验证擦伤、受阻和直击优先级，提供四种声音示例 | [视频](../render.v204.log) · [对比](../work/FirePea204/compare.log) · [试听](../work/FirePea204/contacts.log) |
| 规格 | 同步战斗声音、火焰射手、终结演出和 Studio 预览。34 份正式规格、全量 53 项严格检查均通过 | [规格](../work/FirePea204/spec-validation.log) · [全量](../work/FirePea204/validate.log) |

仅验证本机 Studio 和离线回放。限频测试模拟低频不足的情形。未在手机真机和线上服务中验证，未发布游戏。

## V203 火焰豌豆射手聚火、折返与焚尽

[游玩、音效与文件摘要](../V203-firepea.md) · [完整预览](../FirePea-Review-V203.mp4) · [终结分镜](../FirePea-Finale-V203.png) · [三折慢放](../FirePea-Ricochet-V203.mp4)

| 检查 | 结果 | 依据 |
| --- | --- | --- |
| 场景与旧版本 | 主场、游玩、展示和背包各核对 75 段脚本及 V202 对应场景摘要。四项文件比对与 50 项离线测试通过。 | [构建回归](../release.v203.log) |
| 本机 Studio | 使用与交付场景摘要相同的四份副本，检查模型、近墙、音效、练习选角、手动蓄放、自动切换、火圈、终结、胜利和背包。 | [四入口记录](../studio-solar-summary.v203.log) |
| 头部和蓄放 | 15、30、60、120 Hz 离线共 5,149 个姿态样本。Studio 完整、简化和旁观共 984 个战斗采样均保持单个可见头部。完整和基础模型另各做了 103 次长按及松手采样。 | [模型](../work/FirePea203/tests/solar-poses-v203.txt) · [动作](../sync.v203.log) |
| 彗星和镜头 | 与 V202 的固定路线对照，328 个目标位置和血量记录、32 个非蓄力声音事件时刻与顺序一致。三次回推方向均与触墙相反。第三次反弹的前两次采样主拖尾为零，后两次分别为 1.86 与 3.87，V202 对应为 1.67 与 3.42。贴墙及短路径按实际时长裁剪，停用震动及旁观限制有效。 | [声画同步](../sync.v203.log) · [短墙和多帧率](../work/FirePea203/tests/solar-camera-v203.txt) · [实际速度](../work/FirePea203/tests/solar-surge-v198.txt) |
| 焰冠与终结 | 测试副本中用固定胜负快照触发真实结算演出，完整模式贯圈、精简模式普通终结各采样 66 帧。约 1.43 秒仍能辨认暖色的目标，1.67 秒隐去。完整画质下六簇立体火焰先收紧再上扬，约 2 秒隐藏。吞没音每次播放一次。双人同屏的光带上限为 46 和 16。 | [演出采样](../sync.v203.log) · [双人压力](../work/FirePea203/tests/solar-stress-v203.txt) · [光带清理](../work/FirePea203/tests/solar-pool-v203.txt) |
| 音效 | 22 份单声道素材均通过本机加载、启动与打包比对。另测 12 个撞击声回退和 3 种短行程裁剪。固定回放里三次离墙相对触墙约抬高 1.57、3.82、4.93 dB，直击峰值比后续爆燃高 4.27 dB。焚烧重音出现在命中后约 394 毫秒，火势设计峰值为 395 毫秒。 | [源音](../audio.v203.log) · [混音检测](../work/FirePea203/flight-check.log) · [安装与打包](../work/FirePea203/package-check.log) |
| 文档 | 34 份正式规格与 52 项全量检查均通过严格校验。已同步的增量保留在变更目录。归档预检会提示相关要求已存在。 | [正式规格](../work/FirePea203/spec-validation.log) · [全量](../work/FirePea203/validate.log) |

**采样说明**　初次主场测试在额外视角完成前超时，已保留[首次记录](../work/FirePea203/first-pass.log)。延长本地测试等待时间后重跑，Studio 连续记录了两轮相同场次。两轮都通过，逐帧核对了姿态、光带、震动和声画事件，粒子按内容排序后也一致。详见[采样核对](../work/FirePea203/final/capture-check.log)。[提取脚本](../extract-v203.cjs)从[原始日志](../work/FirePea203/final/solar.log)开头截取到首个服务端结果，核对连续 328 个战斗采样和 66 个终结采样，并按字节对比[回放记录](../work/FirePea203/final/solar-route.log)。

**复验边界**　预览按本地 Studio 记录离线绘制。场地、机位、材质发光和混音与游戏实机有差异，音量比较只说明同一段回放里的相对强弱。手机真机、公开服务器、网络延迟及不同扬声器上的音色仍待验证。项目尚未发布。

## V202 火焰豌豆射手蓄力、三折弹射与吞没

[游玩、音效与文件摘要](../V202-firepea.md) · [完整预览](../FirePea-Review-V202.mp4) · [终结分镜](../FirePea-Finale-V202.png) · [三折慢放](../FirePea-Ricochet-V202.mp4)

| 检查 | 结果 | 依据 |
| --- | --- | --- |
| 场景与旧版本 | 主场、游玩、展示和背包各核对 75 段脚本及 V201 对应场景摘要。四项文件比对与 50 项离线测试通过。 | [构建回归](../release.v202.log) |
| 本机 Studio | 使用与交付场景摘要相同的四份副本，检查模型、近墙、音效、练习选角、手动蓄放、自动切换、火圈、终结、胜利和背包。 | [四入口记录](../studio-solar-summary.v202.log) |
| 头部和蓄放 | 15、30、60、120 Hz 离线共 5,149 个姿态样本。Studio 完整、简化和旁观共 984 个战斗采样均保持单个可见头部。完整和基础模型另各做了 103 次长按及松手采样。 | [模型](../work/FirePea202/tests/solar-poses-v202.txt) · [动作](../sync.v202.log) |
| 彗星和镜头 | 与 V201 头部修复版的固定路线对照，328 个目标位置和血量记录、32 个非蓄力声音事件时刻与顺序一致。三次回推方向均与触墙相反。贴墙及短路径按实际时长裁剪，停用震动及旁观限制有效。 | [声画同步](../sync.v202.log) · [短墙和多帧率](../work/FirePea202/tests/solar-camera-v202.txt) · [实际速度](../work/FirePea202/tests/solar-surge-v198.txt) |
| 焰冠与终结 | 测试副本中用固定胜负快照触发真实结算演出，完整模式贯圈、精简模式普通终结各采样 66 帧。校验约 1.43 秒可见，1.67 秒隐去，火焰光带在约 2 秒回收。吞没音每次播放一次。双人同屏的光带上限为 46 和 16。 | [演出采样](../sync.v202.log) · [双人压力](../work/FirePea202/tests/solar-stress-v202.txt) · [光带清理](../work/FirePea202/tests/solar-pool-v202.txt) |
| 音效 | 22 份单声道素材均通过本机加载、启动与打包比对。另测 12 个撞击声回退和 3 种短行程裁剪。固定回放里三次离墙相对触墙约抬高 1.39、2.87、5.42 dB，直击峰值比后续爆燃高 4.54 dB。 | [源音](../audio.v202.log) · [混音检测](../work/FirePea202/flight-check.log) · [安装与打包](../work/FirePea202/package-check.log) |
| 文档 | 34 份正式规格与 51 项全量检查均通过严格校验。已同步的增量保留在变更目录。归档预检会提示相关要求已存在。 | [正式规格](../work/FirePea202/spec-validation.log) · [全量](../work/FirePea202/validate.log) |

**复验边界**　预览按本地 Studio 记录离线绘制。场地、机位、材质发光和混音与游戏实机有差异，音量比较只说明同一段回放里的相对强弱。手机真机、公开服务器、网络延迟及不同扬声器上的音色仍待验证。项目尚未发布。

## V201 火焰豌豆射手满蓄修复

[试玩和文件摘要](../V201-firepea.md) · [同一帧对照](../FirePea-Head-V201.png) · [完整动作](../FirePea-V201.mp4) · [长按试听](../FirePea-Hold-V201.wav)

| 检查 | 结果 | 证据 |
| --- | --- | --- |
| 头部可见性 | 同一路线 328 个主视角画面中，修复前缺失 23 帧，修复后缺失 0 帧。完整、精简和旁观合计 984 个采样均有且只有一个头部。另测 3 秒长按和松手，完整与基础模型各 103 帧。 | [修复后 Studio 记录](../work/FirePea201/head-fix/studio.log) · [前后对照](../sync.v201.log) · [动作规格](specs/plant-motion/spec.md) |
| 四个入口和声音 | 头部修复后，Studio 四份副本与当时四个入口摘要一致。主场、游玩选角和蓄放、展示至胜利、背包进入和退出均通过。实测 21 个本地音源、12 个回退提示、145 个满蓄样本、三种短折返点的裁剪和取消。 | [检查脚本](../studio-solar-v201.spec.luau) · [入口规格](specs/studio-previews/spec.md) |
| 最后一次光带调整 | 随后修改了普通画质满额时两道细流光的分配。最终文件的 Studio 复测遇到登录连接超时，未获得新运行日志。离线测试中每档 72 帧都达到原上限，普通档 46 条，每帧都保留金色主光、移动亮纹和碎火。精简档 16 条，保留主光带。连续回收和双发三圈压力通过。 | [单发满额](../work/FirePea201/tests/solar-pool-v201.txt) · [双发](../work/FirePea201/tests/solar-stress-v201.txt) · [复测范围](../work/FirePea201/final/README.md) |
| 最终文件与动作回归 | 四个入口各 75 份脚本与源文件对应，V200 四份文件摘要不变，另 50 项离线回归通过。15、30、60、120 Hz 共验证 5,149 组表情，覆盖精简、基础、连发和寒冰射手的共用逻辑。其中 1,488 组超过原脸型的切换上限，形变峰值 1.138。 | [完整回归](../release.v201.log) · [脸型与嘴型](../work/FirePea201/tests/solar-poses-v201.txt) |
| 反弹与命中 | V200 与修复后的 328 帧目标位置、生命和 32 个非蓄力声音事件一致。第三折的相邻两帧焰芯位移约为 0.459 与 2.203。近墙、同帧多次反弹、关闭震动、减弱动态和旁观测试通过。另在 30、60、120、240 Hz 验证位移、后坐和动静目标。 | [弹道](../work/FirePea201/tests/solar-surge-v198.txt) · [镜头与音画](../work/FirePea201/tests/solar-camera-v201.txt) · [火焰射手规格](specs/plant-firepea/spec.md) · [战斗反馈](specs/combat-visual-feedback/spec.md) |
| 离线音画 | 三次离墙相较同次触墙的电平依次提高 1.87、3.32、4.51 dB。直击最高 10 毫秒高于后续爆燃 3.83 dB。三折试听峰值 −1.39 dBFS。独立音效包和 Studio 安装目录中 21 个文件均与源文件一致。 | [声音规格](specs/combat-audio/spec.md) · [音源](../audio.v201.log) · [测量](../work/FirePea201/flight-check.log) · [打包](../work/FirePea201/package-check.log) · [媒体](../render.v201.log) |
| 规格与索引 | 更新五份正式规格，34 份规格共 175 条要求和 233 个场景。全量严格校验 50 项通过。已同步的变更保留归档时会重复添加的提示，未执行归档。 | [正式规格](../work/FirePea201/spec-validation.log) · [全量校验](../work/FirePea201/validate.log) |

回放及图片按头部修复后的 Studio 记录离线绘制。最后的碎光分配调整只做了离线验证。长按试听额外延长 1.5 秒，原时序另有[独立试听](../FirePea-Charge-V201.wav)。未在手机真机或线上多人环境验证，未上传或发布。

## V200 火焰射手三折弹射和贯穿

[交付和 SHA-256](../V200-firepea.md) · [原速与慢放](../FirePea-Ricochet-V200.mp4) · [逐帧对照](../FirePea-Frames-V200.png) · [三版试听](../FirePea-Compare-V200.wav)

| 检查 | 结果 | 证据 |
| --- | --- | --- |
| Studio | 四份交付文件与运行副本摘要一致。主场、演示到胜利、练习选角和攻击、背包翻页和退出通过。本地 19 个声音均启动，12 个兼容提示通过。三种离墙音分别用 10 毫秒目标延迟实测跳过静音，并验证立刻取消 | [Studio 汇总](../studio-solar-summary.v200.log) · [本机检查](../studio-solar-v200.spec.luau) |
| 实弹、场景和脚本 | 四个入口各 75 个脚本和 V199 文件摘要核对，另 48 项回归通过。30、60、120、240 Hz 测三档弹道、后坐及减半。贴墙三折贯圈最短在首个 30 Hz 步内结算 60 点。328 帧目标位置、生命和原 36 次声音事件的类型与时点保持一致，新增 6 次弹出 | [回归](../release.v200.log) · [沿用的弹道用例](../work/FirePea200/tests/solar-surge-v198.txt) · [回放核对](../sync.v200.log) |
| 近墙与震动 | 30 组窗口、不同弹编号、同帧连续借墙、终止和命中通过。完整路径的三次镜头响应在 30、60、120 Hz 各 16 个起始偏移均测到两个方向。固定路线各折触墙与约 67 毫秒后的相反方向偏移量依次约为 0.058 与 0.063、0.084 与 0.100、0.125 与 0.155 | [时序](../work/FirePea200/tests/solar-camera-v200.txt) · [反馈规格](specs/combat-visual-feedback/spec.md) |
| 模型与特效 | 三档发射前探、后仰、回弹，双射手与三圈同时出现时 46 和 16 条光带上限通过。第三次反弹头两个采样间隔的焰芯中心位移为 0.451 和 2.089。新段亮带在约 67 毫秒与 100 毫秒分别长约 1.153 和 2.327，随后随速度回落略微收拢。贯穿、背面爆燃、受力恢复及地面灼痕有采样记录 | [压力测试](../work/FirePea200/tests/solar-stress-v200.txt) · [画面](../FirePea-Combat-V200.png) · [动作](specs/plant-motion/spec.md) · [弹道](specs/plant-firepea/spec.md) |
| 音频和媒体 | 三次冲刺相对触墙均方根提高 0.48、1.41、3.04 dB。三折直击较后续爆燃的最强 10 毫秒高 3.97 dB。19 个源文件重生成一致，音效包 20 份文件校验通过。两个视频、三段 WAV 和 MP3 解码通过 | [原始音源](../audio.v200.log) · [试听测量](../work/FirePea200/flight-check.log) · [包](../work/FirePea200/package-check.log) · [媒体](../render.v200.log) · [声音规格](specs/combat-audio/spec.md) |
| 规格 | 同步 5 份正式规格，34 份规格共 170 条要求、227 个场景。全量严格校验 49 项通过，保留已同步变更归档时的重复要求提示。未执行归档 | [校验](../work/FirePea200/validate.log) |
| 边界 | 本机 Studio 测试，演示片使用本次捕获的模型、弹道、镜头和触发时间离线重放。未测手机扬声器、硬件延迟和线上多人环境及音源权限。未上传或发布 | [场景验收](specs/studio-previews/spec.md) |

## V199 火焰射手的炮响和重击

[交付文件和 SHA-256](../V199-firepea.md) · [三档直射](../FirePea-Direct-V199.wav) · [三折贯圈](../FirePea-Impact-V199.wav) · [V198 与 V199 同路线](../FirePea-Compare-V199.wav)

| 检查 | 结果 | 证据 |
| --- | --- | --- |
| 四个入口 | Studio 主场、演示、练习和背包的本地副本与交付文件摘要一致。主场通过本席、旁观和简化模式，展示到胜利。练习通过选角、背包、蓄力、发射、大招和自动攻击。独立背包通过启动、翻页、选卡、详情和退出 | [Studio](../studio-solar-summary.v199.log) · [验证脚本](../studio-verify-v199.ps1) |
| 回归 | 四份 V198 原文件摘要及 V199 各 75 个脚本通过核对。执行另外 47 项回归。四份场景还原旧声音模块后逐字节一致，包含练习入口附加脚本 | [回归](../release.v199.log) · [场景比对](../work/FirePea199/build-check.log) |
| 加载与兼容 | 16 个本地音源成功开始播放。在独立测试模块模拟专属资源不可用，12 个攻击提示均以兼容音源开始播放。各段格式和时长不变。压缩包内 16 个 WAV 与安装脚本逐份校验一致 | [安装](../install.v199.log) · [主场记录](../studio-solar-summary.v199.log) · [压缩包](../work/FirePea199/package-check.log) |
| 力量和时序 | 三档出膛和直击的前 130 毫秒低频均方根分别提高 7.64 和 3.97 dB。三次触墙头 18 毫秒的中低频提高 9.12 至 11.21 dB。三折贯圈的直击比后段爆燃最大 10 毫秒均方根高 3.97 dB。整发峰值 −1.38 dBFS | [原始短音](../audio.v199.log) · [混音及频段](../work/FirePea199/flight-check.log) · [测量方法](../verify-flight-v199.cjs) |
| 媒体和轨迹 | 实测 328 帧目标状态与 328 帧震动、36 次短音、117 条飞行声采样逐项与 V198 相同。解码三段 WAV、MP3 和 MP4 通过 | [回放与解码](../sync.v199.log) · [视频](../FirePea-V199.mp4) |
| 规格 | 同步[战斗声音](specs/combat-audio/spec.md)及[场景验收](specs/studio-previews/spec.md)。34 份正式规格，165 条要求，220 个场景。严格校验 48 项通过。已同步变更保留归档时同名要求的提示，本次未执行归档 | [严格校验](../work/FirePea199/validate.log) |
| 边界 | 视频沿用上一版离线画面，采用本版 Studio 事件离线混音。直射试听按三档顺序剪辑，省略反弹和附加爆燃。未测手机真机、扬声器延迟或线上多人环境及权限。未发布游戏 | [操作和试听说明](../V199-firepea.md) |

## V198 火焰射手的焰冠、彗星与直击

[交付文件和 SHA-256](../V198-firepea.md) · [原速对照](../FirePea-Compare-V198.mp4) · [全场和慢放](../FirePea-Ricochet-V198.mp4) · [声音](../FirePea-Impact-V198.wav)

| 检查 | 结果 | 证据 |
| --- | --- | --- |
| 本机 Studio | 主场、技能演示、练习和背包四份文件与测试副本摘要相同。主场完整、精简、旁观通过，演示播放到胜利。练习选角、背包、满蓄、发射、大招和自动攻击通过。背包启动、翻页、选卡和退出通过 | [四场景](../studio-solar-summary.v198.log) · [验证脚本](../studio-verify-v198.ps1) |
| 脚本和战斗 | 核对四个入口各 75 个脚本和 V197 文件摘要，另 47 项回归通过。30、60、120、240 Hz 校验后坐、横移、短程折返及移动命中，贴墙三折贯圈可在第一个 30 Hz 步内结算 60 点 | [回归](../release.v198.log) · [实弹与变速](../work/FirePea198/tests/solar-surge-v198.txt) · [规格](specs/plant-firepea/spec.md) |
| 焰冠与动作 | 两种模型精度各六簇火焰、四片叶子。30、60、120 帧各测 16 个起始偏移，检查闭眼、前探、回弹。Studio 记录两次满蓄松手至后 100 毫秒连续闭眼，约 133 毫秒睁眼。Blender 输出三组静态姿态 | [模型检查](../model.v198.log) · [动作和光带](../stress.v198.log) · [视图](../FirePea-Atelier-V198.png) · [规格](specs/plant-motion/spec.md) |
| 反弹与命中 | 328 次目标位置和生命采样、36 个声音事件类型与时点对照 V197 相同。第三折前两个间隔视觉中心移动 0.453、2.334。主亮带末帧 2.533。镜头触墙 0.149、33 毫秒后 0.059、直接命中 0.260、延后 100 毫秒 0.150。二人同时三圈档位分别最多 46、16 条光带 | [Studio 采样](../sync.v198.log) · [镜头与转角](../work/FirePea198/tests/solar-camera-v198.txt) · [逐帧](../FirePea-Frames-V198.png) · [规格](specs/combat-visual-feedback/spec.md) |
| 音源和媒体 | 16 段本地音源与旧版均不同，生成校验通过，Studio 加载并开始播放。破风按弹独立，预热后四次测得对象回收约 34 至 50 毫秒，其中两次回收前未采到音量归零。该时间受帧调度影响。离线直击相对爆燃最强 10 毫秒均方根高 4.17 dB。四段视频、两种试听解码通过 | [音源](../audio.v198.log) · [混音](../work/FirePea198/flight-check.log) · [解码](../render.v198.log) · [规格](specs/combat-audio/spec.md) |
| 规格同步 | 同步 5 份正式规格，现行 34 份规格、163 条要求、216 个验收场景。严格校验通过 47 项，保留历史变更已合入的归档提示 | [校验日志](../work/FirePea198/validate.log) |
| 环境边界 | 视频为 Studio 记录驱动的离线重放，省略操作界面。未测真机听感、扬声器延迟、线上多人和线上权限。没有发布或上传 | [场景验收规格](specs/studio-previews/spec.md) |

## V197 火焰射手的后坐与离墙猛冲

[版本说明与场景摘要](../V197-firepea.md) · [三档弹道](specs/plant-firepea/spec.md) · [焰冠与后坐](specs/plant-motion/spec.md) · [镜头与受击](specs/combat-visual-feedback/spec.md) · [战斗音效](specs/combat-audio/spec.md) · [场景](specs/studio-previews/spec.md)

| 检查 | 结果 | 证据 |
| --- | --- | --- |
| 交付场景与本机运行 | 四场景各核对 75 个脚本和 V196 文件摘要，另有 47 项回归通过。四个交付文件与运行副本摘要相符。主场检查本地预测、模型降级、三圈、旁观和减弱动态，练习完成选角、蓄力、松手、大招和自动攻击，展示播放至胜利，背包完成进出 | [检查脚本](../test-v197.ps1) · [51 条通过记录](../release.v197.log) · [Studio](../studio-solar-summary.v197.log) |
| 后坐与短程 | 30、60、120、240 Hz 分别测试静止后坐 5、10、19，环内 2.5、5、9.5，横移保留。触墙结束。三折后与目标相隔 0.2、3、12、28、44 个场地单位时，分别在第 1、2、3、4、5 个 30 Hz 模拟步贯圈，每次只扣 60 点 | [测试](../solar-surge-v197.spec.lua) · [输出](../work/FirePea197/tests/solar-surge-v197.txt) · [大招与操作](../work/FirePea197/tests/solar-game-v197.txt) |
| 变速与碰撞 | 4,824 个采样点，另有四种步长各 10 个静止、10 个移动目标。三次峰值分别为 371.525、438.45、510.9。完整弹道段位移与耗时守恒，静止点相对恒速的时间差最大约 40.57 毫秒。墙角一次折返，继续用完剩余时间 | [弹道](../src/FirePea.luau) · [实测](../work/FirePea197/tests/solar-surge-v197.txt) |
| 射击路线 | 与 V196 同一组输入，均命中 7 次，目标生命 840 降至 664.8。后坐改变位置，末发三折的模拟步从 551、585、615 变为 550、583、614，直击从 626 变为 625。每两个模拟步记录一次画面。35 次原短音的触发时刻最多相差一帧，新增大招末发后坐撞墙一次 | [对照](../work/FirePea197/route.log) · [事件](../sync.v197.log) |
| 火焰与动作 | 完整和精简分别六簇焰冠、四片叶，单部件最多 7,344 个三角面。30、60、120 帧各取 16 个起始偏移检查前探、后坐、回弹，验证余烬脱离。双人同时开火时光带峰值分别为 46 和 16 条 | [网格](../model.v197.log) · [压力](../stress.v197.log) · [绘制](../render.v197.log) · [姿态](../FirePea-Atelier-V197.png) |
| 触墙与命中 | V197 第三折后前五次显示位移为 0.424、2.115、2.479、2.210、1.788 个场景单位。火核形变参与此数值。命中前一帧主尾焰间距从 6.587 增至 7.577。发射方命中时、约 33、67、100 毫秒的镜头偏移为 0.221、0.089、0.018、0.260，约 267 毫秒采样归零。目标头部与其位置的相对偏移在 300 毫秒采样恢复 | [事件对齐图](../FirePea-Frames-V197.png) · [原速及慢放](../FirePea-Ricochet-V197.mp4) · [逐帧校验](../verify-solar-v197.cjs) · [镜头](../work/FirePea197/tests/solar-camera-v197.txt) |
| 声音与混音 | 16 个专属声音均已重剪、安装、校验、在 Studio 启动。末次单发破风独立播放 48 次更新，第三折先收声，播放速率从 0.979 升至 1.725。冷启动首发在两次调度后才观察到对象被回收，间隔约 0.92 秒，预热后四次约 34 至 64 毫秒。此为对象回收时刻，未测扬声器端延迟。2.9 秒离线试听峰值 −2.68 dBFS，所测五段中无低于 −50 dBFS 的 10 毫秒窗口 | [音源](../audio.v197.log) · [本机校验](../work/FirePea197/audio-hash.log) · [声音回收](../studio-solar-summary.v197.log) · [试听](../FirePea-Impact-V197.wav) · [混音](../work/FirePea197/flight-check.log) · [打包](../work/FirePea197/zip.log) |
| 资料与规格 | 四个视频和两种试听格式通过解码核对。同步五份正式规格、索引、沿革和验证记录 | [媒体](../work/FirePea197/media-check.log) · [变更](changes/refine-v197-firepea/tasks.md) · [严格验证](../work/FirePea197/openspec.log) |

视频使用本机 Studio 采集的几何、镜头与声音事件离线渲染。画面与混音受预览环境影响。模型和压力测试使用固定时钟。未测手机真机、线上多人、全角色胜率与线上音频权限。贴墙横穿弹道可能改变命中结果。保留 V196，未发布游戏。

## V196 火焰射手的三档反弹与冲击

[场景、操作与摘要](../V196-firepea.md) · [弹道](specs/plant-firepea/spec.md) · [焰冠与姿态](specs/plant-motion/spec.md) · [镜头与受击](specs/combat-visual-feedback/spec.md) · [声音](specs/combat-audio/spec.md) · [场景](specs/studio-previews/spec.md)

| 检查 | 结果 | 证据 |
| --- | --- | --- |
| 版本和本机运行 | 四场景各核对 75 个内嵌脚本、V195 文件摘要，另有 47 项回归通过。高地、练习、展示与背包运行副本摘要一致。练习完成选角、蓄力、松手、带豆大招、自动攻击。展示播放至胜利，背包完成进出 | [脚本](../test-v196.ps1) · [51 条结果](../release.v196.log) · [Studio](../studio-solar-summary.v196.log) |
| 弹速与碰撞 | 4,824 个采样点。30、60、120、240 帧步长各测 10 个静止和 10 个移动目标。三折峰值分别为 364.1、427.8、496.6。静止点连续时间差上限为 11.907、15.6555、19.404 毫秒。角落只算一次，保留帧内剩余时间，一二档和大招连发不变速 | [测试](../solar-surge-v196.spec.lua) · [输出](../work/FirePea196/tests/solar-surge-v196.txt) |
| 固定对照路线 | V195 与 V196 的 7 次命中、各次撞墙时刻相同，生命从 840 降至 664.8。328 组目标位置和生命、35 次短音触发时刻及所属席位一致。此路线不能代表全部对战，贴墙横穿弹道可能改变结果 | [事件](../work/FirePea196/route.log) · [逐帧](../sync.v196.log) |
| 模型与负载 | 完整、精简各六簇火焰和四片叶，单部件至多 7,344 个三角面。30、60、120 帧各 16 种起始偏移检查前探、后坐与复位。双人满圈时两档光带峰值为 46、16。主场验收还覆盖简化模型、旁观、精简与减弱动态 | [网格](../model.v196.log) · [压力](../stress.v196.log) · [绘制](../render.v196.log) · [姿态](../FirePea-Atelier-V196.png) |
| 离墙与重击 | 30 帧每秒，第三次反弹后到接触有五帧。主尾焰两端间距为 0、1.936、3.708、5.144、6.587，压缩帧保留火核和墙面接触。V195 同一路线命中前为 4.597。发射方在命中、约 33、67、100 毫秒的镜头偏移分别为 0.211、0.078、0.248、0.177，约 233 毫秒归零。300 毫秒采样的受击头部额外偏移已清零 | [对照图](../FirePea-Frames-V196.png) · [核对脚本](../verify-solar-v196.cjs) · [镜头](../work/FirePea196/tests/solar-camera-v196.txt) · [原速与慢放](../FirePea-Ricochet-V196.mp4) |
| 本机音源 | 16 段音源全部重新剪辑，逐一核对文件、压缩包与 Studio 载入启动。每发破风独立，最后一发单轨跨三次借墙、48 次更新，峰值播放速率 1.660。先结束一发时另一发继续。最终一次本机冷启动的首个回收采样约 142 毫秒，预热后四次约 45 至 47 毫秒。检测的是引擎帧内的音量和对象移除，设备可听时延未测 | [音源](../work/FirePea196/audio-hash.log) · [打包](../work/FirePea196/zip.log) · [Studio](../studio-solar-summary.v196.log) · [原始记录](../work/FirePea196/final/solar.log) |
| 回放与试听 | 导出完整演示、对比、近景慢放、全场折返以及 WAV 和 MP3。2.9 秒离线试听峰值为 −2.09 dBFS。所测五段中均无低于 −50 dBFS 的 10 毫秒窗口。第三档命中和贯圈附加爆燃的最强窗口分别始于 10 和 90 毫秒 | [分段测量](../audio.v196.log) · [试听](../FirePea-Impact-V196.wav) · [混音](../work/FirePea196/flight-check.log) · [媒体检查](../work/FirePea196/media-check.log) |
| 规格 | 变更与五份现行规格、索引、沿革和验证对照同步 | [变更](changes/refine-v196-firepea/tasks.md) · [严格检查](../work/FirePea196/openspec.log) |

视频为本机 Studio 事件和几何数据的离线渲染。镜头、着色与混音按预览环境生成。模型姿态、弹道和压力检查按固定时间采样，未测手机真机、线上多人、全角色胜率、扬声器端到端延迟与线上音频权限。保留 V195 交付物，未发布。

## V195 火焰射手的反弹、破风与受击爆燃

[交付、操作和摘要](../V195-firepea.md) · [三档弹道](specs/plant-firepea/spec.md) · [焰冠和动作](specs/plant-motion/spec.md) · [镜头与受击](specs/combat-visual-feedback/spec.md) · [声音](specs/combat-audio/spec.md) · [场景](specs/studio-previews/spec.md)

| 检查 | 结果 | 证据 |
| --- | --- | --- |
| 本机版本 | 四个入口各核对 75 个脚本及对应 V194 文件摘要，46 个回归用例通过。四份场景与本机 Studio 运行副本摘要匹配，展示版回放至胜利，游玩版完成蓄力、松手、带豆大招和自动模式，背包完成进出 | [脚本](../test-v195.ps1) · [输出](../release.v195.log) · [Studio](../studio-solar-summary.v195.log) |
| 姿态与光带 | 两种画质各六簇火焰、四片叶。30、60、120 帧分别用 16 个起始偏移采样前探、后坐、复位。双人满圈下光带分别不超过 46 和 16 条 | [网格](../model.v195.log) · [姿态与压力测试](../stress.v195.log) · [绘制](../render.v195.log) |
| 彗星与受击 | 同轨迹的 328 个位置、生命样本和 35 次短音时刻与 V194 一致。第三折后五帧内可见喷流和加长的尾焰。接触、回落、爆燃时轻档偏移约 0.215、0.115、0.251。附加受击动作消退后模型复位。复查近墙、旁观、减弱和关闭震动 | [逐帧验证](../verify-solar-v195.cjs) · [同轨迹](../sync.v195.log) · [镜头](../work/FirePea195/tests/solar-camera-v195.txt) · [全场慢放](../FirePea-Ricochet-V195.mp4) |
| 声音 | 16 段本机音源全部加载并开始播放。两发气流可分别变调、退出，切旁观停声。末发 48 次更新跨三折，命中终止。在两段原本连续 400 和 370 毫秒低于 −50 dBFS 的区间，新混音的 10 毫秒窗口最低分别为 −35.7 和 −31.0 dBFS | [音源](../audio.v195.log) · [安装](../work/FirePea195/audio-hash.log) · [听感对照测量](../work/FirePea195/flight-check.log) · [测量脚本](../verify-flight-v195.cjs) |
| 导出 | 四份 H.264 视频和 WAV、MP3 均通过解码。近景慢放静音。音效包内 16 个音源与安装脚本的摘要均匹配。Blender 三组姿态共 48 个网格 | [媒体](../work/FirePea195/media-check.log) · [压缩包](../work/FirePea195/zip.log) · [模型](../FirePea-Atelier-V195.png) · [规格检查](../work/FirePea195/openspec.log) |

预览按 Studio 采样离线重绘，省略操作界面。30、60、120 帧均为分时采样。未验证手机真机、线上多人、实机外放延迟和线上音频权限。本地文件未发布。

## V194 火焰射手的三档彗星与爆燃

[交付和操作](../V194-firepea.md) · [弹道](specs/plant-firepea/spec.md) · [造型与动作](specs/plant-motion/spec.md) · [镜头和特效](specs/combat-visual-feedback/spec.md) · [声音](specs/combat-audio/spec.md) · [场景](specs/studio-previews/spec.md)

| 范围 | 复核结果 | 证据 |
| --- | --- | --- |
| 交付与兼容 | 四场景各 75 个脚本，旧版四文件摘要不变，另 46 项回归通过 | [脚本](../test-v194.ps1) · [输出](../release.v194.log) |
| 模型与动作 | 完整和精简各六束火焰、四片叶，测试贴墙后坐、火星脱离及模型回退。Blender 三组静态造型数据与最终采样一致 | [网格](../model.v194.log) · [绘制](../render.v194.log) · [造型摘要](../work/FirePea194/sculpt-check.log) |
| 变向与镜头 | 30、60、120 帧分时采样。三折到命中之间两个 30 帧样本回零，实测轻档受击和爆燃两个采样点约 0.182、0.226。测试近墙、受击、旁观、减弱与关闭 | [镜头](../work/FirePea194/tests/solar-camera-v194.txt) · [同轨迹](../sync.v194.log) |
| 光带上限 | 首轮满圈时第三折丢失扇形喷焰。改为先让装饰光带退让，复测时第 616、618、620 步均能看到扇形喷焰。双人带满圈同时发射仍遵守完整 46、精简 16 条的预算 | [压力测试](../stress.v194.log) · [捕获复核脚本](../verify-solar-v194.cjs) |
| Studio 本机 | 主场、游玩、展示、背包均用交付同版副本。V193 和 V194 的 328 帧目标位置及血量、35 个音效触发点一致。15 个本地音源可加载和启动 | [Studio 汇总](../studio-solar-summary.v194.log) · [安装核对](../work/FirePea194/audio-hash.log) |
| 回放与音效 | 四个视频和两种格式的三折试听完成解码。重剪 11 段音效，保留吸气、满蓄提示和两个大招声音 | [声音窗口](../audio.v194.log) · [解码日志](../work/FirePea194/media-check.log) |

[OpenSpec 严格验证](../work/FirePea194/openspec.log)。不同帧率用固定步长和不同起始相位采样，实际设备帧率、手机真机、线上多人、音频上传权限及扬声器延时未验证。

## V193 火焰射手的三折重击

[交付入口与摘要](../V193-firepea.md) · [技能](specs/plant-firepea/spec.md) · [动作](specs/plant-motion/spec.md) · [镜头](specs/combat-visual-feedback/spec.md) · [音效](specs/combat-audio/spec.md) · [场景](specs/studio-previews/spec.md)

| 范围 | 复核结果 | 证据 |
| --- | --- | --- |
| 脚本和回归 | 四场景各 75 项，四个 V192 摘要一致，46 项用例通过 | [脚本](../test-v193.ps1) · [记录](../release.v193.log) |
| 近墙和低帧率 | 30、60、120 帧各取 17 个起始偏移。触发、转向和接触相隔 14 毫秒仍各自存在。检查直角轨迹残留和到期清除，10 毫秒内三种折射音可先后触发 | [采样](../work/FirePea193/tests/detail.txt) · [用例](../solar-camera-v193.spec.lua) |
| 模型及降级 | 两档各六簇焰冠、四片叶，检查模型加载和回退、双席带环翻滚及后坐 | [网格](../model.v193.log) · [逐帧测试](../render.v193.log) |
| Studio 本地 | 四个场景副本通过。328 帧目标位置及血量、35 个声音触发时刻与 V192 相同。15 个本地音源启动成功 | [Studio](../studio-solar-summary.v193.log) · [事件复核](../sync.v193.log) · [已装音源](../work/FirePea193/audio-hash.log) |
| 视频及声音 | 原速、对比、慢放、WAV 和 MP3 解码完毕。原速试听峰值 −2.4 dB | [媒体检查](../work/FirePea193/media-check.log) · [声音窗口](../audio.v193.log) |

尚未覆盖手机真机、线上多人、实际扬声器延时以及线上音频资源权限。帧率检查使用游戏镜头函数按固定时钟采样，不能用来推断设备帧率。

## V192 烈阳禁环内的翻滚、后坐与贯穿

[交付场景与摘要](../V192-firepea.md) · [火焰射手](specs/plant-firepea/spec.md) · [动作](specs/plant-motion/spec.md) · [命中](specs/combat-visual-feedback/spec.md) · [音效](specs/combat-audio/spec.md) · [场景](specs/studio-previews/spec.md)

| 项目 | 复核方法与结果 |
| --- | --- |
| 环内位移 | [初始故障](../work/FirePea192/before.log) 定位到旧版第 548 行。新 [FirePeaFX](../src/FirePeaFX.luau) 同帧返回有效环心。[绘制用例](../solar-render-v192.spec.lua) 驱动真实蓄力、发射和翻滚，三个视角分别检查一至三圈下的 53 帧翻滚和三层时的 10 帧后坐，逐帧验证拖痕出现和清除。[结果](../render.v192.log) |
| 模型 | [焰冠路径](../solar-guides-v192.py) · [焰冠与材质](../src/FlameCrown.luau) · [姿态](../src/GardenCast.luau) · [眼部](../src/GardenSkin.luau)。完整和精简包含可替换部件分别为 36 和 24 批，单批最多 7344 个三角面，六簇火焰与四片叶的顶点、索引和透明值检查通过。[网格记录](../model.v192.log) |
| 火圈、触发和终结 | [战斗演出](../src/PlantShow.luau) 和 [回放流程](../review-solar-v192.ps1)。[实测事件](../sync.v192.log) 与 V191 的 328 帧目标坐标及生命记录、35 个声音事件的名称和时间相同，7 个连续采样帧的回流均为 6 道，相邻间隔 60 度。光带同时启用峰值为完整 46 条、精简 16 条。保留 [V191](../V191-firepea.md) 的战斗模拟。 |
| 音效 | [处理脚本](../solar-sfx-v192.cjs) 支持 `--verify`。本机 [15 份音源核对](../work/FirePea192/audio-hash.log) 成功，原始音源最强 10 毫秒窗口见 [测量结果](../audio.v192.log)。贯圈附加重音从 250 毫秒提前至 70 毫秒。[视频和试听](../work/FirePea192/media-check.log) 完整解码，原速视频、对比和 WAV 峰值均为 −2.6 dB。 |
| Studio | [测试入口](../studio-regression-v192.ps1) · [最终日志](../studio-solar-summary.v192.log)。高地、练习、展示和背包四份副本与交付摘要一致。主场实测挂环位移、模型回退、音效、两侧贴墙和旁观，展示走完终结和胜利，练习完成选角、蓄力、释放、大招和自动，背包完成翻页、查看与退出。 |
| 回归 | [测试脚本](../test-v192.ps1) 的 `-Suite` 通过 4 个场景核对与 45 项回归。[结果](../release.v192.log) · [正式规格](../work/FirePea192/specs.log) 34 项 · [严格校验](../work/FirePea192/openspec.log) 41 项。 |

本次更新 5 项能力，新增 5 条要求和 7 个验收场景。旧版已同步的增量仍保留归档提示。Studio 测试在本机副本进行，预览以采样数据离线绘制。尚未在手机真机或公网进行验证。

## V191 六芒火环与分层爆燃

[版本说明和四份 SHA-256](../V191-firepea.md) · [火焰射手](specs/plant-firepea/spec.md) · [造型与动作](specs/plant-motion/spec.md) · [命中](specs/combat-visual-feedback/spec.md) · [音效](specs/combat-audio/spec.md) · [场景](specs/studio-previews/spec.md)

| 核对项 | 结果与复验入口 |
| --- | --- |
| 火冠与模型 | [Blender 焰冠](../FirePea-Crown-V191.blend) 的六条曲线用于[焰冠生成](../src/FlameCrown.luau)。[完整与精简网格检查](../model.v191.log) 分别通过 36、24 个批次，包括可替换的姿态。单部件最多 7344 个三角面。[Blender 预览](../FirePea-Atelier-V191.png) 单独分离脸部和炮口的反面描边材质。 |
| 六芒外圈、折返与受击 | [战斗事件](../src/FirePea.luau) 提供接触点，[绘制](../src/FirePeaFX.luau) 分开处理表面火星、贯穿和余烬。[用例](../solar-render-v191.spec.lua) 和 [日志](../render.v191.log) 覆盖一至三圈、双方同时挂环、六芒边界、旁观、清除、贴墙、精简和音效听众。 |
| 声音与场景入口 | [音效脚本](../solar-sfx-v191.cjs) · [声部时长](../audio.v191.log) · [安装校验](../work/FirePea191/audio-hash.log)。Studio 确认 15 个音源加载并启动。初测发现旧别名尝试读取 V74，已在 [CourtAudio](../src/CourtAudio.luau) 等入口修正并复测。 |
| 本地 Studio | [四场景脚本](../studio-regression-v191.ps1) · [最终记录](../studio-solar-summary.v191.log)。按最终文件的 SHA-256 核对副本。主场覆盖完整建模、模型回退、三层、精简、观战与两侧贴墙。练习验证选角、蓄放、大招和自动。展示走完击败和胜利，背包验证翻页、查看火焰射手和退出。 |
| 回放和试听 | [生成流程](../review-solar-v191.ps1) · [事件核对](../sync.v191.log) · [解码和峰值](../work/FirePea191/media-check.log)。两次主场的姿态、目标、光带、特效部件和声音逐条计数一致，328 帧、35 次音效、最高同时 39 条光带。原速视频峰值 −2.9 dB，贯圈 WAV 峰值 −3.0 dB。 |
| 构建与回归 | [测试脚本](../test-v191.ps1) 带 `-Suite` 核对每场景 75 个脚本、V190 场景哈希与 45 项回归。[结果](../release.v191.log) 共 49 项通过。[正式规格](../work/FirePea191/specs.log) 34 项，[严格验证](../work/FirePea191/openspec.log) 含 6 项变更共 40 项。 |

V191 给 5 项能力的 7 条要求补充了 7 个场景。V190 未归档变更的 5 个同名要求在归档时会整段替换，已保留[原增量文件](../work/FirePea191/v190-before-sync)并把 5 个待合并段与当前规格对齐。V190 待测状态和历史游戏文件不变。预览使用 Studio 事件及姿态在本机离线渲染，未验证手机真机、互联网联机和线上声音资源。

## V190 火焰射手的模型、弹体与声音

[版本说明与场景校验值](../V190-firepea.md) · [三档与借墙](specs/plant-firepea/spec.md) · [姿态](specs/plant-motion/spec.md) · [命中](specs/combat-visual-feedback/spec.md) · [声音](specs/combat-audio/spec.md) · [场景](specs/studio-previews/spec.md)

| 范围 | 核对记录 |
| --- | --- |
| 角色与网格 | [FlameCrown](../src/FlameCrown.luau)、[GardenCast](../src/GardenCast.luau) 经 [脚本](../solar-mesh-v190.cjs) 构建完整和精简两种模型，各含六簇火焰与四片叶，单部件最多 7344 个三角面。[网格检查](../model.v190.log) 及 [同机位对比](../FirePea-Model-V190.png) |
| 近墙、直接命中和回收 | 修复 [FirePeaFX](../src/FirePeaFX.luau) 首帧拖尾长度提前读取。新增 [离线绘制检查](../solar-render-v190.spec.lua) 在真实模拟上使用简化渲染对象，检查三档、两端贴墙、正常与精简画质、光带宽度与回收。[结果](../render.v190.log) |
| 出膛、反弹与命中音 | [合成 13 音源](../solar-sfx-v190.cjs)，[本机安装](../install-studio-audio.ps1) 使用 `-OnlySolar`，经 [CourtAudio](../src/CourtAudio.luau) 预加载。[安装校验](../work/FirePea190/audio-hash.log) 和 [时长与起音](../audio.v190.log) |
| 战斗与回放 | [移动回放](../solar-replay-v190.cjs) 复用身体姿态与新模型标定，调用 V190 战斗、火冠及特效源，7 次命中，840 生命目标剩余 664.8。328 帧，29 次短音触发，最高 43 条火焰光带。[记录](../sync.v190.log) 与 [媒体解码](../work/FirePea190/media-check.log) |
| 构建、回归与规格 | [检查脚本](../test-v190.ps1) 的 `-Suite` 核对四份场景、V189 校验值和 45 项回归。[结果](../release.v190.log) · [正式规格](../work/FirePea190/specs.log) · [严格校验](../work/FirePea190/openspec.log) 通过 39 项，含 34 份正式规格和 5 项变更。V189 的增量已同步，保留归档提示。 |

[初次 Studio 检查](../studio-solar-summary.v190.log) 通过高精度模型、默认兼容回退及 13 个本机声音加载和启动，渲染发现三档首帧错误。修复后的离线检查通过。后台 Studio 的自动审批重试超时，最终四个场景未完成 Studio 全流程复测。[复测脚本](../studio-regression-v190.ps1) 保留运行错误检查。未进行手机实机或公网验证。

## V189 火焰射手

[交付与 SHA-256](../V189-firepea.md) · [玩法](specs/plant-firepea/spec.md) · [姿态](specs/plant-motion/spec.md) · [受击](specs/combat-visual-feedback/spec.md) · [声音](specs/combat-audio/spec.md) · [场景](specs/studio-previews/spec.md)

| 复核范围 | 本次执行及结果 |
| --- | --- |
| 连续减速和实际后坐 | [FirePea](../src/FirePea.luau)、[Combat](../src/Combat.luau)、[Harvest](../src/Harvest.luau) 经 [60 步对照](../movement.v189.log) 和 [自动用例](../solar-v189.spec.lua) 核验。三档顺向位移的最大反向距离为 2.83、6.89、12.96。静止 4、8、14，横移保留，火圈内减半，近墙只触发一次后坐接触 |
| 动作、弹道、受击与音效 | [FlameCrown](../src/FlameCrown.luau)、[GardenCast](../src/GardenCast.luau)、[FirePeaFX](../src/FirePeaFX.luau)、[GardenFX](../src/GardenFX.luau)、[ImpactFeedback](../src/ImpactFeedback.luau) 经 [Studio 检查](../studio-solar-v189.spec.luau) 复核。完整、精简和旁观均命中 7 次，目标生命由 840 降到 664.8，最大三圈。曲线同时启用峰值为 17、16、16，三种模式均能显示折点、压缩、灼痕和贯圈，瞄准辅线只在本席出现 |
| 四份场景与回归 | [测试脚本](../test-v189.ps1) 使用 `-Suite`。[48 项通过](../release.v189.log) 含四份场景共用源及 V188 摘要核对，另有 44 项自动回归。每份 75 个脚本，旧版场景保留 |
| Studio 入口 | [检查脚本](../studio-check-v189.ps1) 分别以 solar、practice、bag、stage 运行场景副本。[四组通过](../studio-solar-summary.v189.log)，含练习发射和模式切换、背包、[移动演示](../preview-show.luau) 的双折、三圈与三折终结 |
| 影像复核 | [生成脚本](../review-solar-v189.ps1) 以 Studio 的姿态与光带控制点记录生成 [原速](../FirePea-V189.mp4)、[慢放](../FirePea-Slow-V189.mp4) 及 [六帧图](../FirePea-Combat-V189.png)。原速 328 帧，30 帧每秒，49 个短音触发点。离线场地、光照及混音与实机有差异 |

[严格校验记录](../work/FirePea189/openspec.log) 共 34 份正式规格、4 个活动变更，38 项通过。五项新增要求已同步至正式页，保留活动变更以便核查，校验日志中的重复新增提示与后续归档有关。

尚未实测手机、低端硬件和公网多人。精简画质来自 Studio 开关，统计峰值限本次演示。未测试新移速和后坐对各角色胜率的影响。

## V188 永夜白昼

模型与规范见 [交付说明](../V188-frost.md)、[外观](specs/plant-skins/spec.md)、[寒冰射手](specs/plant-frost/spec.md) 和 [四版入口](specs/studio-previews/spec.md)。保留 V187 冻结记录。

| 复核范围 | 本次执行及结果 |
| --- | --- |
| 打包与战斗回归 | [test-v188.ps1 -Suite](../test-v188.ps1) · [四份场景与 44 项回归通过](../release.v188.log)，含 V187 文件校验与火焰豌豆 |
| 三层羽饰和模型 | [重新加载工程](../V188-review/check-atelier.log) · 白昼与永夜各 23 个姿势网格，12 条曲线再导出，492 个截面与 GardenSkin 相同 |
| Studio | [七组记录](../studio-frost-summary.v188.log) · 两形态、展示、练习、换装、移动端预设、动态网格拒绝通过 |
| 命中和终结 | [时序测试](../frost-sync-v188.spec.cjs) · [两形态通过](../sync.v188.log) · 核对 0.3 秒失温、冰羽数量、冰镜、换位、1.10 秒主冲击与分支冰纹 |

[OpenSpec 严格校验](../V188-review/openspec.v188.log) 通过 34 份正式规格与 3 个活动变更。移动端使用 Studio 预设与故障注入。真实手机的帧率、内存和公网多人压力仍待验证。

## V187 基准复核

- 运行项目 `test-v187.ps1 -Suite` 的场景比对和全套逻辑检查。为保留原始日志，这次只在内存中重定向输出目录至 `work/V187-spec-review/`，工程内的测试脚本和旧报告未修改。
- 主场、练习、背包、展示四份 V187 文件均通过工程脚本的检查。每份场景含 75 个脚本项，共用源按脚本映射比对。练习版的服务端检查共用前缀，背包版允许自动打开开关，展示客户端使用 `preview-show.luau`。V186 四份文件与原记录的摘要一致。
- 44 组回归通过，含确定性回放对照与两项反馈模式。复核了 V187 主场十块内场的位置和尺寸。规格场景是可执行的验收条件，不能将其数量当作本次已自动执行的测试数。
- 旧版 Studio 画面、音频、多人模拟等结果仅沿用各自记录。本次没有重新启动 Studio 逐场试玩，也没有进行公网双人或真机触控、振动、混音试听验收。跨服拥有和存档仍以现有接口范围为限。

### 本次通过的 44 组检查

`audio`、`backpack`、`coconut`、`combat`、`court-view`、`courts`、`double-bean-v184`、`dragon-feedback`、`dragon-wall`、`dragon`、`drones`、`feel`、`frost-bean-v183`、`frost-body-v167`、`frost-five-v173`、`frost-glacier-v176`、`frost-impact-v169`、`frost-priority-v180`、`frost-swan-v177`、`frost-swap-v174`、`frost-trio-v180`、`frost-v170`、`frost-veil-v182`、`frost-winter-v177`、`garden`、`melon`、`model`、`nut-aegis-v185`、`nutguard`、`pace`、`rain`、`replay-v66`、`roster`、`serpent`、`shape`、`shard-feedback`、`shards`、`solar-v187`、`spiral-v118`、`spray`、`squad`、`steer`、`storm`、`ultimate-v115`。

## 正式页与工程入口

源码列对应项目 `src/<名称>.luau`，测试列对应根目录 `<名称>.spec.lua`。以 `studio-` 开头的文件扩展名为 `.spec.luau`，列作历史或人工复核入口。两项 `-feedback` 是 `court-view.spec.lua` 的同名双横线参数。原型的名册测试用于核对排除条件。测试列给出相关入口，部分显示、交互及边界案例需在 Studio 复验。文档包仅包含文档和规范引用的对照图，工程脚本与场景在原项目中。

### 名册与数值口径

| 正式页 | 源码 | 相关测试入口 | 补充记录 |
| --- | --- | --- | --- |
| [出战名册、生命与价格](specs/plant-roster/spec.md) | `Harvest`、`Combat`、`PlantBook` | `roster`、`pace`、`garden` | [157](../V157-gameplay.md)、[183](../V183-frost.md)、[184](../V184-double.md)、[187](../V187-firepea.md) |

### 八株可玩植物

| 正式页 | 源码 | 相关测试入口 | 补充记录 |
| --- | --- | --- | --- |
| [豌豆射手与撒豆成兵](specs/plant-peashooter/spec.md) | `Combat`、`PeaSquad`、`PeaFive`、`CandyPea`、`PlantShow` | `squad`、`combat`、`court-view` | [99](../V99-squad.md)、[101](../V101-squad.md)、[131](../V131-citron.md)、[137](../V137-candy.md) |
| [双发射手与三相浮游炮](specs/plant-repeater/spec.md) | `Combat`、`DoubleDrones`、`DoubleFive`、`AceCards`、`DuelHud` | `double-bean-v184`、`drones`、`combat` | [102](../V102-drones.md)、[105](../V105-drones.md)、[138](../V138-double.md)、[149](../V149-ace.md)、[184](../V184-double.md) |
| [坚果墙与三相护体](specs/plant-wallnut/spec.md) | `Combat`、`OrbEffects`、`PlantShow`、`DuelHud` | `nutguard`、`nut-aegis-v185`、`combat` | [123](../V123-guard.md)、[124](../V124-guard.md)、[185](../V185-nut.md) |
| [西瓜投手与爆裂瓜雨](specs/plant-melon/spec.md) | `Combat`、`Melon`、`MelonStorm`、`MelonRig` | `melon`、`rain`、`storm` | [106](../V106-rain.md)、[107](../V107-rain.md)、[111](../V111-effects.md)、[115](../V115-ultimates.md) |
| [火龙草与炎龙逐珠](specs/plant-snapdragon/spec.md) | `Harvest`、`Combat`、`EmberSerpent`、`SerpentFX`、`Dragon`、`TorchFive` | `dragon`、`dragon-wall`、`dragon-feedback`、`serpent`、`ultimate-v115` | [108](../V108-serpent.md)、[109](../V109-serpent.md)、[110](../V110-serpent.md)、[112](../V112-serpent.md)、[113](../V113-serpent.md)、[114](../V114-serpent.md)、[115](../V115-ultimates.md)、[155](../V155-torch.md) |
| [椰子炮与螺旋破城炮](specs/plant-coconut/spec.md) | `Harvest`、`Coconut`、`Combat`、`Spiral`、`SpiralFX` | `coconut`、`shards`、`shard-feedback`、`spiral-v118` | [116](../V116-spiral.md)、[117](../V117-spiral.md)、[118](../V118-spiral.md)、[119](../V119-spiral.md)、[120](../V120-spiral.md)、[125](../V125-coconut.md) |
| [寒冰射手与霜镜双生](specs/plant-frost/spec.md) | `Frost`、`Harvest`、`Combat`、`FrostFX`、`PlantBook`、`Duel.client` | `frost-v170`、`frost-bean-v183`、`frost-swap-v174`、`frost-impact-v169`、`frost-five-v173`、`frost-body-v167`、`frost-winter-v177`、`frost-glacier-v176`、`frost-swan-v177`、`frost-priority-v180`、`frost-trio-v180`、`frost-veil-v182` | [159](../V159-frost.md)、[167](../V167-frost.md)、[169](../V169-frost.md)、[170](../V170-frost.md)、[173](../V173-frost.md)、[174](../V174-frost.md)、[176](../V176-frost.md)、[177](../V177-frost.md)、[180](../V180-frost.md)、[182](../V182-frost.md)、[183](../V183-frost.md)、[186](../V186-frost.md) |
| [火焰豌豆射手与烈阳禁环](specs/plant-firepea/spec.md) | `FirePea`、`FirePeaFX`、`Combat`、`Harvest`、`Duel.client` | `solar-v187`、`roster`、`backpack` | [187](../V187-firepea.md) |

### 五株保留原型

| 正式页 | 源码 | 相关测试入口 | 补充记录 |
| --- | --- | --- | --- |
| [小喷菇的保留原型](specs/plant-puff/spec.md) | `Harvest`、`Combat` | `roster`、`combat` | 保留分支 |
| [卷心菜投手的保留原型](specs/plant-cabbage/spec.md) | `Harvest`、`Combat` | `roster` | 保留分支 |
| [回旋镖射手的保留原型](specs/plant-bloomerang/spec.md) | `Harvest`、`Combat` | `roster` | 保留分支 |
| [玉米投手的保留原型](specs/plant-corn/spec.md) | `Harvest`、`Combat` | `roster` | 保留分支 |
| [菜问的保留原型](specs/plant-boxer/spec.md) | `Harvest`、`Combat` | `roster` | 保留分支 |

### 对局流程与共享战斗机制

| 正式页 | 源码 | 相关测试入口 | 补充记录 |
| --- | --- | --- | --- |
| [报名、配对、开球与退场](specs/match-session/spec.md) | `Duel.server`、`Duel.client`、`ShowTiming`、`SunLeague` | `garden`、`courts` | [157](../V157-gameplay.md)、[183](../V183-frost.md) |
| [组队、公共卡与补卡](specs/match-draft/spec.md) | `SunLeague`、`Duel.server`、`Duel.client`、`GardenUI` | `garden`、`roster` | [157](../V157-gameplay.md)、[187](../V187-firepea.md) |
| [阳光、部署、继承与整场胜负](specs/round-economy/spec.md) | `SunLeague`、`Combat`、`Duel.server`、`Duel.client` | `garden`、`pace` | [157](../V157-gameplay.md)、[183](../V183-frost.md)、[187](../V187-firepea.md) |
| [运动、碰撞、伤害与小局结算](specs/arena-combat/spec.md) | `Combat`、`Harvest`、`Duel.server`、`CourtView` | `combat`、`pace`、`courts`、`replay-v66`、`feel` | [66](../V66-tests.md)、[157](../V157-gameplay.md)、[183](../V183-frost.md)、[187](../V187-firepea.md) |
| [战斗资源、限制状态与解除](specs/battle-items/spec.md) | `Combat`、`Harvest`、`Frost`、`FirePea`、`Spiral` | `combat`、`nutguard`、`nut-aegis-v185`、`dragon-wall`、`drones`、`solar-v187` | [115](../V115-ultimates.md)、[123](../V123-guard.md)、[125](../V125-coconut.md)、[183](../V183-frost.md)、[185](../V185-nut.md)、[187](../V187-firepea.md) |
| [能量豆与无豆分支](specs/energy-bean/spec.md) | `Combat`、`Harvest`、`Duel.server`、`Duel.client`、`Frost` | `ultimate-v115`、`frost-bean-v183`、`double-bean-v184`、`nut-aegis-v185`、`solar-v187` | [115](../V115-ultimates.md)、[183](../V183-frost.md)、[184](../V184-double.md)、[185](../V185-nut.md)、[187](../V187-firepea.md) |
| [瞄准、开火、转向与快捷键](specs/player-controls/spec.md) | `Duel.client`、`Duel.server`、`DuelHud`、`Combat`、`CourtView` | `steer`、`feel`、`combat`、`solar-v187`、`frost-swap-v174` | [157](../V157-gameplay.md)、[174](../V174-frost.md)、[183](../V183-frost.md)、[185](../V185-nut.md)、[187](../V187-firepea.md) |
| [人机练习、难度与决策](specs/bot-battle/spec.md) | `GardenBot`、`SunLeague`、`GardenUI`、`Duel.server` | `garden`、`steer`、`solar-v187`、`frost-v170` | [157](../V157-gameplay.md)、[183](../V183-frost.md)、[185](../V185-nut.md)、[187](../V187-firepea.md) |
| [旁观与场次隔离](specs/spectator/spec.md) | `Duel.server`、`CourtView`、`Duel.client`、`CourtAudio` | `court-view`、`courts`、`replay-v66` | [157](../V157-gameplay.md)、[187](../V187-firepea.md) |

### 背包与成长

| 正式页 | 源码 | 相关测试入口 | 补充记录 |
| --- | --- | --- | --- |
| [背包、图鉴与拥有记录](specs/plant-inventory/spec.md) | `PlantArchive`、`PlantBook`、`PlantBag`、`Duel.server` | `backpack`、`roster`、`studio-bag-v187` | [126](../V126-bag.md)、[127](../V127-bag.md)、[128](../V128-pea.md)、[129](../V129-test.md)、[187](../V187-firepea.md) |
| [经验、阶级与品质](specs/plant-progression/spec.md) | `PlantBook`、`PlantArchive`、`PlantBag`、`Duel.server` | `backpack`、`roster`、`pace` | [126](../V126-bag.md)、[129](../V129-test.md)、[157](../V157-gameplay.md)、[187](../V187-firepea.md) |
| [外观、形态与特效开关](specs/plant-skins/spec.md) | `PlantBook`、`PlantWear`、`PlantBag`、`GardenCast`、`GardenFX`、`CandyPea`、`AceWear`、`FrostFX` | `backpack`、`model`、`frost-winter-v177`、`frost-veil-v182` | [128](../V128-pea.md)、[134](../V134-candy.md)、[137](../V137-candy.md)、[139](../V139-double.md)、[149](../V149-ace.md)、[155](../V155-torch.md)、[173](../V173-frost.md)、[186](../V186-frost.md) |

### 花园与场地

| 正式页 | 源码 | 相关测试入口 | 补充记录 |
| --- | --- | --- | --- |
| [宅邸、交通与花印](specs/garden-exploration/spec.md) | `GardenLife.client`、`MeadowCover.client`、`Duel.server`、`Duel.client` | `courts`、`garden` | [高地汇编](../Highlands.md) |
| [庭院布置、赛场尺寸与标识](specs/garden-court-visuals/spec.md) | `Combat`、`Duel.server`、`Duel.client`、`CourtSurface`、`CourtPath` | `courts`、`court-view` | [88](../V88-models.md)、[157](../V157-gameplay.md) |

### 模型、特效、声音和版本入口

| 正式页 | 源码 | 相关测试入口 | 补充记录 |
| --- | --- | --- | --- |
| [植物造型、动作与模型降级](specs/plant-motion/spec.md) | `PlantModels`、`PlantMotion`、`PlantFace`、`PlantShape`、`GardenCast`、`PlantWear` | `model`、`shape`、`frost-body-v167`、`spray` | [88](../V88-models.md)、[89](../V89-models.md)、[90](../V90-models.md)、[91](../V91-models.md)、[128](../V128-pea.md)、[156](../V156-torch.md)、[167](../V167-frost.md)、[186](../V186-frost.md)、[187](../V187-firepea.md) |
| [弹道、命中、血条与反馈](specs/combat-visual-feedback/spec.md) | `PlantEffects`、`ImpactFeedback`、`CourtView`、`Duel.client`、`DuelHud`、`DisplaySettings` | `feel`、`court-view`、`replay-v66`、`shard-feedback`、`frost-impact-v169`、`solar-v187` | [66](../V66-tests.md)、[111](../V111-effects.md)、[130](../V130-shot.md)、[169](../V169-frost.md)、[187](../V187-firepea.md) |
| [战斗声音、混音与听众](specs/combat-audio/spec.md) | `CourtAudio`、`PlantEffects`、`CourtView` | `audio`、`feel`、`shard-feedback`、`dragon-feedback` | [119](../V119-spiral.md)、[120](../V120-spiral.md)、[132](../V132-audio.md)、[133](../V133-mix.md)、[137](../V137-candy.md)、[149](../V149-ace.md)、[186](../V186-frost.md)、[187](../V187-firepea.md) |
| [入场、终结、胜利与跳过](specs/match-presentation/spec.md) | `ShowTiming`、`PlantShow`、`ShowEffects`、`CourtView`、`Duel.server` | `replay-v66`、`court-view`、`ultimate-v115`、`solar-v187` | [121](../V121-finish.md)、[122](../V122-victory.md)、[157](../V157-gameplay.md)、[186](../V186-frost.md)、[187](../V187-firepea.md) |
| [画质、操作辅助与减弱动态效果](specs/display-settings/spec.md) | `DisplaySettings`、`DisplayPanel`、`Duel.client`、`CourtView`、`ImpactFeedback` | `feel`、`court-view` | [132](../V132-audio.md)、[157](../V157-gameplay.md)、[187](../V187-firepea.md) |
| [主场、练习、展示与背包入口](specs/studio-previews/spec.md) | `Duel.server`、`Duel.client`、`PlantBag`、`Combat` | `solar-v187`、`studio-practice-v187`、`studio-solar-v187`、`studio-stage-v187`、`studio-bag-v187` | [129](../V129-test.md)、[157](../V157-gameplay.md)、[187](../V187-firepea.md) |

## 后续更新时的回归顺序

1. 从受影响的植物、共用系统和入口挑出应复核的用例。对数值改动比较配置与实际开球结果，对状态改动覆盖触发、失效、受控、跨局和双方镜像。
2. 说明测试环境，记录本次实际执行的脚本、例外和结果。保留旧版本的原始证据。改动界面、模型或声音时分别核对选卡、局内、旁观、试战和回退条件。
3. 复查正式规格、索引计数和新版本记录。运行 `openspec validate --all --strict`。完成的增量同步进入正式页，归档快照用于回查当时行为。
