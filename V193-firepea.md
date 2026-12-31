# V193 · 火焰豌豆射手

[游玩版](PlantDuel-V193-Practice.rbxlx) · [技能展示](PlantDuel-V193-Showcase.rbxlx) · [高地主场](PlantDuel-Highlands-V193.rbxlx) · [背包](PlantDuel-V193-Backpack.rbxlx)

[新旧对比](FirePea-Compare-V193.mp4) · [原速演示](FirePea-V193.mp4) · [三分之一速度慢放，无声](FirePea-Slow-V193.mp4) · [三折贯圈试听](FirePea-Impact-V193.wav)

打开游玩版，按 F5，选择火焰豌豆射手。R 切换自动与半自动。攻击就绪后按住鼠标左键，0.6 秒进入二档，1.2 秒进入三档。松手发射，带豆时按 E 发动烈阳禁环。镜头默认轻档，可在设置里改为标准或关闭。展示版默认演出包含三折贯圈和击败。

## 蓄力与后坐

![三种动作的 Blender 静态预览](FirePea-Atelier-V193.png)

用六条曲线重新勾出焰冠。亮纹沿焰根向上流动，经过弯曲的焰尖，脱离成为火星。后脑增加暖光，脸颊和叶根压暗，嘴沿向外翻。蓄力时叶片下压，出膛一刻炮口前探，随即头部仰起，叶尖和火舌滞后回摆。触墙有单独的撞击、地面擦痕与火花。

[同机位对比](FirePea-Model-V193.png) · [当前造型与蓄力姿态](FirePea-V193.png) · [Blender 焰冠曲线](FirePea-Crown-V193.blend) · [三组可编辑静态模型](FirePea-Model-V193.blend)

## 反弹与命中

![三档弹体和三折贯圈](FirePea-Combat-V193.png)

参考拍摄视频约 43.3 到 43.8 秒的星点残迹及 49.3 到 49.8 秒的反弹重击。三档出膛偏赤橙，贴墙前 47 毫秒逐步压扁。离墙方向先出现短闪，随后焰芯拉长，两侧速度线打开，第三折转为白金色。旧段星点沿原路线最多保留约 395 毫秒，精简或减弱动态效果时缩短到 270 毫秒。撞击处先闪，约 62 毫秒后在目标背面分批喷出卷焰、碎屑与火星，地面灼痕逐渐消退。

轻档镜头实测取自最后一发三折贯圈，记录的是事件当帧的偏移量。标准档强度系数为轻档的两倍，多股震动合成后受全局上限约束。

| 事件 | 演示时间 | 震动时长 | 轻档偏移，场景单位 |
| --- | ---: | ---: | ---: |
| 三档出膛 | 8.83 秒 | 140 毫秒 | 0.095 |
| 第一折 | 9.20 秒 | 100 毫秒 | 0.046 |
| 第二折 | 9.77 秒 | 120 毫秒 | 0.068 |
| 第三折 | 10.27 秒 | 140 毫秒 | 0.096 |
| 贯圈重击 | 10.43 秒 | 250 毫秒 | 0.210 |

各段实际弹速为 250、275、300、325，沿用 V192。同样的轨迹保留原命中时刻，冲刺由弹体和喷流的形变、折点亮闪、镜头冲击和声音共同表现。三档静止后坐仍为 14 个场地单位，历时 160 毫秒。三折重击、三折贯圈的减伤前伤害分别是 48 与 60。冷却、能量豆和火圈判定不变。

## 战斗音效

[WAV](FirePea-Impact-V193.wav) · [MP3](FirePea-Impact-V193.mp3) · [本地音效包](FirePea-Audio-V193.zip) · [声音窗口测量](audio.v193.log) · [混音脚本](solar-sfx-v193.cjs)

这版沿用项目的气流、撞击、燃烧和碎裂素材。重剪 13 段短音，保留两段大招音效。墙面接触和反方向喷射分开起音，连续折射时快速淡出前一段余响。按 10 毫秒均方根窗口测量，三档出膛、直接命中、额外爆燃的最强窗口分别始于 20、20、60 毫秒。三个折射音长度依次为 211、188、159 毫秒。

本机 Studio 已安装 15 个音源。若 Studio 后续更新导致安装目录变化，可解压完整音效包，在该目录运行 `.\install-studio-audio.ps1 -OnlySolar`。脚本仅补充缺失文件并核对已有文件。保留游戏的缺失音源兼容分支，未上传资源或发布游戏。

## 验证边界

[50 项核对和回归](release.v193.log) · [三档绘制](render.v193.log) · [网格](model.v193.log) · [镜头、星点及声音测试](work/FirePea193/tests/detail.txt) · [Studio](studio-solar-summary.v193.log) · [时序对照](sync.v193.log) · [规格验证](openspec/VERIFICATION.md)

对比视频使用本机 Studio 的动作和事件记录离线渲染，简化了场地、灯光和混音。新版画面纳入实测的轻档镜头偏移。328 帧目标位置及血量和 35 个声音触发时刻与 V192 一致，靶子被击中 7 次，生命从 840 降至 664.8。展示场景另设靶子血量以触发击败。Blender 的三组姿态用于造型查看。手机真机、线上多人及音频设备延迟尚未实测。

## 场景 SHA-256

| 文件 | SHA-256 |
| --- | --- |
| [PlantDuel-Highlands-V193.rbxlx](PlantDuel-Highlands-V193.rbxlx) | `6E47C667045185AF10EAD6B439B58C51CB6A3D4700C0E3EE2FA23A72325EF3EE` |
| [PlantDuel-V193-Backpack.rbxlx](PlantDuel-V193-Backpack.rbxlx) | `D3D2D7AC598C5E19368A83D5D2201694D5E821848D4C0B1E5AE17A3874D336BC` |
| [PlantDuel-V193-Practice.rbxlx](PlantDuel-V193-Practice.rbxlx) | `03D92EFF81280C0BC486148DA7C8078B439E99C09C92FA194E27E6A73A243D2A` |
| [PlantDuel-V193-Showcase.rbxlx](PlantDuel-V193-Showcase.rbxlx) | `33D5B6BAABA53ED64921E5EA9B9B2B8CCB280B424A811268ED292AB406EE8781` |
