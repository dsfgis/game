# V207　寒冰射手「永夜白昼」镜湖重塑

[展示场景](PlantDuel-V207-Showcase.rbxlx) · [练习](PlantDuel-V207-Practice.rbxlx) · [主场](PlantDuel-Highlands-V207.rbxlx) · [背包](PlantDuel-V207-Backpack.rbxlx) · [正式规格](openspec/specs/plant-frost/spec.md) · [V206 基准](V206-firepea.md)

## 先看一局

在 Roblox Studio 打开展示场景，按 **F5**。默认五阶白昼，可用形态按钮切换永夜、原生和白昼。展示会连续演示普通弹、第四发冰锥、分身与换位，直到播放专属终结。练习场可自己瞄准，携带能量豆时第一次达到六层后按 **E**，有有效分身时按 **Q** 与最远的一个交换位置。

[5.6 秒终结对照](Winter-Lake-V207.mp4) · [白昼试听](Winter-Dawn-V207.wav) · [永夜试听](Winter-Night-V207.wav)

![白昼与永夜的成茧、显形、合拢与消散](Winter-Lake-V207.png)

上排白昼，下排永夜。短片以 15 fps 重新投影 Studio 采样的角色、几何和镜头，顺序为白昼、永夜。音轨按终结提示时间离线混合。预览简化了原场地、反射、表情、透光和部分分身，实机以展示场景为准。两段试听前四秒均为攻击与协击示例，第四秒开始播放终结。

## 操作与表现

| 时刻 | 白昼 | 永夜 |
| --- | --- | --- |
| 第三发射出后 | 主羽外舒，准备第四发 | 主羽向内收紧，冰核蓄势 |
| 直接命中 | 切入后留晶种，冰锥从背面出羽 | 留暗色切痕，冰刃贯穿 |
| 0.3 秒后 | 晶瓣舒展，局部受击向上回弹 | 裂痕收束，局部受击向下压缩 |
| 三体同拍 | 晶羽汇成三相晶冠 | 三面暗镜向心翻合 |
| 换位 | 两端羽化，光带交汇 | 两端翻镜，银边合拢 |
| 胜负已定 | 1.92 秒破茧，朝阳升起，晶羽落回胜者 | 2.04 秒喙尖触镜，2.10 秒镜笼坍缩，黑晶入水 |

本次以 V206 为底稿。寒冰射手伤害、射速、弹速、0.12 秒起势、失温增层与衰退、冰道范围、分身寿命、Q 换位与 E 权限保持原规则。普通冰弹和强化冰锥抵墙时补充一个无伤害的表现事件。镜湖双形态在常规战斗中只用羽翼局部，完整天鹅在终结出现。

## 两种结局

**天鹅破晓**　六枚晶瓣围住败方。天鹅从镜湖升起，在晶茧背后合翼，破茧时再向外展开。最后一片晶羽落到胜者背后。

**镜湖葬月**　镜面从下向上掠过败方，通过镜面、轮廓投影和镜头高度表现倒影交换。六面黑镜围合，黑天鹅低头触镜，镜片向内坍缩。湖面重新平静，一枚黑晶落水。

两种演出均持续 2.80 秒，取消该皮肤的补射弹和通用击飞。利用胜利时的实际分身数及最后一击调整投影与裂纹。所有演出都只读战斗结果。角色保留原生或关闭皮肤特效时仍按 1.10 秒冲击、2.02 秒结束播放。镜面采用本地生成的投影，避免逐帧复制整个场地。

## 声音及复核

[68 个本地效果音与安装说明](Winter-Audio-V207.zip) · [声音生成程序](winter-foley-v207.cjs) · [安装脚本](install-winter-v207.ps1)

本机推荐双击[打开游玩版](打开游玩版.cmd)，它会先检查当前 Studio 的音效，再打开正式练习场。在 Studio 按 **F5** 开始。直接双击场景会跳过检查。项目里的 `install-studio-audio.ps1` 现在会安装整套音效，包含烈阳和镜湖双形态。如已在运行对战，停止后重新开始可重新加载声音。公开发布前需要配置有使用权限的资产，未执行上传或发布。

[验证范围](openspec/VERIFICATION.md) · [版本沿革](openspec/HISTORY.md) · [验收脚本](test-v207.ps1) · [回归](release.v207.log) · [Studio 摘要](studio-winter-summary.v207.log) · [当时的 V188](V188-frost.md)

| 场景 | SHA-256 |
| --- | --- |
| [PlantDuel-Highlands-V207.rbxlx](PlantDuel-Highlands-V207.rbxlx) | AA2F28B9D455E6F20E3B3721FA2A6474A0B0C7E0AE921BAC4A6983F5FA9CBED1 |
| [PlantDuel-V207-Backpack.rbxlx](PlantDuel-V207-Backpack.rbxlx) | B8869C46701412C5AC5B2A2522209C5B42F96E53B3C027EDDC88C0C732F8E486 |
| [PlantDuel-V207-Practice.rbxlx](PlantDuel-V207-Practice.rbxlx) | C845CF4E154CCBB01FD6B256BA68B3DBFAD37B99E755CFCE368FB343F6A15CC0 |
| [PlantDuel-V207-Showcase.rbxlx](PlantDuel-V207-Showcase.rbxlx) | 64DE5AD3643A09C287A5072DE9404D09BCD4E88BF78EAD2BF12B603371CCBB37 |
