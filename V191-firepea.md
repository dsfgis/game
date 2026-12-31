# V191 · 火焰豌豆射手与烈阳禁环

[游玩版](PlantDuel-V191-Practice.rbxlx) · [展示版](PlantDuel-V191-Showcase.rbxlx) · [高地主场](PlantDuel-Highlands-V191.rbxlx) · [背包](PlantDuel-V191-Backpack.rbxlx)

[新旧声画对照](FirePea-Compare-V191.mp4) · [原速预览](FirePea-V191.mp4) · [三分之一速度慢放，无声](FirePea-Slow-V191.mp4) · [三次折返和贯圈试听](FirePea-Impact-V191.wav)

在 Studio 打开游玩版，按 F5，选择火焰豌豆射手。按 R 切换自动和半自动，按住鼠标左键蓄力，松开发射。点射为一档，就绪后蓄力 0.6 秒进二档，1.2 秒进三档。携带能量豆时按 E 发动烈阳禁环。展示版可直接观看整套连招和击败演出。

## 六芒火环

![第三发落印后的六芒火环](FirePea-Seal-V191.png)

参考金色太阳纹样，金白亮边围住目标，六枚焰尖朝外，橙色火丝沿外缘流动。大招每次命中点亮一次新边界，最外圈带六个焰角，内圈收成细线。半径按 14、20、26 递增，首发命中 5 秒后一起消失。以亮圆环判断擦边，焰角只作装饰。圈内快速位移限制、擦圈与贯圈伤害沿用[火焰射手规则](openspec/specs/plant-firepea/spec.md)。

## 焰冠与出膛

![待机、满蓄与后坐的 Blender 预览](FirePea-Atelier-V191.png)

六条曲线控制外焰和内芯。火冠随蓄力拔高，出膛时顺着后坐弯折，再回摆。琥珀眼、眼下高光、鼓腮、炮口收缩和卷边叶片一起表现蓄放。四片叶保留独立运动。

[同机位新旧对比](FirePea-Model-V191.png) · [焰冠曲线](FirePea-Crown-V191.blend) · [三组静态姿态和材质](FirePea-Model-V191.blend)。Blender 预览采用独立摄影灯。游戏使用 Luau 生成的网格和关节。

## 流光、反弹和命中

![蓄力到贯圈的六个时刻](FirePea-Combat-V191.png)

一档火种有短焰，二档熔核裹着交叠的卷焰，三档白金焰芯后拖出长火丝。借墙时旧轨迹收短，接触点先压扁，再沿反射方向拉长。贴墙射击时尾焰只占已经飞过的距离。

命中先在来弹一侧的表面闪出亮痕。重击时喷流穿向背面，约 58 毫秒后第二层火浪展开，残痕在 0.88 秒内收完。贯圈击败沿用六芒外缘。精简画质和观战保留弹道、圆环边界与六枚焰角。三档门槛、弹速、后坐位移、伤害和能量豆规则保持原值。

## 15 个专属音效

[音效包与本机安装脚本](FirePea-Audio-V191.zip) · [WAV 试听](FirePea-Impact-V191.wav) · [MP3 试听](FirePea-Impact-V191.mp3) · [分轨处理](solar-sfx-v191.cjs) · [时长与峰值](audio.v191.log)

生成服务的音效素材下载超时。本版用项目内已有的爆燃、喷气、碎裂和碰撞采样重新剪辑，加入低频压力声。吸气与满蓄各一条，发射和命中各三档，喷射一条，借墙三次各一条，贯穿重音一条，大招发射与落印各一条。

三次借墙由 207 毫秒缩至 185、148 毫秒，音调逐次升高。第三次折返到贯圈的示例间隔约 167 毫秒。命中先落下短促冲击，随后叠加爆燃。大招三发与三次落印按实际事件分开触发。

本机 Studio 已安装并核对 15 个 WAV。若 Studio 更新后本地目录变化，可在解压目录运行 `.\install-studio-audio.ps1 -OnlySolar`。脚本仅补充缺失的本版文件，遇到同名异内容时停止。未上传 Roblox，缺少本地资源的设备走兼容音效。

## 验证范围

- [场景和回归](release.v191.log) 通过 4 份场景与 45 项回归。每份场景 75 个脚本项，旧版场景摘要不变。
- [Studio 实测](studio-solar-summary.v191.log) 覆盖四个最终场景。初测发现背包旧别名请求 V74 音源，改用本版声音并重新验证。四份测试副本的 SHA-256 与下方一致。
- [时序核对](sync.v191.log) 覆盖 328 帧、35 次声音事件。首轮与最终版的五类记录按内容与次数核对一致。预览按 Studio 记录离线渲染，简化光照、场地与镜头，声音按事件混合。预览靶子生命从 840 降至 664.8，展示版另用预设生命触发击败。
- [规格和验证对照](openspec/VERIFICATION.md) 含普通与精简模型、观战、双方同时挂环、贴墙、音效加载和回收检查。手机真机、真实公网延迟及公网资源可用性尚未验证。

## 场景 SHA-256

| 文件 | SHA-256 |
| --- | --- |
| [PlantDuel-Highlands-V191.rbxlx](PlantDuel-Highlands-V191.rbxlx) | `AD8A2571C51C04B4FBB3F751F9515001D6B966008D38DD7F1E9CFEECF5291E1F` |
| [PlantDuel-V191-Practice.rbxlx](PlantDuel-V191-Practice.rbxlx) | `042E56034F23CDF859D2C709B803F8FB9927966A6E5F13A6DD8D11E027E3BC3D` |
| [PlantDuel-V191-Backpack.rbxlx](PlantDuel-V191-Backpack.rbxlx) | `1829C56204D8EE7172970E5B609E97DEEA68CB1660C00200001EDAB7525BAC67` |
| [PlantDuel-V191-Showcase.rbxlx](PlantDuel-V191-Showcase.rbxlx) | `2605309FE44BB03785E99FAC6C351D57AF750BAA809D1BDEB47D78CAB6F0F88C` |
