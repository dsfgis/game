# 植物弹射对战（PlantDuel）

Roblox 平台上的植物弹射对战游戏源码与规格文档，当前基准版本 **V222**。

## 目录

| 路径 | 内容 |
| --- | --- |
| `src/` | 游戏 Luau 源码（模块、服务端与客户端脚本） |
| `openspec/` | 现行规格、变更草稿与验证记录，入口见 [规格索引](openspec/README.md) |
| `docs/` | 地图预览图 |
| `AGENTS.md` | 植物美术规范与更新时的规格同步要求 |
| 根目录脚本 | 各版本的构建、测试、音效与核对脚本（`build.ps1`、`*.spec.lua`、`test-*.ps1` 等） |
| 根目录 `*.md` | 各版本的调整说明，如 `V222-firepea.md` |

## 构建与试玩

- 以 `build.ps1` 为入口，从 `src/` 组装 Roblox 场景文件（`.rbxlx`），另引用 `garden.ps1`、`plants.ps1`、`Meadow.cs` 等根目录脚本。
- 本机试玩入口为 `打开游玩版.cmd` / `open-practice.ps1`，需本机安装 Roblox Studio。
- 规格校验：`openspec validate --all --strict`。

## 未纳入仓库的文件

`.rbxlx` 场景、`.rbxmx` 模型、音频/视频/图片导出、日志、压缩包、`work/` 中间目录与 `*-review/` 等生成物不纳入版本控制，规则见 [.gitignore](.gitignore)。如需可从源码与脚本重新生成。
