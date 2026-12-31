# 花园高地 V43 美术回归记录

2026-12-14 · Windows 本机 · [打开工程](PlantDuel-Highlands-V43.rbxlx) · [新旧对比](Highlands-V43-Compare.html)

## 工程和规则

- [地图与导出检查](highlands.v43.log)覆盖 10 座场地、540 块战斗草坪、实际边界、起始圈、通路、装饰碰撞、四份植物模型以及内嵌脚本与源文件的一致性。额外检查 Lighting 唯一性，防止旧场景覆盖新日照。
- [Studio 场景检查](studio-art.v43.log)直接读取打开后的工程，确认日照为 15:10、启用阴影、室外冷色补光、暖色顶光、1,020 件指定材质部件和四种备用配色。导出文件的 Brightness 为 2.05，本机 Studio 读取值约 3.13。实际亮度以引擎呈现为准。
- [战斗](combat.v43.log)、[场次](courts.v43.log)、[客户端表现](court-view.v43.log)、[音效](audio.v43.log)、[模型](model.v43.log)、[网格](shape.v43.log)和[回放](replay.v43.log)七组离线测试通过。9 组固定输入回放与 [V42](replay.v42.log)、[V41](replay.v41.log) 的摘要逐行一致。
- [Studio 视觉检查](studio-visual.v43.log)覆盖两名角色的描边、六层无碰撞软影、瞄准、弹道、受击闪光、血条同步和退出清理。离线表现测试另核对反弹星光去重、三次反弹金边、强化撞击双环和弹丸直径。
- [Studio 双客户端对战](studio-dual.v43.log)两个席位均通过，确认最后一击、音效、界面和退出清理同步。
- 对比页沿用 V41 的旧版预览。逐项比对 V41 和 V42 导出工程中的 Garden、DuelPlants、PlantShape 和 Lighting，四项 XML 一致。用 Node 检查了六张图片、角度切换和滑杆回调。预览由几何数据离线绘制，描边与软影为近似效果，未模拟 Studio 的全部光照与材质。

## Studio 桌面采样

[三组脚本对局](studio-compare.v43.log)每组约 3.4 秒。帧时间第 95 百分位越低越好。仅代表这台电脑的短时采样，尚未做手机真机和人工舒适度测试。

| 对局 | 平均 FPS | 帧时间第 95 百分位 |
| --- | ---: | ---: |
| 豌豆射手对坚果 | 60.0 | 19.1 ms |
| 双发射手对豌豆射手 | 60.0 | 19.2 ms |
| 坚果对坚果 | 59.1 | 18.9 ms |

## 复测

在 PowerShell 7 中将 Fengari 加入 PATH 后运行以下命令。重新构建前先关闭本地 V43 工程。Studio 专项测试只在本地运行。

```powershell
./build.ps1
./test-v43.ps1
./test-v43.ps1 -StudioOnly -Studio art,visual,compare,dual
./preview-duel.ps1 Court Plants Double Nut Guide Bank Orbs Seal Seeds
```

工程 SHA-256 为 `65673BEFAF92C914665B890E114CBECB1C7634C3F7D5E32C67746E0F06F81908`。
