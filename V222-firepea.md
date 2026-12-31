# V222 火焰豌豆的 B 版自然连贯音效

[打开游玩版](打开游玩版.cmd) · [有声预览](FirePea-V222.mp4) · [本机声音包](FirePea-Audio-V222.zip) · [验证记录](openspec/VERIFICATION.md) · [项目清理](work/FirePea222/cleanup.md)

启动脚本核对声音后，在 Roblox Studio 中按 F5，选火焰豌豆。旧版可运行 `./open-practice.ps1 -Version 221`。

## 试听

| 文件 | 内容 |
| --- | --- |
| [版本对照](FirePea-Compare-V222.wav) | 开始为原始 [B 版](FirePea-Audition/B.wav)，第 17.3 秒切换到 V222。同一弹道、同一响度，听近墙反弹、满蓄和最后的贯穿 |
| [常规攻击](FirePea-Charge-V222.wav) | 12.8 秒，点射、二档近墙、三档、火圈及贯穿 |
| [长按满蓄](FirePea-Hold-V222.wav) | 16.9 秒，最后一轮多按 4.1 秒，跨越 3.22 秒的燃烧循环 |

## 本次调整

- 蓄力时接入原始录像的气流、火焰和碎屑声。满蓄点火时交叠 140 毫秒，松手时保留 150 毫秒燃烧尾声。取消时快速退掉声音。
- 发射、飞行与反弹采用同一组短反射和高频处理。三次回弹分别在约 45、65 和 85 毫秒弹出，混合 V216 的弹射声与 V221 的火焰声。第一段火焰按弹道编号收声，近墙缩短等待，提前碰到目标时停止尚未弹出的音头。
- 火圈首击补入热气和碎屑，三次绽放相接。贯穿有破口声与后续冲击。单独的终结音沿用 V221。保留寒冰射手和其它角色更新，未更改数值、战斗判定或五阶表现。

## 复核与重建

[音效脚本](solar-sfx-v222.cjs)读取 V216 和 V221 声库，并沿用试听工程里三段原始录像的截取时间。重新导出时可设置环境变量 `SOLAR_VIDEO_DIR` 指向提供的录像所在目录。运行 `node solar-sfx-v222.cjs --check-bank` 直接核对随项目交付的 WAV，无需重新导出。完整性清单见[哈希表](solar-sfx-v222.json)。

[路线重混脚本](review-solar-v222.ps1)依据 Studio 的事件重放分段声音。视频沿用已核对的同路线无声画面。试听是单声道离线混合，实战会随距离、射击松手时刻、其它声音的音量避让而变化。未测试手机和线上多人，未发布游戏。

[火焰豌豆规格](openspec/specs/plant-firepea/spec.md) · [战斗声音](openspec/specs/combat-audio/spec.md) · [场景入口](openspec/specs/studio-previews/spec.md) · [脚本回归](release.v222.log)

## 四份本机场景

| 场景 | SHA-256 |
| --- | --- |
| [主场](PlantDuel-Highlands-V222.rbxlx) | AD64D5ECC1038E596365D35830496127369CF33B9261C4CB1801B7DCDE2BA185 |
| [游玩版](PlantDuel-V222-Practice.rbxlx) | CF2ECACE567493C9A74B793BB48BD811E22850AFCCC830FEEA32DCC608CF9B42 |
| [展示版](PlantDuel-V222-Showcase.rbxlx) | BE16324D2AE5D1C733914C2145FDA578E414A017506C00D07E9CED1AA2BD1EFE |
| [背包](PlantDuel-V222-Backpack.rbxlx) | 367E8BD9673427B9A3710744321E8E42C9A87B094454938645D81B87A57FAA97 |
