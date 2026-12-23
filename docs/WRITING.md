# Writing for Slippery Slope

## Dialogue: `src/content/*.dlg`

```
=== node_name
mayor: A line of dialogue.
moss(angry): Moods: normal angry smug tired shock sad
? A choice -> other_node
? Only shown when true -> other_node | q_done('m05')
>> give('cheese')
if flag_on('gladys_gate') -> other_node
-> other_node
# comment
```

Speakers are ids from `cast.gd`. A node ends at its last line, or with `-> end`. Conditions and
`>>` commands are Godot expressions run on `src/core/game.gd`, so any function there works: `give`,
`take`, `pay`, `like`, `suspect`, `join`, `leave`, `set_flag`, `bump`, `incident`, `own`, `boost`,
`start`, `q_done`, `q_on`. Text can use `{deaths} {gold} {day} {sunk} {lastdeath}`.

`idle_<id>` is what someone says when they have nothing for you.

## Quests: `src/content/quest_data.gd`

`title`, `main`, `giver` and `offer` (a node that calls `start`), `needs`, `stages`,
`reward {gold, rep, items, do}`, `next`. Every stage has `t` and `text`, and may have `isl`, `at`
(a point of interest from `world.gd`), `off`, `n`, `do` (run on entry) and `after` (a node).

| `t` | Extra fields |
|---|---|
| `talk` | `who`, `node` |
| `reach`, `use` | `r` / `prompt`, `node` |
| `collect` | `item`, `n`, `spread` |
| `fight` | `foe`, `count`, `boss`, `hp`, `vs`, `vs_n` |
| `stealth` | `foe`, `count`, `prompt`, `node` |
| `mini` | `game`: `duel` `race` `rhythm` `siege`, plus that game's settings |
| `sail`, `kraken` | `pos` |
| `sink`, `board` | `foe`, `n`, or a named ship: `cap`, `ship`, `hull`, `pos`, `escort` |
| `capture`, `land` | `isl` |

Run `tools/test.sh` after editing: it reports missing nodes, bad expressions and stuck stages.
