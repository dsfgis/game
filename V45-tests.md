# 花园高地 V45 测试记录

2026-12-14 · Windows 本机 · [V45 工程](PlantDuel-Highlands-V45.rbxlx) · [新旧对比和坚果血量预览](Highlands-V45-Compare.html)

## 场景与角色

- [地图与工程检查](highlands.v45.log)覆盖 10 座球场、起始点、边界、通路、材质及内嵌脚本。相对 V44，战斗草坪底色的 sRGB 加权均值提高 8.5%，场外草地提高 11.3%，木踏板提高 6.6%。统计按每个同名部件等权，采用 `0.2126R + 0.7152G + 0.0722B`。实际画面还受到光照、材质和设备画质影响。
- [Studio 场景](studio-art.v45.log)确认 10:30 日照、室外环境光 RGB 0.75、0.80、0.86，雾度 0.37。Brightness 文件值为 2.25，本机 Studio 读取约 3.14。全局色彩校正的饱和度从 0.018 调至 0.068，室内也会受到影响。
- [网格检查](shape.v45.log)验证五档果壳的封闭性和绕序。由完整到重伤分别为 9,120、9,240、9,380、9,620、9,860 个三角面。外壳缺口通过改变表面顶点形成，裂纹沿外壳分布。受击后按档切换外壳，无需实时切割模型。
- [模型工厂](model.v45.log)检查标准网格、内存受限与不允许创建网格的情形。客户端逐个构建曲面，再转为固定大小的共享网格，保留八个基础网格和五个损伤网格。无法生成全套坚果网格时使用分层备用模型。
- [Studio 客户端](studio-visual.v45.log)覆盖双坚果外壳独立、延迟切换、碎片清理、流泪与击败表情、射手破损叶片、备用模型、瞄准与血条同步。
- [Studio 音效](studio-audio.v45.log)确认新音效实际播放，时长 0.32 秒，检测到非零响度。原有 14 项音效和双席位测试均通过。[合成脚本](crack-audio.ps1)生成可重复的 [WAV 文件](Audio-V45/crack.wav)。线上需配置音频资产，未配置时有兼容回退。

## 回归和使用范围

[战斗](combat.v45.log)、[客户端](court-view.v45.log)、[音效](audio.v45.log)、[场次](courts.v45.log)、[模型](model.v45.log)、[网格](shape.v45.log)和[回放](replay.v45.log)共七组。九组固定输入的回放摘要与 V41 至 V44 逐行一致。工程内的 Combat、Duel 服务端、ImpactFeedback、ElementEffects、OrbEffects 与 V44 一致。

对比页使用同机位的离线图片，已用 Node 核对八张对比图、分隔线切换、试听回调和 1 至 450 的全部整数血量。该页面展示主要外壳和表情，实时动画、阴影和特效以 Studio 为准。未进行手机真机或人工视觉舒适度测试。

## 实战复测

- [客户端回归](court-view.v45.log)覆盖 0 到 450 的全部 451 个整数血量。连续两次快速受击跨档时，两个席位均只触发一次开裂声，旁观者保持静音，退出后清理效果。
- [Studio 桌面对局](studio-compare.v45.log)在本机进行三组短测。豌豆对坚果为 60.0 FPS，帧耗时第 95 百分位为 19.0 毫秒。双发对豌豆为 60.0 FPS 和 18.9 毫秒。双坚果为 59.1 FPS 和 19.1 毫秒。
- [Studio 双客户端](studio-dual.v45.log)两个席位均通过击败同步、音效、血条和对战结束清理检查。

## 复测

保留 V44 工程和各版回放日志，将 Fengari 加入 PATH。在 PowerShell 7 中运行以下命令。构建前关闭 V45 工程，首次在新版本 Studio 上运行音效测试前执行 `./install-studio-audio.ps1`。

```powershell
./build.ps1
./test-v45.ps1
./test-v45.ps1 -StudioOnly -Studio visual,audio,art,compare,dual
./preview-duel.ps1 Court Plants Wear Nut Double Guide Bank Orbs Seal Seeds
```

工程 SHA-256 为 `9B00CB7657369C5D241437FD4BCEFAB16A4779A0FCF54F721AAB1785952F666D`。
