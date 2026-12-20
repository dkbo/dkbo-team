# 結案方式在關卡①決定 結案
結果：merged 6b6f73f   分支：dk/autofinish   波數：1
## 完成
- AC1 brief 範本標頭新增 `結案方式：`；`dk-brief-check` 驗值（非法 FAIL 並列三個合法值，舊 brief 沒這行照過）
- AC2 `dk-task-new --gate1` 把結案方式凍結成 `.task.env` 的 `DK_FINISH`（wait／merge／merge-close），`gate1 approved` 行不變、緊接記 `finish <值>`；`dk-leader --run` 不洗掉它
- AC3–AC6 `dk-task-close --auto`：十個從嚴條件全部成立才合併（不成立的全部列出），否則 exit 6 退回等人、寫 `auto-declined:`、report 第 2 行 ⚠ 原因、發通知；成功路徑寫摘要行；`merge-close` 延遲背景關 tab；整枝評議後另補：verdict 段內 ok 之後又出現別名就不算 ok、未知參數 `dk_die`、讀 `.task.env` 前 `unset DK_FINISH`
- AC7–AC9 run／plan SKILL、`.dkbo/README.md`、頂層 README（中英）、CHANGELOG Unreleased 同步；未達成標記統一為 AC 行尾 `【未達成】`
- 16 檔、+634／−22；新增 55 條測試，全套 916 條綠（shellcheck 實跑）
## 未完成 / 遺留
- `--auto` 沒有實跑過：領導跑的是主樹腳本，本任務自己的結案方式是等人，新行為在本任務內一次都沒生效
- 整枝評議 Minor 3＋8 不修（記 BACKLOG）：verdict 附註裡有 `/` 或 ASCII 冒號（`README.md:109`、`10:21`）時，乾淨任務會被誤退回等人（安全方向，實測）
- 整枝評議 Minor 5 不修（記 BACKLOG）：結案方式取值邏輯在 `dk-task-new` 與 `dk-brief-check` 各一份
- `12_task_close` 背景關 tab 那條測試改成延遲 8 s，單條約 8 s
- 不升版：變更在 CHANGELOG `## Unreleased`，要出貨需另外升版
- 沒有未經審查的波（波 1 L/high 審查即整枝評議，複看 Important 0；`review-covered 1`）
## 驗證
- wave-close 在 worktree 跑 `tests/run.sh` 全綠（`wave-close 1 tests ok`）
- reviewer-a（claude L、effort high）兩輪：首輪 Important 1（run SKILL 故障段仍寫「park 成未達成」）＋ Minor 7 條；修後複看 Important 0，並自行重跑 11 檔 270 條全綠
- 三位 dev 的 report 都有先紅後綠紀錄（state/backend-*.report.md）
## 自主裁定（待你複核）
- 2026-12-20T11:26 ruling: [自主] Minor 1、2、4 本波一併修（backend-close）— 三條都是誤合併方向、改動小；整枝評議 triage 的原則是誤合併方向不留 — 若錯：多一輪修復時間
- 2026-12-20T11:26 ruling: [自主] Minor 6、7 一併修（docs 補升級條一句；close 收緊 531 斷言、把 582 改成不受負載影響的寫法且不弱化「即時返回」的語意）— 改動小、7 是新測試的偶發紅會擋 wave-close — 若錯：無
- 2026-12-20T11:26 ruling: [自主] Minor 3 不修、記 BACKLOG — 前提是實測（reviewer 實測 a: ok (… 772/772) 判 FAIL）：方向是多退回等人、不會誤合併；改成只認 ' / ' 切段會動 AC3 的定義，留給依實跑數據放寬的後續任務 — 若錯：自動合併偶爾白白退回，人手動合併即可
- 2026-12-20T11:26 ruling: [自主] Minor 5 不修、記 BACKLOG — lib/ 不在本波任何人的可改欄，兩處都有註解提醒一起改（實測：reviewer 已讀兩處註解）— 若錯：之後改取值規則漏改一處，16/05 的測試會抓到
- 2026-12-20T11:43 ruling: [自主] Minor 8 不修、併進 Minor 3 的 BACKLOG 條 — 前提是實測（reviewer 實測 README.md:109、10:21 兩種附註判 FAIL）：方向是多退回、不會誤合併；修 Minor 1 才帶出來，再收窄別名形狀要再一輪審查 — 若錯：自動合併偶爾白白退回，人手動合併即可
## 重要決策
- 2026-12-19T23:52 ruling: 本任務成員可修改 .dkbo/ 下的腳本、規則檔與 skill 文件（PROTOCOL 停止條件的例外）— 任務內容就是改 dkbo 自己 — 若錯：越界由 wave-close 的 diff 比對擋下
- 2026-12-19T23:52 ruling: 結案方式在關卡①凍結成 .task.env 的 DK_FINISH，dk-task-close 只讀它、不讀 brief — 執行領導會改 brief，不能讓它自己把等人改成自動合併；也讓 backend-close 不依賴 backend-brief 的解析 — 若錯：人中途想改要手動編輯 .task.env
- 2026-12-19T23:52 ruling: --auto 的退回原因比人講的四種多列三條（未經審查的波、主分支開工後有新 commit、結案方式是等人）— 都屬於「沒驗過」同一類，且全部機械可判 — 若錯：平行任務較常退回等人，關卡①請人確認
- 2026-12-19T23:52 ruling: brief-check WARN 照舊（工作量不均 close L AC×4；無主測試 01/06/09/26/30/33/39）— 四條 AC 都在 dk-task-close 一個檔；無主測試逐一看過，沒有斷言 process 行數、report 全文或 gate1 之後的下一行 — 若錯：員工 ESCALATE 一次補劃所有權
- 2026-12-19T23:54 ruling: 採納 p1 必改 1–4 與 Minor — 補第 ⑧ 條（force 關掉的紅波）；② 改成取最後一條 verdict 或 skipped、只看別名後括號前的文字；④ 的解除條件改成其後有複看 verdict；③ 改用專用標記【未達成】並同步 run SKILL；⑤ 擴到任何非事先 skip: 的 skipped；最後的話寫進 report — 若錯：無
- 2026-12-19T23:54 ruling: 人說的「報告第一行寫明原因」落在第 2 行（第 1 行是標題），摘要行在「結果：」之下（第 3 行）— 不動既有標題與結果行的位置，既有測試與 set_result_line 都認它們 — 若錯：人覺得不夠顯眼，改一行位置
- 2026-12-19T23:56 ruling: brief 改完後重派一位 reviewer 複看整份（人決定）— p1 的 4 處必改裡有 3 處是自動合併的判定規則，重寫後沒人看過 — 若錯：多花一輪審查時間
- 2026-12-20T00:00 ruling: 採納 p2 必改 1–4 與 Minor — ② 只看別名後第一個詞；--auto 的合併衝突回 exit 6 不回 3（另記 merge-conflict 行），本地變更 exit 5 優先；自動合併時任何 drift 都補複看（改 run SKILL 第 5 步）；in-tree 任務不支援自動合併；補第 ⑨ 條沒有整枝評議；process 行首改 auto-declined: 避開 dk-timeline；README 寫 revert 指令 — 若錯：四條的失敗方向都是多退回等人，不是誤合併
- 2026-12-20T00:00 ruling: 複看一輪後不再派第三位 — p2 的四條都是多退回方向、且附了可驗證的改寫，照改即可；剩餘風險由執行階段的 L 檔審查把關 — 若錯：判定規則還有一處寫錯，審查抓到要多一輪修復
- 2026-12-20T00:03 ruling: 撤回「不再派第三位」，再複看一輪 — 兩輪各抓到 4 處代表還沒收斂；loop 的停止條件應該是某一輪必改為 0，不是領導覺得夠了 — 若錯：多花一輪審查時間
- 2026-12-20T00:07 ruling: 採納 p3 必改 3（process 行一律錨定行首，唯一一條誤合併方向）與必改 1 的 ⑧ 改寫；必改 2 改採替代方案——多 repo 任務帶 --auto 一律退回 — 多 repo 的 base、測試行格式、revert 都逐 repo 不同，交棒路徑也沒實跑過，先不支援比寫一套沒法實測的判定穩 — 若錯：多 repo 專案暫時用不到自動合併，之後另開任務補
- 2026-12-20T00:07 ruling: 採納 p3 Minor — ⑤ 補「verdict 全 skipped」與「找不到波次列」；背景關 tab 行程導 /dev/null 並測即時返回；run SKILL 第 4 步補「複看後記新 verdict」 — 若錯：無
- 2026-12-20T00:07 ruling: 必改數 4→4→3，照「某一輪必改為 0 才過關卡①、上限 4 輪」再派第 4 輪（最後一輪）— 若仍有必改，把走勢給人決定
- 2026-12-20T00:11 ruling: 採納 p4 必改 1、2 與 Minor — 兩條都是誤合併方向：降級不修的 Important 不得由領導自己補 ok verdict（撤回 p2 Minor 帶進來的那半句）；⑨ 只認「單波」「修復波」兩種被取代的 skipped，其餘 skipped 與全 skipped 的 verdict 都算沒有整枝評議；沒有 DK_TEST_CMD 也退回；exit 1 的處理補一句 — 若錯：無，方向都是多退回
- 2026-12-20T10:07 ruling: 人選「縮小範圍再定案」：AC3 整條改寫成九個從嚴的正面條件（全部成立才合併），拿掉所有解除條件——紅過、跳過、審後改過一律等人 — 四輪審查的漏洞都出在解除條件與既有流程的交界；自動合併是不經人同意進 master，寧可太保守 — 若錯：自動合併較少發生，依實跑數據另開任務放寬
- 2026-12-20T10:11 ruling: 採納 p5 必改 1、2 與 Minor — request.md 補記人在四輪之後的決定原話與領導的理解；加第 ⑩ 條（任務分支 HEAD 必須是最後一次結波的 commit，擋結波後的手動 commit）；「單波」skipped 只在只有一個波號時才算；README 寫明多數任務仍會停在關卡③ — 若錯：無，方向都是多退回
- 2026-12-20T10:12 ruling: 採納 p5 複看的必改 1 與兩條 Minor — AC8 的「四種硬條件」改成乾淨跑完才合併的說法並加反向斷言；CHANGELOG 補結波後手動 commit；AC4 註明合併夾具要有 commit 行 — 若錯：無
- 2026-12-20T11:26 ruling: Important 1 照修（backend-docs 改 run SKILL 故障段兩處 park 成未達成 → 【未達成】標記並加反向斷言）— AC7 明文要求、且是誤合併方向 — 若錯：無
## 給下次的話（≤3 行）
- 第一個 `結案方式：自動合併` 的任務就是 `--auto` 的首次實跑：看 `auto-declined:` 的原因是不是只剩 verdict 附註格式（BACKLOG Minor 3/8），是的話優先修
- 計畫審查五輪才收斂，收斂點是人把範圍縮成「只認乾淨跑完」；判定規則類任務先定從嚴再談放寬
## 時間
任務 2026-12-19-autofinish
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-19T23:50 | 2026-12-20T17:48 | 1078m | — | — |
| 計畫 | 2026-12-19T23:50 | 2026-12-20T10:54 | 664m | — | — |
| 波 1 | 2026-12-20T10:55 | 2026-12-20T11:49 | 54m | 46m | 26m |
| 結案 | 2026-12-20T11:49 | 2026-12-20T17:48 | 359m | — | — |
