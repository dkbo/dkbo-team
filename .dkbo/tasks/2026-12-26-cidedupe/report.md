# CI 去重複 結案
結果：merged 9d35f2d   分支：dk/cidedupe   波數：
摘要：merged 9d35f2d・自主裁定 2 條・遺留 6 條
## 完成
- 新增 `tools/ci-dedupe`：同一個 git tree 的整套 bats 已有有效證據，就讓 `master` 的推送、`release/*`／`hotfix/*` 到 `master` 的 PR 跳過；PR 在分支那次正在跑時也可跳過。查不到、查詢失敗、看不懂都照跑。
- `ci.yml`：test job 加判斷步驟、整套記號步驟與 `actions: read`；job 本身不會被 skip，`publish` 的條件沒動。
- 證據作廢：同一個 tree 有一樣新或更新的 `failure`，先前的證據不算。
- 說明：`changes/README.md`、`README.md`、`README.en.md` 各改到相關段落；小檔 `changes/2026-12-26-cidedupe.md`。
- 測試 +24（57 有 21 條、54 加 3 條）。AC1–AC13 都過審。
## 未完成 / 遺留
- 真實 API 唯讀試跑過，GitHub Actions 上真的跳過仍未驗證，要等下次發正式版。
- 不修的 Minor：分支那次已有分片紅、但還在跑時，PR 仍會跳過並先綠；合併前要看分支那次也綠。`master` 仍要有效證據才會跳過（`tools/ci-dedupe` 的 `running`）。
- 不修的 Minor：較新的 `timed_out`（與取消）不會讓證據作廢，只認 `failure`。
- 失敗紀錄與成功紀錄各只看最近 100 筆。
- 整套 `tests/run.sh` 沒有跑，只跑 brief 指定的測試閘；到 `beta` 的 PR 也只跑精簡版。
- 沒有未經審查的波。reviewer b 審到 13:16 的差異包，之後的一處修正只由 a 複看。
## 驗證
- 測試閘：結波時由 `dk-wave-close` 在任務分支跑過，通過；成員與 reviewer a 各自跑的結果都是 328 條 ok、0 條 not ok、9 條既有 skip。
- `shellcheck tools/ci-dedupe` 零警告；`publish.yml`、`prepare-release.yml` 對 base 零差異。
- 審查：波 1 兩位 reviewer（heavy，L 檔 high effort），共 3 輪；Important 1 條（README 中文語意過寬）已修，最後都是 0 條。單波，這次審查即整枝評議。
- 改壞檢查：成員與兩位 reviewer 各自改壞多處；沒變紅的只有 reviewer b 第一輪的 2 種，b 判斷不會造成誤放。
## 自主裁定（待你複核）
1. `README.md`、`README.en.md` 劃給 it，只准改 shellcheck 清單與 CI 說明各一行 — 測試 37 要求清單同一集合，CI 說明改完會過時 — 若錯：退回兩檔各兩行。
2. 修 a 的新 Minor（失敗紀錄缺 `head_repository` 要照跑），只請 a 複看；`timed_out` 不作廢證據維持不修 — 前者實測會誤放，後者符合開任務的 session 給的定義 — 若錯：前者多花一輪；後者要同內容重跑又剛好逾時才會誤放。
## 重要決策
- 三個無主測試檔的 WARN 不改所有權 — 只把 `ci.yml` 當夾具或路徑樣本 — 若錯：PR 的 CI 紅，補一波。
- 計畫審查的 11 條 Minor 採納 1–9 與 11；結案方式維持等人，由開任務的 session 結案與交付 — 本機測試指令有覆寫，不能自動合併 — 若錯：人多看一次。
- 計畫不停下給人看、直接開工 — 使用者原話「開工，CI 全綠就合併並關掉」 — 若錯：在 PR 或 beta 上看到再改。
- 審查第一輪的 Important 1 與五條 Minor 同一輪修，「PR 先綠」那條不修 — 屬使用者同意過的例外 — 若錯：紅的內容可能先合進 `master`，但不會發布。
- 自主裁定兩條見上一節。
## 給下次的話（≤3 行）
- 下次發正式版時看 CI log：`release/*` 那次要有「整套 bats 跑完且全綠」，PR 與 `master` 要印出跳過的理由與連結。
- 查 GitHub 紀錄的判斷，要連「欄位缺漏」與「先綠後紅」一起設計反例。
## 時間
任務 2026-12-26-cidedupe
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-26T12:51 | 2026-12-26T13:27 | 36m | — | — |
| 計畫 | 2026-12-26T12:51 | 2026-12-26T12:58 | 7m | — | — |
| 波 1 | 2026-12-26T12:59 | 2026-12-26T13:26 | 27m | 8m | 18m |
| 結案 | 2026-12-26T13:26 | 2026-12-26T13:27 | 1m | — | — |
