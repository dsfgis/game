# 花园高地 V76 · 椰子加农炮

[带声动作预览](V76-Coconut.mp4)　[练习场](PlantDuel-V76-Practice.rbxlx)　[演示场](PlantDuel-V76-Showcase.rbxlx)　[正式工程](PlantDuel-Highlands-V76.rbxlx)　[源码及资源](Highlands-V76-Sources.zip)

在 Studio 打开演示场并按 F5，点击底部第 5 株「椰子炮」。练习场按 F5 后可以点「切换单局」，选椰子炮与 AI 对战。冷却期间炮身下垂、椰壳变暗，重新就绪时抬头、点亮引线。首次加载时可能短暂显示基础造型。

[侧面模型](V76-cast.png)　[战斗俯角](V76-court.png)　[七组部件的静态 GLB](Models-V76/Husk.glb)　[音效连播](V76-Husk.wav)　[出手声](Audio-V76/budHusk.wav)　[碎裂声](Audio-V76/popHusk.wav)

## 参考与改动

- 参考用户提供的图片重新制作轮廓、椰肉与深色内壁、眉毛和眼白、三眼椰轮、叶裙及星形火花。椰轮与叶裙能分别转动，模型由 7 个活动部件组成，共 11,940 个顶点和 23,732 个三角形。
- 参照 24 帧录屏约 10.33 秒及 21.6 秒的两次发射，加入压低、闭眼、整株后跳、叶片翻动、落地回摆和重新就绪。物理位移与命中仍由原战斗逻辑控制。
- 飞行时使用带弯曲引线和金色亮边的整颗椰子。炮口留下由金转灰的空心烟圈。撞击时先出现星芒，再飞散带白色椰肉的碎壳与烟雾。散射事件单独处理爆开，伤害事件保留数字和受击反馈，避免重复的豌豆汁和声音。
- 出手和命中声从用户提供的录屏分离，两次攻击按波形对齐，利用重复片段削弱脚步声。素材来自有损混音，尾声可能保留轻微环境声。两个 48 kHz 单声道 WAV 分别为 366 和 547 毫秒。已装入当前 Studio 版本独立的 PlantDuelV76 目录。换电脑或 Studio 升级后，可在该目录的源码工程运行 `./install-studio-audio.ps1` 安装全部本地音效。只需更新本次两段时用 `-OnlyHusk`。旧版文件保持原样。
- 预览用游戏曲面、动作、特效、音效与草地数据离线绘制。为便于看清，安排了两株对练和移动镜头。实际游戏沿用原来的战斗视角和光照。GLB 仅有静态分件，动态请看工程或预览视频。

## 本地测试

2026 年 12 月 15 日在 Windows 桌面验证。没有线上发布，也没有进行手机真机性能测试。线上版本需要有权使用的 Roblox 声音资源，分别绑定到 CourtAudio 的 budHusk、popHusk 属性。

- 与 V75 正式工程比对，原有 30 份脚本相同。改动集中在 Coconut、GardenSkin、GardenCast、GardenUI、GardenFX、CourtAudio 和 JuiceEffects。三份 V75 文件校验值未变。
- Studio 专项测试覆盖压身闭眼、起跳、落地、冷却、恢复和实际命中。取样时椰轮上升约 0.66 stud。一次战斗攻击触发 1 次发射声和 1 次命中声，直击扣 105。入场预告声独立计数。检查了弹体、引线、烟圈、星芒、碎片、烟雾和回收。
- 八株模型、卡片、表情和 16 段本地声音联测通过。模拟静态网格不可用时，八株基础模型与椰子炮对火灵草的对战、退出均通过。离线检查覆盖左右朝向、减少动态效果、精简粒子、264 组方向控制、五档 AI 和 16 组基准回放。
- 椰子炮仍为 250 阳光、325 生命、基础间隔 3.5 秒、蓄力 0.35 秒、直击 105，近、远溅射分别为 55 和 26。沿用原有的移动、击退和判定。
- 演示场按顺序检查十二株的入场、攻击、斩杀、镜头及清理。可在 studio-showcase.v76.log 中查找 SCREENED Husk 查看椰子炮记录。

## 重建

PowerShell 7 下依次运行 `./build.ps1`、`./preview-practice.ps1`、`./preview-show.ps1`。安装 Fengari CLI 后运行 `./test-v76.ps1` 和 `./art-v76.spec.ps1`。Studio 测试入口为 `./test-v76.ps1 -StudioOnly -Studio coconut,cast,fallback,showcase`。

预览工具使用 Node 24。按下面的命令从源码中的模型和已附的音效重建预览。不需要再次导入录屏。若要重新处理录屏，另将用户提供的原始文件 056d5a0b1029758cb566c0c2fda6a841.mp4 解码为单声道、48 kHz、s16le 格式的 .v76-tools/clip.pcm，再运行 `node sound-v76.cjs`。源码包不含原录屏。

```powershell
npm.cmd install --prefix ./.v74-tools wasmoon@1.16.0 --no-audit --no-fund --ignore-scripts
npm.cmd install --prefix ./.v76-tools @ffmpeg-installer/win32-x64@4.1.0 --no-audit --no-fund --ignore-scripts
Add-Type -Path ./Meadow.cs
$m=[Meadow]::new()
$rows=foreach($j in 0..9){ $m.RowBand($j*64) }
[IO.File]::WriteAllText((Join-Path $PWD '.v76-tools/meadow.txt'),$m.Palette+($rows -join ""))
node review-v76.cjs cast
node review-v76.cjs court
node models-v76.cjs
node film-v76.cjs
```

| 文件 | SHA-256 |
| --- | --- |
| PlantDuel-Highlands-V76.rbxlx | B8C14A8C3806E5B5F38D899A62F3F3C5FA37F48A321931664544D59619C28A2F |
| PlantDuel-V76-Practice.rbxlx | 0211D1B4B6A840F2AA895FF6339770B6B98AB7DA28C2C7F3849B47500FD3846C |
| PlantDuel-V76-Showcase.rbxlx | 0D1A4CE8341F88CF0C224C920166E481F5336B64DAA47D896057E58368F56E8C |
