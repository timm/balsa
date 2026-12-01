# balsa : trees that are good enough

Small enough, fast enough, close enough. One Lua file, `balsa.lua`,
no dependencies: csv reading, equal-frequency bins, deep random
forests that cut on small-integer labels, regression, distance to
heaven over many goals, active learning for optimization, and a
seeded Park-Miller random so one seed gives one answer on any
interpreter. Its rig, `balsa_eg.lua`, holds the tests, AUC, a
confusion matrix, and cross-validation folds that other tools can
replay.

Run it under LuaJIT for speed; plain Lua gives the same scores (tested:
LuaJIT 2.1, Lua 5.5),
slower. In the paper's corpus runs, its 30-tree forest scores within
half an AUC point of LightGBM's 36,328 lines of C++ on the general
classification sets and ahead of it on the software-engineering ones.

The code, pretty-printed three-up: [docs/index.html](docs/index.html).

## Quick start

Mac, Linux, or Windows via WSL (clone inside your WSL home, `~`,
not under `/mnt/c`).

```sh
git clone https://github.com/timm/balsa && cd balsa
make install     # luajit + lua if missing (brew or apt), then the tests
make demo        # 1 tree and 30 trees, 5x2 cross-val on data/diabetes.csv
```

Or as a rock, from a clone (it is not on luarocks.org yet):
`luarocks make --local rockspecs/balsa-scm-1.rockspec`, then
`require "balsa"` from anywhere (after `eval "$(luarocks path)"`).

`make demo` prints the mean AUC per learner, for example:

    balsa1   auc  67.46  0.002s/fold  (10 folds)
    balsa30  auc  81.24  0.013s/fold  (10 folds)

Other files: `make demo Demo=data/soybean.csv`. Hundreds more:
`make data` (fetches [moot](https://github.com/timm/moot) at a pinned
commit into `~/gits/moot`; `Moot=dir` to put it elsewhere).
Without make: `luajit balsa_eg.lua -h`.

## Input format

One csv, first row names the columns. The names are the schema:

| name looks like | meaning |
|---|---|
| starts uppercase (`Age`)  | numeric column |
| starts lowercase (`sex`)  | symbolic column |
| ends in `!` (`class!`)    | the class to predict |
| ends in `+` / `-`         | a goal to maximize / minimize |
| ends in `X` (`idX`)       | ignored |
| cell holds `?`            | unknown value |

E.g. `data/weather.csv`: `Temp`, `Humid` numeric; `outlook`, `windy`
symbolic; `play!` the (symbolic) class (cells may be padded for
alignment; whitespace is trimmed):

```csv
outlook,  Temp, Humid, windy, play!
sunny,      85,    85, FALSE, no
sunny,      80,    90, TRUE,  no
overcast,   83,    86, FALSE, yes
rainy,      70,    96, FALSE, yes
```

## Use

```lua
local b  = require "balsa"
local eg = require "balsa_eg"                -- aucs, confusion, folds
local tb = b.Tbl(b.csv("data/diabetes.csv"))
local at = tb.cols.klass.at
local y  = function(row) return row.labels[at] end  -- its class label
local f  = b.Forest(tb, tb.rows, y)          -- b.the.trees (30) of them
print(eg.aucs(f:votes(tb.rows, y)))          -- 0..100
```

Regression: pass `b.Col` as the summary maker and read `predict`:
`f = b.Forest(tb, rows, y, b.Col); f:predict(row)`.
Optimization: `tb:disty(row)` is a row's distance to heaven over the
`+`/`-` goals; regress on that, sort by the prediction. Or spend a
label budget: `b.acquire(tb, y, b.the.warm, b.the.budget, true)`.

Every cell is labeled at load: `row.labels[col.at]` holds a small
int (`?` becomes `-1`), and each column's legend maps back. That is
why one seed gives one answer anywhere.

Knobs sit in `b.the`; `luajit balsa_eg.lua -h` lists them with their
defaults, and any of them can be set on the command line
(`-b 8` for 8 bins).

## Output format

`luajit balsa_eg.lua -d file.csv --run` prints one line per fold and
learner, the format every learner in the paper's harness writes:

    learner task set rep fold metric value secs

`--makecache` prints the folds themselves (0-based csv row ids of
each test set, with a header naming the seed), so any other tool can
score itself on the exact same splits; `-c file` reads them back.

## Hack

Edit `balsa.lua`; there is no build step. `make test` must stay at
`0 fail(s)`. Style: [CONTRIBUTE.md](CONTRIBUTE.md). The paper's
rigs, the Python twin, LightGBM/TabICL hooks, scores and charts live
in [balsa-dev](https://github.com/timm/balsa-dev); there, `make
package` refreshes this repo's Lua and docs.

(c) 2026 Tim Menzies, MIT license.
