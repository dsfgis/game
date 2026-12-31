# 花园高地 V51 · 草坪与石板路

2026-12-15 · [最终工程](PlantDuel-Highlands-V51-Final.rbxlx) · [同机位对比](Highlands-V51-Compare.html) · [受击慢放](Highlands-V51-Juice.gif)

在 Roblox Studio 打开最终工程，按 F5 查看运行时草纹。编辑视图和不支持可编辑图像的设备使用原有的 9 × 6 草砖。

## 画面调整

- [草纹生成](Meadow.cs)使用固定随机种子柔化草坪格线。场地中圈与起始区保留较大色块，边缘加入深浅草纹、短草和三叶草。十座战斗场[共用一张图像](src/MeadowCover.client.luau)，不需要外部贴图地址。
- [场边步道](court-verge.ps1)沿用六种暖米白色，增加错开的石板、微倾的接缝、石粒和少量分叉裂纹。每座战斗场新增 38 块主石板和 42 簇草叶，四周的花箱改成分瓣小花。
- [草叶摆动](src/GardenLife.client.luau)只更新附近的活动叶片，每簇两片静叶留在原位。旋转中心与叶片朝向在注册时计算。测试发现斜生叶片的根部会偏移，修复后以相同精度复测。

## 结果

| 检查 | 结果 |
| --- | --- |
| [工程结构](highlands.v51.log) | 新增装饰均禁用碰撞、触摸、查询和投影。排除指定装饰后，场景与 V50 一致。原有光照、植物模型、瞄准、战斗和音效源代码通过比对。 |
| [Studio 美术](studio-art.v51.log) | 十座场地的 380 块主石板、420 簇草叶和 120 朵花通过数量与属性检查。 |
| [Studio 画面](studio-visual.v51.log) | 抽查场地的 42 个活动草叶根部固定，位移误差小于 0.003 stud。开球、瞄准、轨迹、命中和界面通过。 |
| [Studio 场地与受击](studio-surface.v51.log) | 10 座战斗场使用同一个 896 × 640 图像对象。对齐 V50 的受击采样后，2,394 条姿态和特效记录一致，未检测到汁液或元素地斑。 |
| [Studio 练习与兼容显示](studio-match.v51.log) | 临时测试副本模拟无法分配图像。540 块草砖和 380 块主石板可用，练习中的选角、开球、反弹五连发、扣血和退出流程通过。 |
| [离线测试](test-v51.ps1) | 七组测试通过。[九组回放](replay.v51.log)与 V41 到 V50 的记录逐项一致。 |

本地工程约 28.6 MB，V50 约 22.7 MB。新增几何细节和内嵌草纹会增加加载量。预览使用工程内模型与草纹在本地渲染，慢放根据 Studio 记录的动作生成。未在手机实机上测量帧率，未发布到线上。

## 复查命令

在本目录运行 PowerShell 7，使用本机已配置的 Fengari 与 Roblox Studio。

```powershell
./test-v51.ps1
./test-v51.ps1 -StudioOnly -Studio visual,art,surface,match
./preview-duel.ps1 Court
./preview-impact.ps1 -Movie
```
