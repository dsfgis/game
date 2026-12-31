# 花园高地 V65 · WASD 转向

[快速练习](PlantDuel-V65-Practice.rbxlx) · [正式工程](PlantDuel-Highlands-V65.rbxlx)

## 体验

用 Roblox Studio 打开快速练习版，按 F5。选择豌豆射手、双发射手或西瓜投手，确认开球后按住鼠标左键瞄准。在鼠标不动的情况下，按 S 向下走。冷却结束后，同时按 W 和 D，观察植物向右上方转向。

| 操作 | 效果 |
| --- | --- |
| W / A / S / D | 按屏幕上、左、下、右转向，双方的方向一致 |
| W+A / W+D / S+A / S+D | 左上、右上、左下、右下，速度保持不变 |
| W+S 或 A+D | 两键在组合时间内相互抵消，不消耗转向 |
| 鼠标左键 | 继续瞄准，西瓜投手保留原有落点控制 |
| 屏幕转向按钮 | 拖动选择方向，轻点掉头 |
| 坚果 | Q 翻面，按住 E 预览，松开发动冲刺 |

转向技能保留 5 秒冷却。按下第一键后最多等待约 50 毫秒识别组合。按下第二键或提前松开第一键时立即确认。保持按键不会在冷却结束后再次触发。按键只改变移动方向，后续移动和反弹仍由原规则控制。

## 验证

13 组离线检查和 3 组本地 Roblox Studio 测试通过。

| 记录 | 覆盖范围 |
| --- | --- |
| [键盘输入](wasd.v65.log) | 对三种远程植物、两个席位的四个直向与四个斜向逐项检查，斜向两种按键顺序均测试，共 72 例。另测反向抵消、焦点、取消、麻痹、冷却、跨局与鼠标松开。 |
| [双客户端](studio-steer.v65.log) | 双发保持向左上方瞄准时用 S 向下转向。豌豆再战时按 W+A 斜向转向。检查双方同步、冷却、触屏拖动、点按掉头和坚果不响应 WASD。 |
| [快速练习](studio-quickplay.v65.log) · [坚果](studio-nut.v65.log) | 选角、触屏指定西瓜落点并掉头、返回花园、冲刺预览、格挡和翻面。 |
| [场景](highlands.v65.log) · [模型](cards.v65.log) | 对照 V64 的战斗规则、服务端、地图、光照与植物模型，核对正式版与练习版的客户端输入代码一致。 |
| [转向](steer.v65.log) · [对战](combat.v65.log) · [回放](replay.v65.log) | 速度、减速、眩晕限制、冷却和九组历史回放。 |
| [视角](court-view.v65.log) · [场地](courts.v65.log) · [声音](audio.v65.log) · [结构](model.v65.log) · [曲面](shape.v65.log) · [飞溅](spray.v65.log) · [西瓜](melon.v65.log) | 其余离线回归检查。 |

双客户端测试在本地 Studio 中向实际输入处理函数传入模拟按键和指针事件，使用正常的客户端与服务器通信，在受控的位置和速度下核对方向。未用物理键盘、手机真机或线上网络测量输入延迟。演示版仅检查了共用模块。未发布到线上。

## 复现

使用 PowerShell 7、可从命令行调用的 `fengari.cmd` 和 Roblox Studio。在工程目录运行以下命令，测试时保持 V65 工程关闭。

```powershell
./build.ps1
./preview-practice.ps1
./preview-show.ps1
./test-v65.ps1
./test-v65.ps1 -StudioOnly -Studio quickplay,nut,steer
```

## 本地工程 SHA-256

| 文件 | 校验值 |
| --- | --- |
| PlantDuel-Highlands-V65.rbxlx | `D1796C0070DEFC87F83A6E348B64D981B7F4AC067E19662A534AB7F6149A3E2C` |
| PlantDuel-V65-Practice.rbxlx | `BCA2B036E8F4994DE757B27598CA59FC8C37DB43821359F7592CCD6573519401` |
| PlantDuel-V65-Showcase.rbxlx | `A02152090A25EA79A8A7DDC335BA9D7BC0B1720C11DC3F340EFE76F28DB036F9` |
