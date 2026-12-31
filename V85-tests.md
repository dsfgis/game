# V85 战斗美术优化

[正式工程](PlantDuel-Highlands-V85.rbxlx)　[练习场](PlantDuel-V85-Practice.rbxlx)　[演示场](PlantDuel-V85-Showcase.rbxlx)　[源码与本地工程包](Highlands-V85-Sources.zip)

![六株植物的战斗模型近景](V85-Court.png)

预览从 Roblox Studio 采集六株植物的部件位置、姿态、大小和颜色，结合项目内的网格与草坪贴图离线渲染。为了便于比较，六株植物并排展示，使用单独的相机和灯光。游戏内仍是两株对战，带血条、瞄准标志和场地标线。

## 画面变化

- [V84 草地](V84-Meadow.png)和[V85 草地](V85-Meadow.png)使用相同的 896 × 640 分辨率。新草坪包含 18 组场边花草，场中保留细草纹，明暗交界采用渐变。亮度按像素对 sRGB 通道加权，平均值由 161.61 调至 157.09。场景灯光、曝光和路面保持原样。
- 豌豆、双发、坚果和西瓜的战斗网格增加冷暖过渡，豌豆的脸与嘴沿用同一个高度计算颜色。火龙草和椰子炮保留原模型配色，受击时分别由颈部、鳍片和炮身、裙叶作出反应。六株植物复用原有的三层脚下阴影，腾空时阴影保留在地面并缩小。
- 普通命中根据受击植物区分材质。西瓜出现红色果肉和绿皮，椰子出现浅色椰肉和棕色碎壳，火龙草出现橙红碎叶。灼烧跳伤显示小号数字，无额外汁液喷溅。普通汁液在空中消失，大西瓜原有的减速区域保留。
- 植物头顶血条加入四分刻度，琥珀色短暂保留刚损失的生命，约 0.28 秒内回落。受击回弹按轻重区分，生命降至 38% 以下时逐渐加强疲态。显示设置中的「减少闪烁」会关闭新增的伤害拖影、喘息与二次回弹。

## 测试

[工程差异](art.v85.log)确认正式场仅修改五个客户端脚本和草坪数据。其他 33 个脚本与 V84 相同，包括战斗模拟、服务端、AI、选卡和阳光经济。[自动化回归](test.v85.log)覆盖六种植物、地图、操控、伤害、继承与 16 组基础战斗回放。

| Roblox Studio 测试 | 核对内容 |
| --- | --- |
| [六株植物专项](studio-polish.v85.log) | 分层阴影、生命刻度、伤害回落、低血量动作、材质与粒子回收 |
| [场地与命中](studio-surface.v85.log) | 10 个场地共享一张贴图，中心、边缘和花芯取样，普通喷溅无残留 |
| [客户端表现](studio-visual.v85.log) | 模型、选卡、瞄准、命中、世界血条与顶部面板同步 |
| [练习场](studio-quickplay.v85.log) | 手动与自动射击、返回花园 |
| [火龙草](studio-dragon.v85.log)与[椰子炮](studio-coconut.v85.log) | 伤害、动作、声画时点、恢复、镜头、清理 |
| [兼容模型](studio-fallback.v85.log) | 模拟网格不可用时两株新植物的替代模型与动作 |
| [演示场](studio-showcase.v85.log) | 入场、攻击、斩杀、自动轮播与手动切换 |
| [正式场完整单局](studio-pace.v85.log) | 3 级 AI 西瓜投手对豌豆射手，第 20 秒核对血量，36.37 秒击倒，结算和再战通过 |

测试在本机 Studio 和脚本环境中完成。未在手机真机上测帧率，未发布到 Roblox。

## 复测

在 PowerShell 7 中依次运行 `./build.ps1`、`./preview-practice.ps1` 和 `./preview-show.ps1`。配置 Fengari CLI 后运行 `./test-v85.ps1`。配置本机 Studio 和音效后可运行 `./test-v85.ps1 -StudioOnly -Studio surface,visual,polish,quickplay,dragon,coconut,fallback,showcase,pace`。

草坪图和近景图用项目现有的 Wasmoon 和 FFmpeg 依赖生成。安装依赖时使用 `npm ci --prefix .v74-tools` 和 `npm ci --prefix .v76-tools`，随后运行 `node meadow-v85.cjs 84 85` 和 `node review-v85.cjs`。近景图读取专项测试日志。

| 本地工程 | SHA256 |
| --- | --- |
| PlantDuel-Highlands-V85.rbxlx | F4293782E60CA6B43D60587C58D360F5FACEE1DA561B6313290D2805C7A4F6A0 |
| PlantDuel-V85-Practice.rbxlx | 049A7AD23013B49DE48DA52DD577211950F1FF1D888B34F689A24F12016409C7 |
| PlantDuel-V85-Showcase.rbxlx | 87A4B59BABFA56DE7A4D1FCDA5043D142F5599A39C0E2DD78087189B77F33207 |
