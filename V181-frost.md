# V181 寒冰射手 · 冰霜天鹅

[展示版](PlantDuel-V181-Showcase.rbxlx) · [单人游玩](PlantDuel-V181-Practice.rbxlx) · [背包](PlantDuel-V181-Backpack.rbxlx) · [主场景](PlantDuel-Highlands-V181.rbxlx) · [上一版](V180-frost.md)

在 Roblox Studio 打开 **展示版** 后按 **F5**，左上角可切换白昼、永夜与原皮。单人游玩时，穿戴「永夜白昼」并开启装扮特效。冰锥命中目标并召出分身后，按 **Q** 或点换位。

## 冰霜如何呈现天鹅的形状

![两种形态满层展翼时的对比。左列为 V180，右列为 V181。](Frost-Swan-V181.png)

- 飞行天鹅撤掉独立眼睛、分色鸟喙与厚羽片。弯颈由一条 S 形冰带勾出，胸腹和双翼使用有空隙的曲面。冰带边缘、尾部与翼尖逐渐变透明。
- **白昼** 以银白和浅青为主，羽翼伸展时会带出雾光。**永夜** 保留暗蓝底色，以冰蓝色折光标出转弯和翼脊，翼尖更高、更尖。
- 换位、六层失温、大招破镜和终结动画共用这套冰霜造型。起飞、转向和收翼时，亮脊沿翼面移动，细碎冰屑从边缘散开。网格无法加载时，用弧形流光和薄冰片保留主要轮廓。
- 头上的天鹅羽饰仍为实体装扮。本版沿用原有音效、换位、瞄准、分身视角和战斗数值。

## 预览

[换位与满层失温有声对比](Frost-Twins-V181.mp4) · [上下同屏三分之一速度，无声](Frost-Twins-Slow-V181.mp4) · [实战构图对比](Frost-Veil-V181.png) · [多角度造型](V181-review/swan-angles.png)

![上排白昼，下排永夜。左边满层，右边换位。](Frost-Twins-V181.png)

| 形态 | 满层失温 | 换位 | 大招破镜 | 终结 |
| --- | --- | --- | --- | --- |
| [白昼有声短片](Frost-Rite-Dawn-V181.mp4) | [银羽](Frost-chill-Dawn-V181.png) | [交错](Frost-exchange-Dawn-V181.png) | [破镜](Frost-Mirror-Dawn-V181.png) | [升空](Frost-Finale-Dawn-V181.png) |
| [永夜有声短片](Frost-Rite-Night-V181.mp4) | [冰刃](Frost-chill-Night-V181.png) | [交错](Frost-exchange-Night-V181.png) | [破镜](Frost-Mirror-Night-V181.png) | [俯冲](Frost-Finale-Night-V181.png) |

预览使用本地 Studio 的动作、特效和音效时序采样离线渲染。对比图单独展示天鹅及相连的霜雾，便于观察透明度。动态预览使用练习靶、独立灯光和镜头，游戏里的颜色与亮度会受场景影响。

## 验证范围

- [四份版本的打包校验](build.v181.log)和[40 组回归](release.v181.log)均通过。[曲面测试](frost-veil-v181.v181.log)检查了身体和翅膀的 16 档局部透明度、面数与法线，确保透明度只应用于飞行特效。
- [白昼](studio-frost-ready-Dawn.v181.log)和[永夜](studio-frost-ready-Night.v181.log)检查了本人、对手和观战视角。[逐帧记录](sync.v181.log)覆盖四种天鹅出现时机、换位破镜、失温延迟和终结音画同步。
- [触屏预设](studio-frost-ready-mobile.v181.log)和[禁用动态网格](studio-frost-ready-nomesh.v181.log)测试中，11 组植物外观均有可见模型。两种形态的双天鹅和六片镜面均有保留。测试在电脑端模拟，未在实体手机测量帧率。
- [展示版](studio-frost-ready-show.v181.log)检查了形态切换、三株同场和最终结算。[单人版](studio-frost-ready-practice.v181.log)检查换位后自动瞄准与鼠标恢复。复测时以换位后的角色位置为参照，确保在随机落点下也能测试向左瞄准。

## 本地构建 SHA256

| 文件 | SHA256 |
| --- | --- |
| PlantDuel-Highlands-V181.rbxlx | 837B9B9DDDDAFAC6CF08291A2E9F4648ECFFB9C297A429BB686FFF6BE4D99C24 |
| PlantDuel-V181-Backpack.rbxlx | A4C11C015C3421F0DFA9708F2CB3FAE6C34D5030E2F74FD86B827F772C64084F |
| PlantDuel-V181-Practice.rbxlx | B8725742B63475B6B37E208249D2CA4907BC8EBA667D957027FB884E3BCE3D34 |
| PlantDuel-V181-Showcase.rbxlx | BAEE51CBA2617DAAFAB425770A626978668E6225DE8755AAB17D009257A3D06B |
