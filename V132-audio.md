# V132 五阶豌豆单发音效

[单发原速试听](Audio-V132/peaFive.wav) · [4.4 秒节奏试听](V132-PeaShot.wav) · [背包试玩](PlantDuel-V132-Backpack.rbxlx) · [花园](PlantDuel-Highlands-V132.rbxlx) · [练习选角](PlantDuel-V132-Practice.rbxlx) · [演示](PlantDuel-V132-Showcase.rbxlx)

## 体验

用 Roblox Studio 打开背包试玩工程，按 F5，选豌豆射手，携带五阶并打开特效，点「试战」。技能、伤害、射速、弹道和画面沿用 V131。关闭特效或携带较低阶级时恢复普通发射声。双发射手与命中音效保留原有设置。

[节奏试听](V132-PeaShot.wav) 按游戏的出膛间隔排列，依次是两次普攻、一次五连发、一次九发大招。它只包含本次更新的发射声，便于单独听清每一发。实战时的蓄力、命中等音效仍独立触发。

| 发射方式 | 试听开始时间 | 相对于普通单发的音量 |
| --- | --- | --- |
| 普攻 | 0.12 秒、0.92 秒 | 100% |
| 五连发 | 1.72 秒 | 第一发 76%，后续约 68% |
| 大招第一轮 | 2.88 秒 | 52% |
| 大招第二轮 | 3.38 秒 | 68% |
| 大招最后一发 | 3.93 秒 | 118% |

每次出膛都以原速播放同一段样本。大招的小弹和最后一发不再同时叠加碰墙声。实战中，刚发生命中或其他重击时，混音器仍会适当降低发射声的音量。

## 提取和安装

来源为提供的 `30383bfc59cb6bb2e1f99947b0858040.mp4`。以 5.616 秒、6.032 秒、6.448 秒附近三处间隔较开的声音为参考，对齐前段 18 次重叠的连射，提取共同的单发波形。压低背景提示、人声和水泡声，保留低频冲击与喷气尾音。成品为 44.1 kHz、16 位、单声道 WAV，长 160 毫秒。原视频是混合音轨，分离结果可能留有少量环境底声。

- [提取脚本](extract-pea-v132.py) 使用 NumPy 和项目已有的 FFmpeg。把参考视频路径作为唯一参数运行，即可重新生成样本和节奏试听。
- 本机当前 Studio 已校验 `rbxasset://sounds/PlantDuelV132/peaFive.wav`。只安装了这个新样本。Studio 以后更新切换目录时，在项目目录运行 `./install-studio-audio.ps1 -OnlyPea` 后重新开始试玩即可。[安装脚本](install-studio-audio.ps1)
- 工程优先读取 `ReplicatedStorage.CourtAudio` 的字符串属性 `peaFive`，其次在 Studio 中读取本机样本。两者都不可用时回退到普通发射音。本次只用于本机试玩，未上传在线音频。

## 实测

- [Studio 声音测试](studio-audio.v132.log) 验证本地音频地址、时长和实际播放响度。每次发射事件重复传入两次，分别只触发 1、5、9 声。覆盖双方操作位、观战、普通豌豆、双发射手和播放后清理。[测试脚本](studio-shot-audio-v132.spec.luau)
- [实战发射与动作](studio-five.v132.log) 核对大招九次发射的时间与音量，覆盖五阶开关、军帽、贴脸命中、击败和清理。
- [回归记录](test.v132.log) 对比四份 V131 与 V132 工程，验证音频格式、起音、音量和结尾，运行输入控制和 29 组回归用例。[复测脚本](test-v132.ps1)

| 文件 | SHA-256 |
| --- | --- |
| PlantDuel-Highlands-V132.rbxlx | 4D436ADB6820012595D73E435CE9A84386B3418DB92E98394A499732F20E4233 |
| PlantDuel-V132-Backpack.rbxlx | 7477F85B8F8EF9D2FAF808C2A50E9E78FEFFAEB548B261E880CEA3BC32DD358E |
| PlantDuel-V132-Practice.rbxlx | F372B2F9C6DD51DE95A2B03D7BA5AC00B8C63F62CEAAEB2F096822523DC417BA |
| PlantDuel-V132-Showcase.rbxlx | C01E442ACDFD561262204F0440E696B8B89B903985211D63ECE5059639D616EB |
| Audio-V132/peaFive.wav | DFBCD22F8094C675BDD2255AAB05516556D44C99E33E7F3663F76A8F2CC60ECB |
