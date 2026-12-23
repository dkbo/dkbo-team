# CI 修綠 結案
結果：merged fc7e674   分支：dk/cigreen   波數：1
摘要：merged fc7e674・自主裁定 3 條・遺留 5 條
## 完成
- 11 處「管線接 `grep -q`」（SC2337）改寫成 here-string，分布在 `dk-brief-review`、`dk-spawn`、`dk-task-close`、`dk-task-new`、`dk-watch`；對外行為與訊息不變（AC1）。
- `dk-msg` 的 `queue_leave` 註解同時列 SC2317 與 SC2329（誤報），沒有新增其他 disable（AC2）。
- `ci.yml` 的 shellcheck 清單補上 `hooks/dk-guard`、`tools/changelog-release`、`tests/run.sh`；`37_shellcheck` 新增一條測試守住它與 `sc_targets` 一致，沒裝 shellcheck 也會跑（AC3）。
- `25_docs_policy` 的全形括號斷言不再受 locale 影響（AC4）。
- BACKLOG 刪掉已修的兩列，`changes/2026-12-23-cigreen.md` 已寫（AC5）；本機仿 CI 是綠的（AC6）。
## 未完成 / 遺留
- **GitHub 上的 CI 是否轉綠還沒確認**：本任務沒有 push，只驗到本機仿 CI。
- CI 的 shellcheck 版本沒鎖（依任務範圍），runner 再升級仍可能冒出新警告。
- 舊版 shellcheck（SC2317）與 bash 3.2 本機沒有，未驗。
- Minor 1（不修，尚未記進 BACKLOG）：`README.md:130`、`README.en.md:130` 的 shellcheck 指令是另一份手寫清單，缺 `hooks/dk-guard` 與 `tests/run.sh`，守門測試也不看它。既有問題，下次動 README 時補。
- 沒有未經審查的波。
## 驗證
- backend 交件前跑完整測試（仿 CI 的乾淨環境）：1140 條全過，0 skip；`shellcheck` 0.12.0 對 41 個檔零警告。
- `dk-wave-close` 在 worktree 再跑一次 `tests/run.sh`：通過；所有權比對通過；審查後沒有人再改過檔（`review-covered 1`）。
- 審查：reviewer-a（claude L 檔、effort high）看整份差異，Important 0、Minor 1；自行對跑改寫前後的條件式，四種情形結果一致，並重現了改前的紅。單波任務，此次審查即整枝評議。
- 取紅紀錄在 `state/backend.report.md`。
## 自主裁定（待你複核）
- 2026-12-23T12:08 SC2337 改寫程式，不鎖 CI 的 shellcheck 版本也不關規則 — 競態是真的（lib/repos.sh 註解記過同一個坑，約 3000 次 20 次） — 若錯：改寫若走樣會改變閘的行為，由既有測試與審查擋
- 2026-12-23T12:10 代人過關卡① — 人的原話「自動修issue」，先前已說明關卡①由領導代過 — 若錯：人事後複核，合併可退回
- 2026-12-23T12:36 波 1 審查 Important 0，放行結波；Minor 1（README 的 shellcheck 指令清單不齊）不修、列進 report 遺留 — 既有問題、README 不在本任務所有權與範圍內，reviewer 讀檔確認 — 若錯：照 README 手動跑的人漏掃兩個檔，CI 與 37 仍會擋
## 重要決策
- 2026-12-23T12:08 小範圍修正一路跑到結束，計畫審查收斂後由領導代過關卡① — 人的原話「小範圍的部分也需要自動處理到結束的，例如我會說，開始自動修 issue」與「自動修issue」 — 若錯：人事後在 report.md 複核，合併可 git revert
- 2026-12-23T12:08 結案方式填「自動合併並關 tab」，不 push — 人的原話「之後不需要看畫面了」，領導已說明這個預設 — 若錯：tab 關了看不到畫面，report.md 仍在
- 2026-12-23T12:08 本任務成員可修改 .dkbo/ 底下的腳本，但只能改所有權表劃給自己的檔 — dkbo 改自己 — 若錯：越界由 wave-close 擋下
- 2026-12-23T12:08 brief-check 的所有權 WARN 照舊 — 對外行為不變，引用這些腳本的測試不該紅；紅了就 ESCALATE — 若錯：多一次轉所有權
- 2026-12-23T12:10 採納 p1 必改 1–2 與全部建議 — 都是驗收寫法的漏洞，不改範圍 — 若錯：無
## 給下次的話（≤3 行）
- 員工把完整測試放背景跑時，畫面是閒置的，守望 20 分鐘會推 `[TIMEOUT]`；先看測試行程有沒有在前進，不要急著重派。
- push 後先看 CI 的 `shellcheck` 與 `bats` 兩個 job，才能說 CI 修好了。
## 時間
任務 2026-12-23-cigreen
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-23T11:50 | 2026-12-23T12:55 | 65m | — | — |
| 計畫 | 2026-12-23T11:50 | 2026-12-23T12:10 | 20m | — | — |
| 波 1 | 2026-12-23T12:10 | 2026-12-23T12:54 | 44m | 23m | 3m |
| 結案 | 2026-12-23T12:54 | 2026-12-23T12:55 | 1m | — | — |
