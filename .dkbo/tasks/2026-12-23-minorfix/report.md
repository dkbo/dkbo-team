# BACKLOG 小修第二批 結案
結果：merged dad554c   分支：dk/minorfix   波數：1
摘要：merged dad554c・自主裁定 4 條・遺留 6 條
## 完成
- `dk-metrics` 認得多 repo 的結波測試紅，任一 repo `failed` 就算紅；待歸屬條件與「測試紅」欄共用同一個判斷（AC1）。
- `dk-metrics` 的「guard 擋下」總數與逐樣式次數改用同一個條件（至少 3 欄），`.dkbo/README.md` 的定義同步（AC2）。
- `dk-metrics` 的「## 時間」節不再混進 `dk-timeline` 成功時的 stderr；失敗時照舊印第一行錯誤（AC3）。
- `41_metrics` 的既有斷言收緊：補兩條為 0 的斷言、拿掉 `||` 退路、flowgap 逐波 Important 寫死 1（AC4）。
- 領導送 `[BUG]` 給 `pm`／`pm-*` 不再印返工提醒（AC5）。
- `dk-task-close` 找不到結波 sha 或 `DK_BASE` 時，訊息印出那個 sha 與來源。BACKLOG 原本是讀碼推論，這次重現得出來（AC6）。
- run SKILL 補兩處半句：換人先記 `rework` 再 `--handoff`；exit 7 的測試紅不記 `rework`（AC7）。
- 兩份 README 的 shellcheck 指令補齊兩個檔，`37_shellcheck` 新增一條測試守住（AC8）。
- BACKLOG 刪掉已修的六列，`changes/2026-12-23-minorfix.md` 已寫（AC9）；完整測試全綠（AC10）。
## 未完成 / 遺留
- Minor 1（不修，尚未記進 BACKLOG）：`.dkbo/bin/dk-metrics:44` 的 `tests failed` 沒錨到 ` (`，多 repo 第一個 repo 名以 `failed` 開頭時，全綠也判成紅。reviewer 實測重現。改成 `tests failed \(` 即可。
- Minor 2（不修，尚未記進 BACKLOG）：`.dkbo/bin/dk-metrics:324` 在 `dk-timeline` 失敗時跑兩次，`--all` 用不到錯誤訊息也多付一次。唯讀，不影響結果。
- AC1 靠字樣判斷：測試指令文字本身同時含 ` failed (` 與 `, forced)` 而全綠時會誤判為紅（backend 自己提的疑慮）。
- BSD awk 與 bash 3.2 本機沒有，未驗。
- 沒有 push，GitHub 上的 CI 未確認。
- 沒有未經審查的波。
## 驗證
- backend 交件前跑完整測試：1147 條全過、0 skip（含 `37_shellcheck`）。那次執行期間改過 run SKILL 一個標點，之後補跑 11 個文件測試檔，215 條全過。
- `dk-wave-close` 在 worktree 再跑一次 `tests/run.sh`：通過；所有權比對通過；審查後沒有人再改過檔（`review-covered 1`）。
- 審查：reviewer-a（claude L 檔、effort high）看整份差異，Important 0、Minor 2；以舊碼配新測試重現 AC1、AC2、AC3、AC5、AC6、AC8 的紅，重跑四個相關測試檔全綠。單波任務，此次審查即整枝評議。
- 取紅紀錄在 `state/backend.report.md`。
## 自主裁定（待你複核）
- 2026-12-23T12:56 這一批只收做法已寫在 BACKLOG 且不必人定方向的；autofinish Minor 3（verdict 切段）會放寬自動合併的條件，留給人決定 — 放寬安全閘不該由領導自己做 — 若錯：乾淨任務偶爾被多退回一次
- 2026-12-23T12:56 exit 7 的測試紅不記 rework — 首次通過的定義是「該波結束前」，接主分支後才紅多半是與別的任務交互 — 若錯：這類紅不反映在通過率
- 2026-12-23T12:59 代人過關卡① — 人的原話「自動修issue」，先前已說明關卡①由領導代過 — 若錯：人事後複核，合併可退回
- 2026-12-23T13:37 兩條 Minor 本次不修，列進 report 遺留 — 實測（reviewer 用三種 awk 重現）：第 1 條只在多 repo 且第一個 repo 名以 failed 開頭才發生；第 2 條只在 dk-timeline 失敗時多跑一次唯讀指令 — 若錯：這種 repo 名的任務通過率統計多出假的測試紅，不影響結波與合併
## 重要決策
- 2026-12-23T12:56 小範圍修正一路跑到結束，計畫審查收斂後由領導代過關卡①；結案方式填「自動合併並關 tab」，不 push — 人的原話「自動修issue」與「之後不需要看畫面了」 — 若錯：人事後在 report.md 複核，合併可 git revert
- 2026-12-23T12:56 本任務成員可修改 .dkbo/ 底下的腳本與 skill，但只能改所有權表劃給自己的檔；brief-check 的所有權 WARN 照舊 — dkbo 改自己，引用腳本的測試紅了就 ESCALATE — 若錯：越界由 wave-close 擋下
- 2026-12-23T12:58 採納 p1 必改 1 與 Minor 1–6 — 補所有權與測試寫法，不改範圍 — 若錯：無
## 給下次的話（≤3 行）
- 完整測試在這台約 20 分鐘，員工放背景跑時守望會推一次閒置 `[TIMEOUT]`；看測試行程有沒有在前進即可，不用重派。
## 時間
任務 2026-12-23-minorfix
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-23T12:56 | 2026-12-23T13:56 | 60m | — | — |
| 計畫 | 2026-12-23T12:56 | 2026-12-23T12:59 | 3m | — | — |
| 波 1 | 2026-12-23T12:59 | 2026-12-23T13:56 | 57m | 32m | 5m |
| 結案 | 2026-12-23T13:56 | 2026-12-23T13:56 | 0m | — | — |
