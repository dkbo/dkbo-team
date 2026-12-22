# tests/fixtures

`dk-timeline` 的來源樣本。都是**真實跑過的 process.md**，不是手編的假資料 —— 時間表這種
東西只要 token 的形狀對不上就靜默算錯，用真 log 才擋得住。

| 檔 | 來源 | 人手算出的數字 |
|---|---|---|
| `highfix-process.md` | `.dkbo/tasks/2026-09-19-highfix/process.md` 原樣複製 | 任務 66m、計畫 6m、波 1 27m（dev 19m、審查 7m）、波 2 16m（dev 1m、審查 3m）、結案 6m |
| `flowgap-process.md` | `.dkbo/tasks/2026-09-19-flowgap/process.md` 原樣複製 | 任務 279m、計畫 15m、波 1 148m（dev 22m、審查 125m）、波 2 16m（dev 1m、審查 4m）、波 3 21m（dev 0m、審查 5m）、波 4 23m（dev 0m、審查 6m）、結案 42m |
| `crossday-process.md` | **手改**：highfix 的每個時間戳整批 +3 小時 | 跨日樣本（20:39 → 23:39，結案落在隔天 00:45）。時長與 highfix 逐欄相同，差別只在日期進位 |

`crossday-process.md` 的存在理由：`dk_ts_minutes` 不准用 `date -d`／`date -j`／`mktime`，
曆法是自己算的，而「只在同一天內對」的實作在單日樣本上完全看不出來。波 2–4 的 dev 分鐘偏小
是當時假聚合留下的，dk-timeline 忠實反映 log 即可，不要「修正」樣本。

## dk-metrics 的樣本

`dk-metrics`（`tests/unit/41_metrics.bats`）除了上表的 highfix、flowgap 兩份 process.md，另讀下面四份。
同樣是原樣複製（`cmp` 等於來源）；錨定、壞行、缺檔這類邊界情況在測試裡用 heredoc 造，不改這裡的檔。

| 檔 | 來源 | 人手算出的數字 |
|---|---|---|
| `highfix-process.md`（同上表） | 同上 | 額度（`limit … → kind … down`）2、其他中斷 0；波 2 個（1、2）；逐波 verdict 共 2 條（各 1）、Important 皆 0；`review task verdict` 1 條、Important 3；修復波 2 |
| `highfix-messages.log` | `.dkbo/tasks/2026-09-19-highfix/messages.log` 原樣複製 | `[UNDELIVERED]` 1 條（dev 對 qa 送 `[DONE]`，那一波沒有 qa） |
| `flowgap-process.md`（同上表） | 同上 | 額度 2、整波逾時（`timeout wave 1 (60min)`）1、其他中斷 0；波 4 個；逐波 verdict 共 6 條（波 1 三條、首條 Important 1；波 2–4 各 1）；`wave-close 1 tests failed` 1 條；`review task verdict` 1 條、Important 2；修復波 4 |
| `flowgap-messages.log` | `.dkbo/tasks/2026-09-19-flowgap/messages.log` 原樣複製 | `[UNDELIVERED]` 2 條 |
| `tasktab-process.md` | `.dkbo/tasks/2026-09-22-tasktab/process.md` 原樣複製 | 額度 1、逾時熔斷（`timeout … → kind … down`）2（其中一條帶 ` (quota?)`）、三大類的「逾時」0（`ruling:` 裡寫的 `[TIMEOUT]` 不算）；波 4 個（每波兩條 `wave-open`，去重）；逐波 verdict 各 1；整枝評議 2 條（`review task verdict` 與 `review task(2nd) verdict`），首條 Important 4；修復波 2、3、4 |
| `autofinish-process.md` | `.dkbo/tasks/2026-12-19-autofinish/process.md` 原樣複製 | 守望死 1 次（events 與 poll 兩行同一時間戳 10:07）；`ruling: [自主]` 5 條；波 1 個、審查 2 輪、首條 Important 1；`review task skipped:` 1 條；沒有 `finish ` 行（結案方式 `—`）；第 18 行 `ruling:` 裡提到的 `auto-declined` 不算（退回原因為空） |

首次通過率的席次人數（人手數 `spawn` 行：依波號與成員去重，不含 reviewer）。這四份都早於 `model` 行，
模型與 effort 一律「未記錄」：

| 檔 | 席次人數 |
|---|---|
| `highfix-process.md` | claude L 1（波 1）、claude M 1（波 2） |
| `flowgap-process.md` | claude L 1（波 1）、claude M 3（波 2–4） |
| `tasktab-process.md` | claude M 7（波 1–3 各 2、波 4 一位；波 2 起 `wave-open` 名單寫 S，實際派的是 M，以 `spawn` 行為準） |
| `autofinish-process.md` | claude L 1、claude M 2（都在波 1） |
