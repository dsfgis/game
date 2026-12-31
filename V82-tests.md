# 花园高地 V82 · 西瓜投手飞天旋转扣杀

[动作预览](V82-Melon-Dunk.mp4)　[演示场](PlantDuel-V82-Showcase.rbxlx)　[练习场](PlantDuel-V82-Practice.rbxlx)　[正式工程](PlantDuel-Highlands-V82.rbxlx)　[源码与工程包](Highlands-V82-Sources.zip)

用 Roblox Studio 打开演示场，按 F5。第一段是西瓜投手的入场、实战和终结。点击「自动轮播」可改为「单株循环」。

## 终结动作

| 时间 | 动作与反馈 |
| --- | --- |
| 0 至 0.43 秒 | 本体下压，投篮向后拉，弹簧蓄力。 |
| 0.43 至 1.55 秒 | 投手带着投篮向前腾空翻两圈，西瓜随篮一起旋转、放大。瓜籽和汁滴在空中散开。 |
| 1.55 至 2.05 秒 | 短暂悬停，弹簧支点沿瓜皮上移，投篮翻过头顶，加速向下扣杀。 |
| 2.05 至 2.14 秒 | 接触瞬间停顿，果肉压扁，瓜皮和汁水飞散，低频重击与爆浆音效同时触发。 |
| 2.14 至 2.70 秒 | 对手弹飞，投篮收回，投手落地。2.7 秒进入胜利姿势。 |

终结只在西瓜投手击倒对手后播放。伤害判定、投掷间隔、瓜片、大西瓜、减速和 V81 的移动规则保持不变。演出不会生成额外的减速区。选择减少动态效果时跳跃高度降低，取消连续翻转和震屏，保留投篮向下扣杀。

## 2026 年 12 月 16 日验证

- [正式工程](studio-melon.v82.log)通过本地对局检查。测试固定双方初始位置和投掷顺序，验证整瓜、三轮瓜片、大西瓜、真实击倒、扣杀、胜利和再战清理。
- [演示场](studio-showcase.v82.log)检查六株植物循环播放、手动切换和场景回收，西瓜投手终结包含旋转时的汁滴、落地碎瓜皮和音效。
- [动作采样](studio-dunk.v82.log)按每秒 60 帧采集西瓜投手对战西瓜投手的模型姿势，检查投篮与弹簧连接、扣杀中心、横屏及竖屏构图、反向站位、减少动态效果和中途加入的观众。音效触发 10 次，旁观模式没有额外音效。使用模拟画幅，未测试手机真机。
- [回归测试](test.v82.log)验证场景、选卡、战斗、转向限制和旧对局回放。最后仅对减少动态效果模式调整了镜头距离，随后复测了动作、取景、投掷及[三个工程的共享模块](cards.v82.log)。[版本对比](art.v82.log)确认正式工程只改动 Melon、MelonRig 和 PlantShow。V81 三份工程保留原样，本地工程未发布到线上。

## 预览和复测

预览片包含 2.7 秒终结和 0.7 秒庆祝。使用 Studio 记录的 204 帧模型变换、摄像机和音效时点，配合游戏网格、草地与音频离线渲染。背景、光照、混音和界面与 Roblox 实机略有差异。

PowerShell 7 下依次运行 `./build.ps1`、`./preview-practice.ps1`、`./preview-show.ps1`。安装 Fengari CLI 后运行 `./test-v82.ps1` 和 `./art-v82.spec.ps1`。有 Roblox Studio 和本地音效时可运行 `./test-v82.ps1 -StudioOnly -Studio melon,dunk,showcase`。预览使用 `node film-v82.cjs`，本机已有 Wasmoon 和 FFmpeg。换电脑可先按 .v74-tools 和 .v76-tools 各自的锁文件安装依赖。

| 工程 | SHA-256 |
| --- | --- |
| PlantDuel-Highlands-V82.rbxlx | DB0013A8373B049C50C0BB4FAF7225CC4A7D2B8EC40FEBD0714C3B5188C8A642 |
| PlantDuel-V82-Practice.rbxlx | 827B8D50D3154F57CDDE1155DF19CC78635A39B27FB04B48DAB4FD435126311D |
| PlantDuel-V82-Showcase.rbxlx | C893B565F94004DCF5FC24EFD71AA0373B830C36C8D5EB708E2EE1FF19C9DCBF |
