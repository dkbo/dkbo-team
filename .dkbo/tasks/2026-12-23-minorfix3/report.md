# BACKLOG 小修第三批 結案
結果：merged f9685fd   分支：dk/minorfix3   波數：1
摘要：merged f9685fd・自主裁定 3 條・遺留 6 條
## 完成
- `dk-metrics` 的 `testred` 錨到 `tests failed (`，repo 名以 `failed` 開頭而全綠的結波行不再判成紅（AC1）。
- `dk-watch` 的審批自解改用 `mv` 原子認領，輪詢與訂閱同時處理同一個標記時只記一行 `block self-cleared`，不靠 `flock`；建立標記改成不覆寫，通知過的標記不會被誤記成自解（AC2）。
- 結案方式的解析收成 `lib/brief.sh` 的 `dk_brief_finish`，`dk-brief-check` 與 `dk-task-new --gate1` 共用（AC3）。
- `dk-spawn` 新增 `--report`，第 2 輪起的計畫複看替補與輪內補派拿到正確的 `.r<N>.report.md`；複看範本那句同步改寫（AC4）。
- `dk-resume` 會對沒有 `DK_AGENT` 的員工 pane 印提示與重派方式，只提示、不動 pane；README 疑難排解補一列（AC5）。
- BACKLOG 刪掉已修的四列，`changes/2026-12-23-minorfix3.md` 已寫（AC6）；完整測試全綠（AC7）。
## 未完成 / 遺留
- Minor 1（不修，尚未記進 BACKLOG）：`.dkbo/bin/dk-watch:201` 輪詢與訂閱都在對方記 `notified` 之前讀過標記時，會各通知一次審批、各記一行 `blocked`。原本就有的行為；依據是 backend 與 reviewer 讀碼，沒有實測重現。
- Minor 2（不修，尚未記進 BACKLOG）：`.dkbo/bin/dk-spawn:18` 的 `--report` 放最後又漏了值時，直接 exit 1 而沒有訊息（`--tier`、`--kind` 同樣）。目前唯一的呼叫端不會觸發，依據是 reviewer 讀碼。
- AC5 的限制：靠 `.panes` 記的 pane id，還原後 id 若變了就查不到、不會印；沒有 `/proc` 的系統（macOS）一律不印。沒有用真的 herdr 重啟驗過，只在真環境確認了正常 pane 的 `shell_pid` 有 `DK_AGENT`。
- bash 3.2 本機沒有，未驗。
- 沒有 push，GitHub 上的 CI 未確認。
- 沒有未經審查的波。
## 驗證
- backend 第一次交件前跑完整測試：1159 條全過、0 skip（含 `37_shellcheck`）。
- 審查後修復 Important 1，backend 重跑 `09_watch`、`26_watch_events`、`37_shellcheck` 共 143 條全過、0 skip。
- `dk-wave-close` 對修復後的碼再跑一次完整 `tests/run.sh`：通過；所有權比對通過；最後一次審查後沒有人再改過檔（`review-covered 1`）。
- 審查：reviewer-a（claude L 檔、effort high）兩輪。第 1 輪 Important 1、Minor 2；修復後複看 Important 0。單波任務，此次審查即整枝評議。
- 新測試共 13 條。reviewer 拿第一批 12 條對舊碼跑，11 條紅，另一條（`--report` 路徑檢查）是防退化；第 13 條對修復前的 `dk-watch` 紅、修復後綠。
- 取紅紀錄在 `state/backend.report.md`。
## 自主裁定（待你複核）
- 2026-12-23T13:58 還原的 pane 只提示、不自動重派 — BACKLOG 寫的做法就是提示；自動重派會關掉可能還在工作的 pane — 若錯：領導要自己照提示打一次指令
- 2026-12-23T14:01 代人過關卡① — 人的原話「自動修issue」，先前已說明關卡①由領導代過 — 若錯：人事後複核，合併可退回
- 2026-12-23T14:44 Important 1 照修，Minor 1、2 本任務不修、記 BACKLOG（目前只記在上面的遺留段）— Important 是本次改動引入且 reviewer 實測重現；Minor 1 是原本就有的行為，Minor 2 唯一呼叫端不會觸發（reviewer 讀碼判斷）— 若錯：極少數情況多一次審批通知，或手打 --report 漏值時看不到原因
## 重要決策
- 2026-12-23T13:58 小範圍修正一路跑到結束，計畫審查收斂後由領導代過關卡①；結案方式填「自動合併並關 tab」，不 push — 人的原話「自動修issue」與「之後不需要看畫面了」 — 若錯：人事後在 report.md 複核，合併可 git revert
- 2026-12-23T13:58 本任務成員可修改 .dkbo/ 底下的腳本與文件，但只能改所有權表劃給自己的檔；brief-check 的所有權 WARN 照舊 — dkbo 改自己，引用腳本的測試紅了就 ESCALATE — 若錯：越界由 wave-close 擋下
- 2026-12-23T14:00 採納 p1 必改 1–2 與 Minor 1–7；還原 pane 的提示選完整版（帶回原本的 kind／檔位／模型，reviewer 改走關掉再補派） — 照貼會派錯人的提示比沒有提示更糟 — 若錯：dk-resume 多一段判斷
## 給下次的話（≤3 行）
- 完整測試約 20 分鐘，交件前與結波各跑一次；`DK_WAVE_TIMEOUT_MIN` 60 分鐘在有一輪修復時會超過，看測試行程有在前進就不用處理。
## 時間
任務 2026-12-23-minorfix3
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-23T13:58 | 2026-12-23T15:09 | 71m | — | — |
| 計畫 | 2026-12-23T13:58 | 2026-12-23T14:01 | 3m | — | — |
| 波 1 | 2026-12-23T14:01 | 2026-12-23T15:09 | 68m | 47m | 13m |
| 結案 | 2026-12-23T15:09 | 2026-12-23T15:09 | 0m | — | — |
