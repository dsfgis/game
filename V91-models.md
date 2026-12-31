# V91 六株植物的上色、轮廓与表情

[练习场](PlantDuel-V91-Practice.rbxlx) · [正式工程](PlantDuel-Highlands-V91.rbxlx) · [演示场](PlantDuel-V91-Showcase.rbxlx)

## 先看两个距离

近景上排为 V90，下排为 V91。两排分别读取各自打包的网格和 Studio 采集的姿态，使用同一组预览光源。

![六株近景对照](V91-Comparison.png)

[正常对战距离对照](V91-Distance.png) · [庭院合照](V91-Garden.png) · [四视图与受力姿态](V91-Views.png) · [9 秒移动与急停](V91-Sway.mp4)

## 实战表情

下图从上到下依次为待机、攻击或格挡、受击。每株保持相同的朝向，按 1280 × 720 的战斗镜头在场地中央投影，截取 224 × 224 像素，未放大单株。另有[左右侧面、斜面、正面和两种动作的完整 42 帧](V91-Portraits.png)。

![六株三种状态](V91-Expressions.png)

| 植物 | 表面和轮廓 | 表情 |
|---|---|---|
| 豌豆射手 | 额头两段弧形亮色，脸颊过渡到冷绿下颌。嘴沿有一圈深浅变化的折边 | 正对镜头时眼睛顺脸颊上移，减少嘴沿遮挡 |
| 双发射手 | 叶冠和底叶沿叶脉分出亮边、暗边，保留偏冷绿色 | 眉头压低，眉梢收窄，补上青绿虹膜和眼神光 |
| 坚果 | 用蜂蜜色和深棕色区分壳沟两侧，保留原有受损缺口 | 扩大瞳孔，格挡时弯眼，受击时闭眼并隐藏眼白及高光 |
| 椰子加农炮 | 将壳纹分组，在切口和底叶处加深收边 | 瞳孔随眼窝朝前上方转动，蓄力和复位保留原有眯眼节拍 |
| 西瓜投手 | 深色瓜纹外沿加入断续嫩黄绿亮边，脸颊保留暖色 | 眉毛沿同一弧面弯曲，投掷压缩时不再分成三段 |
| 火龙草 | 鳞片、叶鳍、角根使用不同宽度的明暗边 | 金色眼睛朝吻部转动，正面抬眉，蓄能时眉头下压 |

笔触在客户端构建网格时写入顶点色，随模型一起运动。轮廓沿用 Roblox 的单层彩色描边，局部粗细感来自模型上的色带。保留 V90 的草地、曝光和场景灯光。椰子炮与火龙草各多缓存一份战斗眼部网格，每株在场时仍只显示一份眼睛。若只有新眼部网格创建失败，保留精细头部并使用原卡面眼睛。

## 验证说明

- [三份工程与脚本回归](test.v91.log)和[模型检查](models.v91.log)以 V90 为基线。允许变化的七个模块为 PlantShape、PlantFace、PlantEffects、GardenSkin、GardenCast、MelonSkin、MelonRig。还原这七项后，三份工程各自的 XML 应与旧版逐项一致。选角卡面网格、战斗逻辑、AI、地图与输入脚本保持不变。
- [Studio 动作和表情采样](studio-polish.v91.log)检查 30、60、120 Hz 下的移动、受力、急停、根部位置和低动态模式。另检查 42 组姿态、坚果受击闭眼、西瓜投掷时眉梢与眉心的间距，以及两组战斗眼睛与卡面是否独立。[可选眼部网格分配失败测试](portraits.v91.log)在本地使用模拟的网格接口。
- 本轮在 Studio 分别检查了[表情和高光](studio-faces.v91.log)、[西瓜投手](studio-melon.v91.log)、[椰子加农炮](studio-coconut.v91.log)、[火龙草](studio-dragon.v91.log)、[兼容模型](studio-fallback.v91.log)和[十块场地](studio-turf.v91.log)。
- 图片和无声视频采用工程数据离线绘制。表情图读取每株的轮廓颜色和透明度，其他对比图使用统一的预览描边。实际游戏的材质、光照、界面遮挡和粒子效果会有差异。尚未做低端设备帧率测试和真人双人对照。

## 观察结果

17 组脚本回归通过，16 条战斗回放与基线一致，重播结果稳定。Studio 采集了 42 组朝向和动作样本。逐帧检查时发现并修正了坚果闭眼露白、火龙草正面瞳孔受遮挡，以及西瓜投手受压时眉梢分离。椰子炮正对镜头时，中央仍由炮口占据，眼睛主要从两侧可见。

四视图中，豌豆、双发、坚果、椰子炮和西瓜投手的可见表面平均亮度比 V90 低约 4～6 个灰阶，火龙草基本不变。局部亮色更集中。[V90 测量](V90-tones.json)与[V91 测量](V91-tones.json)均使用相同的离线光源。[单一站姿下的底部明暗差](V91-Distance.json)在坚果、椰子炮和西瓜投手上升，在豌豆、双发和火龙草下降。这些结果仅描述图像的明暗分布，实际识别仍受颜色、朝向和动作影响。

## 复查命令

在工程目录使用 PowerShell 7、本地 Fengari、Node 和 Roblox Studio。

```powershell
./test-v91.ps1
./test-v91.ps1 -StudioOnly -Studio polish -RecordSway
./test-v91.ps1 -StudioOnly -Studio turf,faces,melon,coconut,dragon,fallback
node review-v85.cjs --v91 --portraits
node review-v85.cjs --v91 --distance
node review-v85.cjs --v91 --compare
node review-v85.cjs --v91 --garden
node review-v85.cjs --v91 --views --metrics
node review-v85.cjs --v91 --sway
```

## 工程 SHA256

| 文件 | SHA256 |
|---|---|
| PlantDuel-Highlands-V91.rbxlx | DE085BD675610B4B4D04E485BC6DF1A36D598F68BCB9117CF8936B29E848B7D6 |
| PlantDuel-V91-Practice.rbxlx | 9E7D9311C07072E31BB84984D86A5255EB1AD3B94F9899D2688576789738F961 |
| PlantDuel-V91-Showcase.rbxlx | C22A8997E221285337378871C1B5DAA5C02A1D29AB997229380870DCBE4F7ECD |
