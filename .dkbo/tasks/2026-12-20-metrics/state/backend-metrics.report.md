# backend-metrics 報告（波 2）
## 做了什麼
人在關卡③定的修復：`dk-metrics --all` 總表的 `波審查輪`、`Important` 兩欄與彙總「波審查 Important 總數」改成只算逐波（`review <N> verdict`），不含整枝評議（`review task…`），口徑與單一任務表的逐波列一致。
- `.dkbo/bin/dk-metrics` 的 `wave_sum`：`W_rounds` 起算值由 `$S_tvc` 改 0、拿掉把 `S_timp` 併進 `W_imp` 的那行，註解同步改寫。呼叫點（總表列、彙總 `g_imp`）不用動，單一任務表的「整枝評議」列本來就是另外印 `S_tvc`／`S_timp`，不受影響。
- `tests/unit/41_metrics.bats` 新增一條 `AC3 --all 的波審查輪與 Important 只算逐波…`：flowgap 夾具在 `--all` 那一列第 18 欄 `波審查輪` 是 6、第 19 欄 `Important` 等於單一任務表逐波 Important 之和（取自 `wave_col 3`）、彙總「波審查 Important 總數」同數。
- 既有期望值沒有需要跟著改的：現有斷言讀的是單一任務表（`wave_col`、`| 整枝評議 | … |` 列），不讀總表那兩欄；`grep` 過 `tests/unit/*.bats` 也沒有別的測試引用總表的這兩欄。夾具 README 沒有寫總表口徑，不動。
- 改動檔：`.dkbo/bin/dk-metrics`、`tests/unit/41_metrics.bats`（都在所有權表內）。
## 測試
### 紅
先只加測試、未動實作：
```
$ tests/run.sh tests/unit/41_metrics.bats
not ok 14 AC3 --all 的波審查輪與 Important 只算逐波、不含整枝評議（flowgap：6 輪，不是 7）
# (in test file tests/unit/41_metrics.bats, line 251)
#   `[ "$(printf '%s\n' "$row" | awk -F' [|] ' '{ print $18 }')" = 6 ]' failed
```
（其餘 17 條 ok。紅在「波審查輪」那行斷言，原因是舊碼把整枝評議的 1 輪加進去得 7。）
### 綠
改 `wave_sum` 之後同一條指令：
```
$ tests/run.sh tests/unit/41_metrics.bats
1..18
…
ok 14 AC3 --all 的波審查輪與 Important 只算逐波、不含整枝評議（flowgap：6 輪，不是 7）
…（18 條全 ok，沒有 not ok）
$ shellcheck .dkbo/bin/dk-metrics && echo SC_OK
SC_OK
```
完整套件 `tests/run.sh`：`1..1001`，沒有任何 `not ok`（含 `35_test_hygiene`、`37_shellcheck`）。
## 自我審查
- 口徑對照：flowgap 的單一任務表逐波列是 4 波共 6 輪、Important 只有波 1 首條的 1；整枝評議另列 1 輪、Important 2。改後 `--all` 那列是 `6`／`1`（舊碼會是 7／3），與逐波列相等。
- 排除：彙總「波審查 Important 總數」是 `g_imp` 累加 `W_imp`，不需另改，實跑輸出 12（舊碼會多含各任務整枝評議的首條）。「修復波」欄與 `W_fix` 不受影響。
- 紅測試的 Important 斷言在紅階段沒被走到（輪數斷言先失敗），所以 Important 那兩行是靠綠階段與口徑推算驗證，不是各自單獨取過紅。
## 疑慮
- 波 1 報告提的「總表含整枝評議」疑慮已依人的裁定解除。
- 實跑 `--all`（讀主樹紀錄）已重跑：exit 0、45 行；flowgap 那列 `波審查輪 6`、`Important 1`；彙總 `波審查 Important 總數：12`、`修復波總數：11`。目前沒有任何任務有 `finish`／`auto-declined:` 行，結案這一面全是 `—`／0 不代表沒有退回。完整輸出在 `/tmp/claude-1000/s/091619885717/scratchpad/all.out`（暫存，不進倉）；波 1 報告附的全文表格欄位與格式不變，只有這兩欄與一個彙總數字變。
- `dk-metrics` 與 guard 紀錄點在本任務內不會生效（領導跑主樹腳本），本修復同理，未在本任務實際用到。

---
# 附：波 1 報告（原樣保留）
# backend-metrics 報告（波 1）
## 做了什麼
- 新增 `.dkbo/bin/dk-metrics`（唯讀、零 token、不叫 herdr）：
  - `dk-metrics [<任務>]`：引數規則照抄 dk-timeline（資料夾名／短名取最晚／省略取綁定）；五節 `## 中斷`、`## 計畫審查`、`## 波審查`、`## 結案`、`## 時間`。
  - `## 中斷`：九種事件各一列（卡審批、審批自解、額度、逾時熔斷、逾時未熔斷、整波逾時、閒置、守望死、herdr 降級），加「送不到」（messages.log 的 `[UNDELIVERED]`）、「guard 擋下」（無 guard.log 印 `—（無紀錄）`，有就印行數並逐樣式列 `| guard 擋下：<樣式> | n |`），最後三列 `大類：卡審批／額度／逾時`。
  - 一次 awk（`LC_ALL=C`，壞 UTF-8 不會變成二進位、全形字元逐位元組比對）掃 process.md；每條式子錨定在行首時間欄之後並整行比對（`r ~ /^limit [^ ]+ → kind [^ ]+ down$/` 等，見共用契約）。
  - `## 計畫審查`：直接呼叫 lib/review.sh 的 `dk_brief_rounds`／`dk_brief_trend`（每輪印 `- <N> <必改|skip> <別名…>`，末行 `必改數走勢：…`，沒有有效輪印 `必改數走勢：—`）；沒有 brief-review 行整節一行 `—`。review.sh 頂端會 source `$DK_ROOT/lib/kinds.sh`，先設 `DK_KIND_LOADED=1` 跳過（用不到、且 --all 的別的 .dkbo/ 未必有 lib/）。lib/** 一字未改。
  - `## 波審查`：`| 波 | 審查輪 | Important | drift | 測試紅 | 略過 |`；Important 取該波首條 verdict 依 / 切段（一段都不算時印 —）；整枝評議（`review task` 與 `review task(…)`）一列；`修復波：<波號,…|—>`。
  - `## 結案`：結案方式（最後一條 `finish <值>`）、狀態（最後一條 `task-close merged|in-tree|abandoned`，沒有就「進行中」）、自主裁定、自動合併（是／否／—，— 表示沒選自動）、退回原因依「；」切開逐條列。
  - `## 時間`：`dk-timeline` 原樣；失敗印「dk-timeline 失敗：<首行>」、整支照常 exit 0。
  - `--all [<dkbo 目錄>…]`：先驗所有引數目錄（不存在或沒 tasks/ → dk_die 點名、stdout 不印任何東西），再印總表（24 欄照契約逐字）與 `## 彙總`（九種＋送不到＋guard＋三大類、退回原因次數多到少、`選自動合併 N 個任務，自動合併 M 個`、`<n> 輪：k 個任務` 分布、`無計畫審查：k 個任務`、`波審查 Important 總數`、`修復波總數`）。時長取 `DK_ROOT=<那個目錄> dk-timeline <任務>` 的「任務」「計畫」列時長欄。
  - 用法錯（未知選項、單一任務多給引數）exit 2；找不到任務 exit 1。
- 夾具（原樣複製，cmp 等於來源）：`tests/fixtures/tasktab-process.md`、`autofinish-process.md`、`flowgap-messages.log`、`highfix-messages.log`；`tests/fixtures/README.md` 尾端加「dk-metrics 的樣本」表（人手算數字）。四份來源都已在 git 追蹤（本倉 public），grep 過不含下游專案名。
- `tests/unit/41_metrics.bats` 17 條：夾具 cmp、AC1 四份夾具數字與五節順序、AC2 錨定／Important 切段／修復波／自動合併與退回／缺 process.md／非 UTF-8 與空行／計畫審查、guard.log、AC3 跨兩個 .dkbo/、不存在目錄、唯讀（find -newer）、用法錯、DK_TASK_DIR 綁定。
- 動手前先 `grep -hE` 掃了主樹 16 個任務的 process.md 核對式子：真實寫法都對得上契約；另見到 `review task(2nd) verdict`（已支援）、`task-close abandoned: <原因>`（第三欄帶冒號，已去掉）、tasktab 每波兩條 `wave-open`（repo 行＋members 行，去重）。

## 測試
### 紅
`tests/run.sh tests/unit/41_metrics.bats`（dk-metrics 尚未存在時）
```
1..17
ok 1 夾具與來源逐位元組相同（原樣複製）
not ok 2 AC1 五節標題逐字、依序；時間節原樣附上 dk-timeline
not ok 3 AC1 highfix：額度 2、送不到 1、波 2 個、逐波 verdict 2 條、整枝評議 1 條
…（3–17 全 not ok）
BW01: `run`'s command `dk-metrics highfix` exited with code 127, indicating 'Command not found'.
```
### 綠
`tests/run.sh tests/unit/41_metrics.bats`
```
1..17
ok 1 夾具與來源逐位元組相同（原樣複製）
ok 2 AC1 五節標題逐字、依序；時間節原樣附上 dk-timeline
…
ok 17 省略任務時取目前綁定的任務（DK_TASK_DIR）
```
（過程中一條紅是我寫錯的期望：fix 任務有三條 review task verdict，期望寫成 2；改成 3。）
- `shellcheck .dkbo/bin/dk-metrics`：零警告；`tests/run.sh tests/unit/35_test_hygiene.bats tests/unit/37_shellcheck.bats tests/unit/41_metrics.bats`：25/25 ok（37 實跑，非 skip）。
- 完整 `tests/run.sh`（含當時同波夥伴已寫入 worktree 的改動）：`1..1000`，1000 ok、0 not ok、0 skip，rc=0。

### 在本倉跑 `dk-metrics --all` 的輸出
指令：`DK_ROOT=/home/bal/project/teamflow/.dkbo /home/bal/project/teamflow/.worktrees/metrics/.dkbo/bin/dk-metrics --all`（rc=0，只讀）

| 專案 | 任務 | 狀態 | 結案方式 | 任務時長 | 計畫時長 | 波數 | 卡審批 | 審批自解 | guard 擋下 | 額度 | 逾時 | 送不到 | 守望死 | herdr 降級 | 計畫審查輪 | 必改走勢 | 波審查輪 | Important | 修復波 | drift | 測試紅 | 自主裁定 | 自動合併 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| teamflow | 2026-09-19-briefrev | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| teamflow | 2026-09-19-flowgap | merged | — | 279m | 15m | 4 | 0 | 0 | — | 2 | 1 | 2 | 0 | 0 | 1 | 第1輪 3 | 7 | 3 | 1 | 0 | 1 | 0 | — |
| teamflow | 2026-09-19-highfix | merged | — | 66m | 6m | 2 | 0 | 0 | — | 2 | 0 | 1 | 0 | 0 | 1 | 第1輪 0 | 3 | 3 | 1 | 0 | 0 | 0 | — |
| teamflow | 2026-09-19-watchtime | merged | — | 123m | 46m | 2 | 0 | 0 | — | 1 | 0 | 0 | 0 | 0 | 1 | 第1輪 2 | 4 | 1 | 1 | 0 | 0 | 0 | — |
| teamflow | 2026-09-20-multirepo | merged | — | 335m | 21m | 5 | 1 | 0 | — | 0 | 1 | 2 | 0 | 0 | 1 | 第1輪 4 | 8 | 4 | 2 | 0 | 0 | 0 | — |
| teamflow | 2026-09-22-tasktab | merged | — | 204m | 28m | 4 | 0 | 0 | — | 3 | 0 | 0 | 0 | 0 | 0 | — | 6 | 4 | 3 | 0 | 0 | 0 | — |
| teamflow | 2026-09-23-ops | merged | — | 234m | 55m | 4 | 0 | 0 | — | 0 | 0 | 2 | 0 | 0 | 1 | 第1輪 7 | 9 | 4 | 3 | 0 | 0 | 0 | — |
| teamflow | 2026-09-24-bklog | merged | — | 516m | 38m | 2 | 0 | 0 | — | 0 | 0 | 1 | 0 | 0 | 1 | 第1輪 7 | 3 | 1 | 0 | 0 | 0 | 8 | — |
| teamflow | 2026-09-24-rest | merged | — | 148m | 60m | 1 | 0 | 0 | — | 0 | 0 | 2 | 0 | 0 | 1 | 第1輪 6 | 2 | 1 | 0 | 0 | 0 | 6 | — |
| teamflow | 2026-09-24-testtrust | merged | — | 453m | 75m | 2 | 0 | 0 | — | 2 | 1 | 0 | 0 | 0 | 1 | 第1輪 2 | 2 | 0 | 0 | 0 | 0 | 4 | — |
| teamflow | 2026-09-25-status | merged | — | 275m | 12m | 1 | 0 | 0 | — | 0 | 2 | 0 | 1 | 0 | 1 | 第1輪 5 | 2 | 0 | 0 | 0 | 0 | 2 | — |
| teamflow | 2026-12-19-autofinish | merged | — | 1078m | 664m | 1 | 0 | 0 | — | 0 | 0 | 0 | 1 | 0 | 1 | 第1輪 15 | 2 | 1 | 0 | 0 | 0 | 5 | — |
| teamflow | 2026-12-19-noprompt | merged | — | 77m | 9m | 1 | 0 | 0 | — | 0 | 1 | 0 | 0 | 0 | 1 | 第1輪 3 | 2 | 3 | 0 | 0 | 0 | 5 | — |
| teamflow | 2026-12-20-brloop | merged | — | 1256m | 599m | 2 | 0 | 0 | — | 0 | 1 | 1 | 1 | 0 | 3 | 第1輪 3 → 第2輪 2 → 第3輪 0 | 2 | 1 | 0 | 0 | 0 | 3 | — |
| teamflow | 2026-12-20-metrics | 進行中 | wait | 203m（進行中） | 194m | 1 | 0 | 0 | — | 0 | 0 | 0 | 0 | 0 | 2 | 第1輪 3 → 第2輪 0 | 0 | 0 | 0 | 0 | 0 | 0 | — |
| teamflow | 2026-12-20-parallel | 進行中 | — | 7m（進行中） | — | 0 | 0 | 0 | — | 0 | 0 | 0 | 0 | 0 | 0 | — | 0 | 0 | 0 | 0 | 0 | 0 | — |

## 彙總
| 事件 | 次數 |
|---|---|
| 卡審批 | 1 |
| 審批自解 | 0 |
| 額度 | 8 |
| 逾時熔斷 | 2 |
| 逾時未熔斷 | 0 |
| 整波逾時 | 4 |
| 閒置 | 3 |
| 守望死 | 3 |
| herdr 降級 | 0 |
| 送不到 | 11 |
| guard 擋下 | —（無紀錄） |
| 大類：卡審批 | 1 |
| 大類：額度 | 10 |
| 大類：逾時 | 7 |

退回原因：—
選自動合併 0 個任務，自動合併 0 個
1 輪：11 個任務
2 輪：1 個任務
3 輪：1 個任務
無計畫審查：3 個任務
波審查 Important 總數：26
修復波總數：11

註：目前只有本任務（metrics）自己有一條 `finish wait`，沒有任何任務有 `finish merge|merge-close` 或 `auto-declined:` 行 —— 結案這一面全是 `—`／0，不代表沒有退回（autofinish 之前的任務根本不寫這兩種行）。guard.log 也全是「無紀錄」（紀錄點本任務內不生效）。數字是給領導對照先前人工統計用，不要求相等。

## 自我審查
- 唯讀：沒有 mktemp、沒有重導寫檔；dk-timeline 與 review.sh 函式也只讀；測試以 find -newer 驗。
- 不重寫時間表、不另寫計畫審查解析：耗時與輪數都呼叫既有實作。
- bash 3.2：沒用關聯陣列／mapfile／${x^^}；`printf -v`、`local -a` 3.2 有。awk 只用 POSIX（match/RSTART/RLENGTH、split、tolower），未用 gawk 專屬。
- 錨定：一律先切掉第一個空白前的時間欄，再對剩餘整行比對；AC2 heredoc 的五種自由文字全不計。

## 疑慮
- 總表的「波審查輪」「Important」欄我定義成**逐波＋整枝評議**加總（＝`## 波審查` 表所有列相加）；brief 只寫欄名沒寫算法。「drift」「測試紅」只有逐波。若領導要排除整枝評議，改 `wave_sum` 兩處即可。
- 「無計畫審查」把有效輪 0（有 brief-review 行但全 skip）與 —（沒有 brief-review 行）都算進去，照 AC3「0 與 — 的任務不進分布，另起一行」理解。
- 舊制任務的計畫審查輪數由 brloop 計：autofinish 被算成「1 輪、必改 15（p1–p5 加總）」—— 那是 brloop 舊制「整份算第 1 輪」的結果，照約束直接取用、不自行修正；讀數字時要知道。
- 「修復波」只要 wave-open 出現在第一條 Important>0 的整枝評議之後就算，所以 tasktab 的波 4（之後順手加的）也算進去；這是 brief 名詞段寫明的近似。
- 單一任務沒有 process.md 時印五節各一行 —、exit 0（brief 只規定 --all 的行為，單一任務我比照不報錯）。
