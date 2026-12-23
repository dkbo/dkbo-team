# BACKLOG 小修第三批 — 需求原文

## 人的原話（2026-12-23，依序）

> 之後不需要看畫面了

> 2 小範圍的部分也需要自動處理到結束的，例如我會說，開始自動修 issue

> 自動修issue

人沒有指定要修哪幾條；挑題的規則是領導提的（原因清楚、範圍小的才修，要人定方向的跳過），人在聽過之後說「自動修issue」。前兩批是 cigreen、minorfix（都已合併）。

## 這一批要修的（原樣貼自 `.dkbo/tasks/BACKLOG.md` 與 minorfix 的 report.md，不是人的話）

| 2026-12-19 | noprompt 整枝評議 Minor 4 | 輪詢與訂閱並行時，同一次寬限內自解可能各記一行 `block self-cleared`（dk-watch 的 task_block_clear 檢查→記錄→刪除無鎖）；目前無程式讀這行 | 日後若有程式讀 self-cleared 行，先在 task_block_clear 加 flock |
| 2026-12-20 | autofinish 整枝評議 Minor 5 | 結案方式的取值邏輯在 `dk-task-new` 與 `dk-brief-check` 各寫一份（兩處註解已互相提醒） | 收進 `lib/brief.sh` 共用 |
| 2026-12-20 | brloop 整枝評議 Minor 2 | `dk-brief-review --recheck` 派的替補，`dk-spawn` 首段提示寫死第 1 輪報告路徑 `state/reviewer-<別名>.report.md`，與複看切片的 `.r<N>.report.md` 不一致；目前只靠複看範本括註「以切片為準」 | 讓 `dk-spawn` 接受報告路徑參數，或由切片覆寫首段提示 |
| 2026-12-22 | parallel 執行中發現 | 重開機或 herdr 重啟後，herdr 還原的員工 pane 沒有 `DK_*` 環境變數：`dk-whoami` 認成 leader、`dk-msg` 送不出、guard 沒掛，員工停住不動（實測兩次） | `dk-resume` 偵測在線員工的 pane 是否還有 `DK_AGENT`，沒有就提示 `dk-spawn <角色> <別名> --resume` |

- Minor 1（不修，尚未記進 BACKLOG）：`.dkbo/bin/dk-metrics:44` 的 `tests failed` 沒錨到 ` (`，多 repo 第一個 repo 名以 `failed` 開頭時，全綠也判成紅。reviewer 實測重現。改成 `tests failed \(` 即可。

## 領導查到的現況（不是人的話）

- noprompt Minor 4 寫「目前無程式讀這行」，現在已經不成立：`dk-metrics` 的「審批自解」數的就是 `block self-cleared` 行，重複記會多算。
- `herdr pane process-info --pane <id>`（0.9.5 實測）回 `.result.process_info.shell_pid` 與 `foreground_processes[].pid`；Linux 上可從 `/proc/<pid>/environ` 看行程啟動時的環境變數。
