# V204 火焰豌豆射手 · 从蓄力到贯穿

[游玩版](PlantDuel-V204-Practice.rbxlx) · [展示版](PlantDuel-V204-Showcase.rbxlx) · [主场](PlantDuel-Highlands-V204.rbxlx) · [背包](PlantDuel-V204-Backpack.rbxlx) · [上一版](V203-firepea.md)

**[8 秒新旧对比](FirePea-AB-V204.mp4)**　前 4 秒为 V203，后 4 秒为 V204。两段画面和弹道一致，先听第三次离墙，再听击中目标的第一声。

## 进入对战

用本机 Roblox Studio 打开游玩版，按 **F5** 选火焰豌豆射手。按 **R** 切到半自动。朝侧墙斜向瞄准，轻点左键试一档，再按住至 **0.6 秒**和 **1.2 秒**，分别试二档、三档。继续按住能听到稳定燃烧，松开后进入发射和破风。带豆时按 **E** 测试烈阳禁环。展示版可直接看火圈与终结。

## 这次改了哪些声音

- **蓄力和发射**　先吸气，跨入二档和三档各有一次提示。满蓄后转为持续的火焰呼吸声，取消或松手时收住。轻点有短促吐射声，重炮加深低音，连续发射时略微变化音高。
- **飞行和反弹**　破风声跟随飞行。三次触墙先压低，再弹开，标准离墙间隔依次为 24、32、39 毫秒。贴墙发射按实际行程提前，子弹已经结束时取消余下的弹出声。
- **受击**　擦伤带过一声，格挡或护盾有独立的闷响，成功直击有清楚的破裂声。经过至少两次反弹或成功贯圈的直击再接爆燃。同一时刻先发生的擦伤不会压掉另一发直击。
- **终结**　聚火、出膛、直击和吞没分开配音。第 1.24 秒命中，约第 1.63 秒焚烧声达到重音。画面、伤害、弹速、后坐、震动与 V203 一致。

## 分段试听

| 片段 | 可听到的变化 |
| --- | --- |
| [长按至满蓄](FirePea-Hold-V204.wav) · [分档直射](FirePea-Direct-V204.wav) | 进档、持续燃烧和三档吐射 |
| [四种结果](FirePea-Contacts-V204.wav) | 独立示例按擦伤、受阻、直击、直击后爆燃的顺序播放 |
| [三折贯穿](FirePea-Impact-V204.wav) · [三版声音](FirePea-Compare-V204.wav) | 单独试听 V204，或依次比较 V198、V203、V204 |
| [完整预览](FirePea-Review-V204.mp4) · [原速及慢放](FirePea-Ricochet-V204.mp4) · [终结](FirePea-Finale-V204.mp4) | 核对压墙、离墙、直击与焚烧时机 |

## 效果与适用范围

用 Studio 记录的同一条三折路线和本地声音文件离线混音。按事件开始后 140 毫秒内最强的连续 30 毫秒均方根音量比较。正值表示直击比最后一次弹出响。

| 直击相对第三次弹出 | V203 | V204 |
| --- | ---: | ---: |
| 完整混音 | −0.14 分贝 | +3.94 分贝 |
| 保留约 250 至 6000 赫兹 | −4.13 分贝 | +3.12 分贝 |

限频用于检查低频较弱时的辨识度。实际设备和音量设置会影响听感。回放按测试事件重新混音，未录制扬声器输出。已在本机 Studio 复测，手机真机和线上对局尚未测试。

本机已装好 [V204 火焰音效包](FirePea-Audio-V204.zip)。迁移到另一台已安装 Studio 的电脑时，将压缩包完整解压，在解压目录运行 `.\install-studio-audio.ps1 -OnlySolar`。缺少本地文件时使用兼容声音。V203 场景和音效仍可使用。

[正式规格](openspec/README.md) · [变更说明](openspec/changes/refine-v204-firepea-audio/proposal.md) · [验证记录](openspec/VERIFICATION.md)

## 场景文件校验

| 文件 | SHA-256 |
| --- | --- |
| [PlantDuel-Highlands-V204.rbxlx](PlantDuel-Highlands-V204.rbxlx) | `920EACE01A3E814514FAD072CAB2942A08F88DDE77137F6E6AEDA50EB31B75F4` |
| [PlantDuel-V204-Practice.rbxlx](PlantDuel-V204-Practice.rbxlx) | `53732181842F07C330B3E1056D73687960011542FB88EF1974FE85B04E62C4E2` |
| [PlantDuel-V204-Showcase.rbxlx](PlantDuel-V204-Showcase.rbxlx) | `68093F6DEA86421930E5E2F2CC5C05A48069FF66902D6192EADD0E51E97DE554` |
| [PlantDuel-V204-Backpack.rbxlx](PlantDuel-V204-Backpack.rbxlx) | `87FCDA0F9AD96DFB43B7A2E17778FBBB14F9A6AAF39AFF551A6E87A1224D0007` |
