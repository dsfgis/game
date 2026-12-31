# V133 五阶豌豆音量调整

[背包试玩](PlantDuel-V133-Backpack.rbxlx) · [花园](PlantDuel-Highlands-V133.rbxlx) · [练习选角](PlantDuel-V133-Practice.rbxlx) · [演示](PlantDuel-V133-Showcase.rbxlx) · [试听](V133-PeaMix.wav)

在 Roblox Studio 打开背包试玩，按 F5，选择豌豆射手，携带五阶并开启特效，点击「试战」。切换到一阶或关闭五阶特效可以对比。

- 五阶普攻、五连发和大招的发射音量统一乘以 0.90，沿用 [V132 单发采样](Audio-V132/peaFive.wav) 的音调和长度。一阶发射音量保持原值。
- 一阶与五阶都使用 [原始普通豌豆命中录音](Audio-V41/hit.wav)。命中声音仍会根据目标类型、连击数和大招阶段变化。相同条件下两阶的播放文件、音量和音调一致。
- [试听文件](V133-PeaMix.wav) 按 0.8 秒间隔合成了两次五阶普攻，每发约 0.46 秒后命中普通豌豆目标。试听保留了第二次连续命中的音调变化。

## 本机音效

本机当前 Studio 的普通命中录音缺失，原先播放的是兼容音效。已补回约 108 毫秒的原始录音，其他共用 `hit` 的场合也会恢复该录音。若 Studio 更新后更换了目录，在工程目录运行 `./install-studio-audio.ps1 -OnlyPea` 即可安装和核对上面两个 WAV 文件。[安装脚本](install-studio-audio.ps1)

## 实测

- [Studio 实际播放](studio-mix.v133.log) 核对发射声与命中声的地址、时长、实际播放进度、音量及音调。五阶普攻发射音量为 0.90，普通豌豆目标的首次命中音量为 1.3248，播放速度为 1.04。
- [对战对比](studio-pair.v133.log) 在同一对战场景分别使用一阶、五阶和关闭特效的五阶，逐项对比普攻、五连发、大招的命中声。三种模式下音频、音量和音调均一致。[测试脚本](studio-pair-v133.spec.luau)
- [工程比对与回归](test.v133.log) 核对两份原始音频、四份工程和输入控制，运行 29 组回归用例。[复测脚本](test-v133.ps1)

| 文件 | SHA-256 |
| --- | --- |
| PlantDuel-Highlands-V133.rbxlx | 05282A21E46ABAB6C6A3FE38CC2CEBC8A0C816921967560D004295DEE8B81992 |
| PlantDuel-V133-Backpack.rbxlx | ECA34ACB3F7DC2C819D2044345C300DA5A19F1918389B0F48E82C33232480F45 |
| PlantDuel-V133-Practice.rbxlx | 0533AF679BC9D6174C318871429CA5564FC8B71EC9BB26DEB01CD872CC5970BD |
| PlantDuel-V133-Showcase.rbxlx | 1BD1B931CA1EB073B383D262BE5AB3AF1E81D70355EAFE904659423CBEEA412A |
