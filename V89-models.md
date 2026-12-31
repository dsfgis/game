# V89 六株植物 · 春日色彩与动态

[练习场](PlantDuel-V89-Practice.rbxlx) · [正式工程](PlantDuel-Highlands-V89.rbxlx) · [演示场](PlantDuel-V89-Showcase.rbxlx)

## 看哪里

上排是 V88，下排是 V89。两排共用站姿、相机距离、预览光和背景。重点看叶脚、脸的下半部、瓜纹、椰壳沟槽和火龙草的颈鳍。

![六株同角度配色对比](V89-Comparison.png)

[草地动作近景](V89-Sway.mp4) · [环绕转台](V89-Turntable.mp4) · [草地合照](V89-Models.png) · [四视图和受力姿态](V89-Views.png)

图片和视频由本地工具读取打包工程里的网格、顶点色及 Studio 记录的部件姿态渲染。动作近景每三秒展示一组，依次是豌豆和双发、坚果和椰子炮、西瓜和火龙草。转台每组五秒，只转镜头。两段都无声。预览采用统一的光源、相机和轮廓线，游戏内的实时光影和材质以 Studio 为准。

## 色彩和动作

| 植物 | 色彩变化 | 移动时的表现 |
|---|---|---|
| 豌豆射手 | 头顶保留黄绿色，提亮脸颊和卷叶边缘，保留深色口腔。 | 茎先动，头部轻轻起伏，卷叶稍后回摆。 |
| 双发射手 | 提亮翠绿叶冠和叶脉，叶背偏冷，和豌豆拉开色差。 | 后掠叶跟随更紧，摆动周期比豌豆短。 |
| 坚果 | 壳面转为蜂蜜金，沟槽保留暖褐色，眼周保持清楚。 | 保留按路程滚动的动作，避免叠加叶片摆动。 |
| 椰子加农炮 | 壳面增加琥珀色和断续纤维纹，保留壳底、炮口和叶根的暗部。 | 引线和底叶稍后摆回，发射时减弱这层摆动。 |
| 西瓜投手 | 瓜纹向顶部收窄，提亮瓜皮和底叶，保留托篮内外的色差。 | 托篮随移动回弹，弹簧两端跟随连接点，投掷和变形时减弱摆动。 |
| 火龙草 | 脸部从暗橄榄色提到黄绿色，颈鳍和叶脚转为明亮的橙红。 | 头颈联动，颈鳍稍后舒展，保留吐息时的姿势。 |

这一版沿用 V88 的草地、场景灯光、选角卡和战斗规则。只给战斗模型调整配色。移动距离推动摆动，单独转动瞄准方向不会持续起伏。低动态模式关闭新增摆动。

## 亮度对照

每个视角为 416 × 416 像素。取正面、侧面、斜后方和俯视四个方向，在可见模型表面用 0.2126 R + 0.7152 G + 0.0722 B 计算 0～255 的亮度值，再对四个视角取平均。排除背景、脚底阴影、眼睛等独立小件和特效。百分比只描述这组固定条件下的预览，设备屏幕和游戏曝光没有一起调整。

| 植物 | V88 | V89 | 增幅 |
|---|---:|---:|---:|
| 豌豆射手 | 155.84 | 172.13 | 10.5% |
| 双发射手 | 140.49 | 160.99 | 14.6% |
| 坚果 | 150.90 | 166.94 | 10.6% |
| 椰子加农炮 | 95.57 | 115.71 | 21.1% |
| 西瓜投手 | 148.75 | 165.79 | 11.5% |
| 火龙草 | 110.80 | 135.02 | 21.9% |

[V88 亮度数据](V88-tones.json) · [V89 亮度数据](V89-tones.json)

## 运行检查

- [构建和回归](test.v89.log)覆盖 17 组脚本、键盘转向、模型几何和选角数据。三份工程逐项比较，只有八个植物表现模块有差异。保持面数不变，优先准备自选卡，并减少战斗模型加载时重复的等待。
- [动作检查](studio-polish.v89.log)在 Studio 中按 30、60、120 Hz 模拟更新。每株每次前进 3 studs 再返回，共 6 studs。直行时在相同时刻核对起伏，急停半秒检查摆动归零，检查根部位置、坚果滚动、弹簧两端和低动态开关。这些是模拟采样频率，未测量设备实际帧率。
- Studio 还通过了[场地和瞄准](studio-visual.v89.log)、[表情](studio-faces.v89.log)、[西瓜投手](studio-melon.v89.log)、[椰子加农炮](studio-coconut.v89.log)、[火龙草](studio-dragon.v89.log)和[兼容模型](studio-fallback.v89.log)检查。

### 复查方法

在工程根目录使用 PowerShell 7 运行以下命令。测试使用本地 Fengari、Roblox Studio 和已有的预览工具。可选的动作采集在临时测试副本里执行，按每秒 60 次更新，每秒保存 30 个姿态，六株共 540 个。渲染时只调整每株的整体位置和镜头，不改部件间的动作。

```powershell
./test-v89.ps1
./test-v89.ps1 -StudioOnly -Studio polish,visual,faces,melon,coconut,dragon,fallback
./test-v89.ps1 -StudioOnly -Studio polish -RecordSway
node review-v85.cjs --v89 --sway
node review-v85.cjs --v89 --spin
node review-v85.cjs --v89 --compare
node review-v85.cjs --v88 --views --metrics
node review-v85.cjs --v89 --views --metrics
```

## V89 工程

| 文件 | SHA256 |
|---|---|
| PlantDuel-Highlands-V89.rbxlx | 10D456E6E203A7DEB001E844441C59E9D6696461AAF10C0132115D7860412541 |
| PlantDuel-V89-Practice.rbxlx | 73D4CCED06F4373002DA8F376ED984E69A2F70B02487314C8982234209403AD1 |
| PlantDuel-V89-Showcase.rbxlx | 042BECE23F9CF220B9BB5DB04F5A7B14D65C0C371F29E45BD6F2CDD3FCFE0638 |

## V88 对照工程

| 文件 | SHA256 |
|---|---|
| PlantDuel-Highlands-V88.rbxlx | 72045F904B114049EBBD6A2DE6AA1556A3300894B81B52AE6A137FD3B9FF98A0 |
| PlantDuel-V88-Practice.rbxlx | CC5D112B04A502A9B55C9ABE4685102B1B6C182530ADC90EDDECC79386F30261 |
| PlantDuel-V88-Showcase.rbxlx | 21038D9B6C968762779300FBA4B24CFF234A17797243CBC47D9FC826DA5075DC |
