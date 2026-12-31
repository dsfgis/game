# V97 豌豆射手与双发射手配色

[练习场](PlantDuel-V97-Practice.rbxlx) · [正式工程](PlantDuel-Highlands-V97.rbxlx) · [展示工程](PlantDuel-V97-Showcase.rbxlx)

![两株射手的 V96 与 V97 同角度对照](V97-Shooters.png)

[选角与战斗对照](V97-Shooter-Views.png) · [草地上的六株植物](V97-Models-small.png) · [标准对战距离](V97-Distance.png) · [待机、攻击和受击](V97-Expressions.png) · [完整姿态](V97-Portraits.png)

图中使用各版本的本地工程网格和 Studio 采集的姿态，以相同预览光源离线渲染。标准距离图上排为 V96，下排为 V97。实际游戏中可能因设备、显示设置和视角产生色差。

## 两种绿色

| 部位 | 豌豆射手 | 双发射手 |
| --- | --- | --- |
| 头部主色 | `#91D94B` | `#60C94E` |
| 额头亮部 | `#B9EA70` | `#91E66A` |
| 脸部暗面 | `#64B83E` | `#42A947` |
| 下巴阴影 | `#43963D` | `#2F8245` |
| 嘴沿 | `#A4E65A` | `#79D958` |
| 口腔深处 | `#234C29` | `#193F27` |

数值为混色前的基准色。普通豌豆偏暖，双发更深。两者去掉了原来的常驻橙黄脸颊和嘴部亮圈，保留表情触发的短暂腮红。高光集中在额头一小段和嘴沿上方，底叶通过叶脉、亮面和卷边区分。戴帽款沿用普通豌豆的新肤色，帽子保持原样。

支持静态网格的客户端分别保存两株的头部和嘴部颜色。选角和战斗使用相同的配色与哑光材质，各自保留原有几何和动作。只支持旧式可编辑网格的客户端为控制内存，在选角时复用几何并近似调色。完全无法创建网格时，使用已同步更新的基础模型。低配显示与精细模型可能有差异。

## 验证

- [工程与离线检查](test.v97.log)将三份工程与 V96 逐项比对，检查 20 组回归、输入、头像与模型。地图、光照、战斗参数和选角界面布局未改动。
- [模型检查](models.v97.log)逐点核对几何、法线、关节及受损叶片。[兼容性检查](model.v97.log)涵盖 8 个基础网格的旧式预算以及没有网格权限时的显示。
- Studio 测试覆盖[选角与战斗材质、独立颜色、受力和动作](studio-polish.v97.log)、[表情和眼部高光](studio-faces.v97.log)与[场地渲染](studio-turf.v97.log)。
- [对战距离采样](V97-Distance.json)记录轮廓底部 28% 范围内，模型与空草地的平均亮度差。普通豌豆由 37.79 变为 37.28，双发由 40.35 变为 46.97。该值用于观察叶片和草地的区分度，受待机姿态影响。

## 复现

```powershell
./build.ps1
./preview-practice.ps1
./preview-show.ps1
./test-v97.ps1
./test-v97.ps1 -StudioOnly -Studio polish,faces,turf
node review-v85.cjs --v97 --shooters
node review-v85.cjs --v97 --distance
node review-v85.cjs --v97 --portraits
node review-v85.cjs --v97 --preview
```

新旧对照读取保留的 V96 工程和 [V96 姿态记录](studio-polish.v96.log)。

## 工程 SHA256

| 文件 | SHA256 |
| --- | --- |
| PlantDuel-Highlands-V97.rbxlx | 5F0B8DFAC07F26FA0BAFB3AFF7B1A6AEF1D974E79A9AE1E7B743822002D0E9BE |
| PlantDuel-V97-Practice.rbxlx | 77F0691C95C58181D016A60F786AE9DA3B69BF36B0573C389E800A0758C8307F |
| PlantDuel-V97-Showcase.rbxlx | 25336DB40EAC9C61EB89937E6F2EC793E69D7692ECE75AB0315D99929F973A19 |

