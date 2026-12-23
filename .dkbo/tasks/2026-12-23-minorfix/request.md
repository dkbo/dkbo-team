# BACKLOG 小修第二批 — 需求原文

## 人的原話（2026-12-23，依序）

> 之後不需要看畫面了

> 2 小範圍的部分也需要自動處理到結束的，例如我會說，開始自動修 issue

> 自動修issue

人沒有指定要修哪幾條；挑題的規則是領導提的（原因清楚、範圍小的才修，要人定方向的跳過），人在聽過之後說「自動修issue」。第一批是 cigreen（已合併 fc7e674）。

## 這一批要修的（原樣貼自 `.dkbo/tasks/BACKLOG.md` 與 cigreen 的 report.md，不是人的話）

| 2026-12-20 | metrics 整枝評議 Minor 2／3／5 | 41 的錨定測試沒斷言逾時熔斷 0 與大類額度 0；guard 擋下用 `grep -c .`、逐樣式表濾 <3 欄的行（guard 寫不出壞行，讀碼確認）；`timeline()` 用 `2>&1`，dk-timeline 的警告會混進時間節 | 下次動 dk-metrics 時順手補斷言、時間節改 `2>/dev/null` 並另印錯誤摘要 |
| 2026-12-20 | metrics 修復波 2 Minor 1／2 | `41_metrics.bats:253` 彙總斷言的 `\|\|` 退路多餘、`總數：N` 子字串未錨行尾；`:246`／`:252` Important 期望值取自單一任務表加總而非寫死（reviewer 實測舊碼 3、新碼 1，目前分得開） | 下次動 41 時錨行尾、寫死 flowgap 的逐波 Important |
| 2026-12-22 | parallel 整枝評議第 3 輪 Minor 1 | `dk-task-close` 的 `sync_state`：最後一條結波 sha 在 repo 裡找不到時停在 exit 1，訊息沒說是哪個 sha（讀碼推論，未實測） | 下次動 dk-task-close 時把 sha 印進訊息 |
| 2026-12-23 | tierstats 整枝評議 Minor 1 | 多 repo 專案第一次結波就 `--force` 且測試紅，`wave-close` 行第 4 欄是 repo 名，`dk-metrics` 不觸發待歸屬，該席印成「通過」（reviewer 實測） | 待歸屬條件 (b) 的比對也收 `wave-close <N> tests <repo> failed` 開頭的行，補一條多 repo 測試 |
| 2026-12-23 | tierstats 整枝評議 Minor 2／3 | run SKILL 沒寫「先記 `rework` 再 `--handoff`」（順序反了返工數到接手席）；`dk-task-close` exit 7「照同樣處理」沒說 `rework … tests` 的波號填哪個 | 下次動 run SKILL 時各補半句（行數上限 60） |
| 2026-12-23 | tierstats 整枝評議 Minor 4 | 領導送 `[BUG]` 給 pm 也印返工提醒，但 pm 不成席，照做只會多一條「對不上席次的返工行」 | 下次動 dk-msg 時提醒那段比照自動記的那段排除 pm |

- Minor 1（不修，尚未記進 BACKLOG）：`README.md:130`、`README.en.md:130` 的 shellcheck 指令是另一份手寫清單，缺 `hooks/dk-guard` 與 `tests/run.sh`，守門測試也不看它。既有問題，下次動 README 時補。
