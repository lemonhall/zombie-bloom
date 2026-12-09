# v3 — 120 间古堡地图（自上而下）

按柠檬叔给的顺序做，先定地图与命名，再谈每间房怎么画。

## 1. 轮廓

`tools/build_castle_map.py` 里的 `LAYOUT` 是 18×14 的手写网格（`#` 房间、`.` 空、`E` 入口、`S` 存档、`B` BOSS）。
从 138 格开始，按「先掏最宽那几层的两端、绝不动塔尖」的规则削到 **120 间**，
每削一格都跑一次连通性检查，保证不会切出孤岛。

```
   .......###........     塔尖 / 钟楼
   .....#######......
   ....#########.....
   ...###########....
   ..######S######...     上层大厅
   ..############....
   ..############....
   ..############....
   ...##E######S#....     地面层：入口 + 存档
   ...##########.....     地下墓穴
   ....###B#####.....
   ......####........
   ......####........
   ......B##.........     底层：最终 BOSS
```

## 2. 命名

- 每个房间一个唯一名字，共 120 个，按 zone 名字池 + 阅读顺序分配
- 特殊房间**按用途命名**，不走名字池：入口＝Grand Foyer，存档＝Vigil Chapel / Chapel of Ash / Bell Vigil 等 7 间，BOSS＝5 间（塔顶、东翼、西翼、墓穴、底层终局）
- 全部房间见 `docs/castle-map.md` 的表格

## 3. 主题（由名字推）

名字决定主题，改名字就自动换主题（`THEME_KEYWORDS`）：

| 主题 | 触发词 | 用色 |
| --- | --- | --- |
| bone | bone / skull / ossuary / coffin / crypt / tomb | 骨白 |
| water | water / pool / cistern / drain / flood / spring / well | 青蓝 |
| book | library / shelf / archive / scriptorium / atlas / reading | 木棕 |
| brass | bell / clock / gear / pendulum / chime / windlass | 黄铜 |
| cloth | silk / velvet / banner / portrait / mirror / ballroom | 紫粉 |
| iron | chain / iron / cell / dungeon / prison / gate / armory | 冷灰 |
| candle | candle / altar / chapel / shrine / reliquary / vigil | 烛黄 |
| food | kitchen / pantry / dining / wine / barrel / cask | 陶土 |
| garden | courtyard / fountain / garden / herb / green | 苔绿 |
| stone | 其余 | 石青 |

## 4. 分布

| 层 | 房间 |
| --- | --- |
| 塔楼（钟/齿轮/绳索） | 30 |
| 上层（礼拜堂/图书馆/舞厅/兵器库） | 37 |
| 地面（门厅/厨房/回廊/庭院） | 23 |
| 墓穴（骨堂/地牢/水道） | 23 |
| 深渊（封印/底层） | 7 |

## 5. 还没做（下一步）

1. **每间房的具体布局**：现在是 120 个「有名有主题」的格子，实际可玩房间还是那 6 间手写地图。
2. 按主题出素材：bone / water / book / brass / cloth / iron / candle / food / garden 各一套地面、墙面、道具。
3. BOSS 房的独立结构与 BOSS 战。
4. 地图数据接进游戏（`CastleMap` 已经生成，游戏还在读旧的 6 间 `CastleData`）。
