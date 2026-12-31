# 花园高地 V53 · 战斗区域配色

2026-12-15 · [V53 工程](PlantDuel-Highlands-V53.rbxlx) · [滑动对比](Highlands-V53-Compare.html) · [战斗全景](Highlands-V53-Court.png) · [瞄准预览](Highlands-V53-Guide.png)

只调整十座战斗场的地面与局部装饰。草地保留嫩绿色，中心亮色降幅略大，阴影和边缘降幅较小。石板保持暖米色。

| 底色采样范围 | V52 | V53 | 平均变化 |
| --- | ---: | ---: | ---: |
| [运行时草纹](Meadow.cs)的 896 × 640 像素 | 173.82 | 164.32 | −5.46% |
| [备用草砖](Highlands-V53-Fallback.png)共 540 块 | 175.7 | 167.2 | −4.9% |
| [场边石板](Highlands-V53-Path.png)共 380 块 | 227.9 | 219.0 | −3.9% |

数值为 0 至 255 的 sRGB 加权底色值，按原始数据计算变化率。滑动对比使用同机位的本地离线渲染图。屏幕上的实际亮度会受设备和光照影响。

## 验证结果

- [工程比对](highlands.v53.log)通过。仅 4,028 个战斗场部件颜色与共用的草纹色板发生变化。除这些颜色以外，V52 与 V53 的工程数据一致，包括光照、场地布局、场外草坪、植物和全部游戏脚本。
- [美术检查](studio-art.v53.log)与[草纹实测](studio-surface.v53.log)通过。Studio 中十座场地共用同一张草纹，中心取样为 `#84C646`，角落为 `#448431`，命中、击败与粒子回收通过。
- [练习对局](studio-match.v53.log)通过。测试时模拟草纹无法加载，确认备用草砖、石板、瞄准、五连发、反弹、血量和退出正常。
- [离线回放](replay.v53.log)的九组固定对局与 V41 至 V52 结果一致。未在手机上实测，未发布到线上。

使用 PowerShell 7、本机 Fengari 和 Roblox Studio 复查。

```powershell
./test-v53.ps1
./test-v53.ps1 -StudioOnly -Studio art,surface,match
./preview-duel.ps1 Court Guide
```

