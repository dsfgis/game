# 花园高地 V75 · 八株植物造型与表情

[看新旧对比](V75-compare.png)　[离线图鉴](V75-Plants.html)　[练习场](PlantDuel-V75-Practice.rbxlx)　[演示场](PlantDuel-V75-Showcase.rbxlx)　[正式工程](PlantDuel-Highlands-V75.rbxlx)　[静态模型包](V75-Models.zip)　[源码包](Highlands-V75-Sources.zip)

## 从战斗画面看问题

旧版已经有辨识度。让它显得简陋的主要原因是许多器官由形状近似的圆球和短棒组成。菌盖的斑点像凸起的扣子，拳套和藤篮的关节有明显拼缝。战斗镜头从上往下看，宽帽檐和抬起的手还会遮住眼睛。V75 保留八张参考图中的主要特征，重做器官曲面、色彩过渡和姿势。

![八株逐一对照，左侧 V74，右侧 V75](V75-compare.png)

| 植物 | 造型修改 | 建议观察的位置 |
| --- | --- | --- |
| 椰子炮 | 有厚度的椰壳切口、纵向纤维、外翻叶脚和弯曲引线 | 蓄力时的眉毛、火花和后坐 |
| 火灵草 | 眉骨、鼻孔、竖瞳、獠牙和橙红叶鳞 | 喷吐时独立开合的下颌 |
| 寒冰射手 | 有棱面的冰晶、青蓝渐变和内凹的环形嘴 | 侧面朝向与冰冠摆动 |
| 回旋镖射手 | 花瓣由根部向外弯曲，橙金条纹顺着花瓣走 | 花冠旋转时额头和眼睛的留白 |
| 小喷菇 | 拱顶菌盖、顺着曲面分布的斑点、菌褶和短喇叭嘴 | 侧身时从菌盖下露出的眼睛 |
| 菜问 | 扇形叶冠、弯曲叶柄、卷叶拳套、半睁眼和门牙 | 护拳、左右出拳及眉眼的变化 |
| 玉米投手 | 错缝排列的玉米粒、藤臂、编织篮筐和籽粒 | 抛投时篮口、换弹与黄油 |
| 卷心菜投手 | 层叠包叶、卷曲叶尖、带叶片的藤臂和小菜球 | 篮筐抬起时藤臂与主体的衔接 |

## 使用

用 Roblox Studio 打开练习场，按 F5。点「切换单局」，选好己方和 AI 的植物，点「开始练习」。演示场可以切换植物并观看入场、攻击与斩杀。首次加载会先出现基础造型，细节准备好后整株替换。设备无法创建高细节网格时，保留基础造型并继续游戏。

[常规角度](V75-cast.png) 和 [战斗俯角](V75-court.png) 由模型数据离线绘制，各株独立取景。实际游戏中的移动、光照、边线和相对大小以 Studio 为准。图鉴内含五个新版视角、V74 对照和 16 段沿用的本地音效。模型包中八个 GLB 是带顶点色的静态分件，仅包含待机可见的部位。动作、黄油切换和火焰等效果在工程中运行。

## 验证记录

2026 年 12 月 15 日，在 Windows 桌面本地测试。没有发布到 Roblox，也没有在手机真机或线上服务器测帧率。

- 正式工程与 V74 逐项比较，有 32 个脚本内容一致。新增 GardenSkin，修改 GardenCast、GardenUI 和 PlantModels。原四株的造型数据、十二株的战斗规则、伤害、瞄准、AI 和阳光系统均保持原样。三份 V74 工程的 SHA-256 与旧记录一致。
- 八株合计 42 个活动网格部件和 8 个不可见的定位部件。全部姿态部件合计 56,709 个顶点、111,738 个三角形，含平时隐藏的部件。逐组检查了面索引、单位法向量和几何边配对。最大单件为 10,664 个三角形。对八份 GLB 重新读取并检查了索引、缓冲区边界与三角形计数。
- 初次联测遇到可编辑网格内存不足。当前版本在支持的客户端把完成的形状转成静态内容，释放创建用的可编辑网格，关节仍可独立运动。[Roblox 静态内容接口说明](https://devforum.roblox.com/t/full-release-introducing-createdatamodelcontent-convert-editable-mesh-and-image-data-into-static-content/4541898)
- Studio 的 cast 测试检查八株卡片与战场部件、两侧朝向、眨眼和恢复、旧植物表面与坚果破损、16 段本地音效、命中、入场和斩杀。fallback 测试在临时客户端模拟静态内容创建失败，八株基础造型、攻击与离场清理通过。
- Studio 的 faces 测试原先固定等四秒，有一次在表面尚未就绪时失败。改为等待就绪信号并设置超时，原有三株共 18 个表情样本通过。showcase 测试通过十二株演示、镜头、自动循环和手动切换。
- Studio 的 league 和 season 测试覆盖练习场 AI 选项、购买、半血再次出战，以及两个本地客户端独立选卡、扣费、结算和下局继承。离线回归通过 264 种方向输入、五档 AI、向日葵停产后翻盘、连续两轮的 16 组基准回放等检查。
- 离线图鉴校验了六组视图、八张卡、16 段 WAV 与切换控件的关联。内置浏览器未能连接，未完成浏览器里的点击和试听检查。

## 重建

在 PowerShell 7 运行 `./build.ps1`、`./preview-practice.ps1` 和 `./preview-show.ps1`。安装 Fengari CLI 后运行 `./test-v75.ps1`，再运行 `./art-v75.spec.ps1`。安装本地声音可用 `./install-studio-audio.ps1`。关闭正在测试的 V75 文件后，可用 `./test-v75.ps1 -StudioOnly -Studio cast,league,fallback,showcase,faces,season` 顺序运行 Studio 测试。

使用 Node 24，先执行 `npm.cmd install --prefix ./.v74-tools wasmoon@1.16.0 --no-audit --no-fund --ignore-scripts`。在 PowerShell 中执行 `foreach ($view in 'cast','court','front','side','reverse') { node render-v75.cjs $view }`，随后执行 `node models-v75.cjs`、`node gallery-v75.cjs` 和 `./compare-v75.ps1`。

| 工程 | SHA-256 |
| --- | --- |
| PlantDuel-Highlands-V75.rbxlx | DEF3423CBEF754D0CDECD0816D32C8C10CA8649F6C173013D42B47FED4C98EB0 |
| PlantDuel-V75-Practice.rbxlx | A90EBF2FFCC631696E0BD69409299591C3E51598E903B22D51AE965DB4EA5A69 |
| PlantDuel-V75-Showcase.rbxlx | 8E357806E734B9C0AC3073238A5833D884905354AF4A3598B0F2E3F60C12F300 |
