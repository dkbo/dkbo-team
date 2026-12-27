# 員工改由子代理擔任（二選一） 結案
結果：merged（只進比較用分支，不開 PR）   分支：dk/subworker   波數：1（審查退回修正 1 次）
摘要：專案設定 `DK_WORKERS=panes|subagents`、開任務可 `--workers` 臨時改；子代理模式不用 herdr，照走完整流程。
## 完成
- AC1–AC17：設定與任務凍結、`dk-spawn` 印 Agent 工具參數與 `--started` 登記、`dk-msg --as`、只准 claude、無 herdr 可跑、安裝選項、三份 README 與各 skill 篇、changes 小檔。
- AC18：暫存專案實跑，見「驗證」。
## 未完成 / 遺留
- 子代理模式沒有守望（逾時、額度偵測），沒有各自的 pane 可看，也不掛員工 guard；已寫進 README 的限制。
- `/clear` 時還在跑的背景子代理會不會停：官方文件沒寫，沒有驗證；流程上以 `dk-resume` 加重派接回。
- `dk-pending`、`dk-ship` 的桌面通知仍會試著叫 herdr（沒裝就略過），不影響流程。
- Minor 不修：`--abandon` 不擋開著的波（與窗格模式一致）；`dk-msg` 的 `[DECISION]` 在長度檢查前就記 log。
- bash 3.2 沒有實跑，只有靜態檢查與可攜性測試。
- `dk-brief-review` 沒有 `--effort` 旗標，跟既有窗格模式一樣。
## 驗證
- `tests/run.sh --changed 04a619a` 分 4 份：2022 ok、8 not ok；同樣 8 條在乾淨的 04a619a 也紅（09_watch 兩條、12_task_close 無 flock、26_watch_events 兩條都收、39_procs 三條、45_ship pushurl）。shellcheck 零警告（員工回報）。
- CI 第一次 shellcheck 紅（0.11.0 報 SC2034，本機 0.12.0 不報），修 1 輪：`DK_WORKERS` 加進 `export`；用 CI 同一條指令跑 0.9.0–0.12.0 零警告（員工回報）。
- 新測試 52 條：59_subagents 41、25_docs_subworker 11。
- AC18 實跑（暫存專案、PATH 無 herdr、真的子代理）：

| 步驟 | 結果 |
|---|---|
| `install.sh`（無 herdr、沒帶選項） | 擋下並提示選項，rc 1 |
| `install.sh --workers subagents` | rc 0 |
| `dk-task-new`、`dk-brief-check`、`dk-brief-review` | rc 0；計畫審查員派出、登記、留 [DONE]，結論可以開工 |
| `--gate1`、`dk-leader --run`、`dk-wave-open 1` | rc 0 |
| `dk-spawn backend --kind codex` | 擋下、說明兩條出路，rc 1 |
| `dk-spawn backend` → Agent 工具 → `--started` | 員工改檔、測試通過、`--as` 留 [DONE] |
| `dk-msg` ＋ SendMessage 續傳訊 | 同一位員工接續原上下文，回 [FIXED] |
| `dk-review-pack`、`dk-review` | 等級 small，一位審查員，Important 0 |
| `dk-wave-close`、`dk-task-close` | 沒有 report.md 時擋下（rc 1），補上後合併，rc 0 |

- 實跑的出入：腳本印的 effort 是審查角色的分檔（計畫審查 medium、波審查 high），實際照指定一律用 low 派，所以那個專案的模型紀錄與實際不符。
## 自主裁定（待你複核）
- AC7 補充：沒帶 `--as` 送 leader 仍拒絕，但 `[DECISION]` 先記進 messages.log；若錯代價：多一行紀錄。
- AC6b 補充：停手提醒也比對派工時的 state 快照；若錯代價：多印一行提醒。
- 結波放行 8 條紅（起點也紅）；若錯代價：有一條其實是回歸要另修。
## 重要決策
- 佇列任務一律窗格模式；子代理模式只准 claude，其他一律擋下、不代換。
- 不另做 `.claude/agents` 定義檔，直接用 general-purpose 子代理。
- 本任務自己不起 herdr，員工與審查員是一般子代理（opus、low，使用者指定）。手寫紀錄的步驟：dk-task-new、dk-brief-review、關卡①、dk-leader --run、dk-spawn、dk-review、dk-msg、dk-wave-close、dk-task-close。
## 給下次的話（≤3 行）
- 背景起整套測試不要用 nohup，會讓行程類測試多紅一條；分 4 份並行約 10 分鐘。
## 時間
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-27T02:01 | 2026-12-27T03:17 | 76m（進行中） | — | — |
| 計畫 | 2026-12-27T02:01 | 2026-12-27T02:04 | 3m | — | — |
| 波 1 | 2026-12-27T02:04 | 2026-12-27T03:17 | 73m | 29m | 34m |
| 結案 | 2026-12-27T03:17 | — | — | — | — |
