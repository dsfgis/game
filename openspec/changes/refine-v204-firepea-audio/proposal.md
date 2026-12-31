# V204 火焰豌豆射手攻击音效

## Why
V203 的三折回放中，第三折离墙最强 30 毫秒比最终直击还高约 0.14 分贝。各档发射与命中音色过近，长按火焰声音偏平。

## What Changes
重制火焰豌豆的聚能、嘴部弹射、破风、触墙、加速、命中及终结。给擦伤和防御独立反馈，保留当前数值、模型与画面时序。

## Capabilities
### Modified Capabilities
- `combat-audio` 直击、第三折与爆燃之间的响度及音色层次
- `plant-firepea` 区分擦伤、被挡、命中和贯圈反馈
- `match-presentation` 终结聚火、击穿和吞没声
- `studio-previews` 版本对照试听与真实音效加载检查

## Impact
仅调整客户端的声音、版本构建和验证。保留 V203 四份本机文件、音效和回放。