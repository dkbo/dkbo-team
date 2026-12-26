# CI 去重複 — 計畫審查第 2 輪（只複查改過的地方）
第 1 輪你提了意見，領導已照那些意見改過 brief。這一輪**只複查改過的地方**，不必整份重讀。
你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、不派工、不寫程式。
意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（依序）
1. 讀最下面的 diff：第 1 輪你讀的那一份 brief → 現在的 brief。
2. 到現在的 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/brief.md 讀改過的段落，以及**引用到**改過內容的段落（驗收標準、檔案所有權、
   共用契約、波次表常互相引用）：改了一處，別處有沒有跟著對不上？
   要對照人的原話時看需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/request.md。
3. 讀第 1 輪的報告，**逐條核對**每一條必改有沒有真的解決。沒解決的、修法引出新問題的，
   都寫進下面前四段裡對應的那一段，並算進必改：
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/state/reviewer-p1.report.md

## 全域約束（全文）
保守優先：錯殺（多跑一次）可以，誤放（沒跑過卻跳過）不行；master 一定要有效證據，唯一例外是 PR 可因分支那次正在跑而跳過（使用者看過提案同意）。判斷腳本自己壞掉、逾時、沒輸出、輸出看不懂，結果都是照跑整套，不會讓 job 紅，也不會讓 publish 被 skip
不減少測試內容、不改 `tests/run.sh`、`tests/helpers.bash`、`tests/stub/`、`publish.yml`、`prepare-release.yml`、`.dkbo/VERSION`、`CHANGELOG.md`；不改分片方式
既有測試不刪、不放寬；只有斷言的正是 ci.yml 本次改掉的結構時可改（37 的步驟抽取輔助函式、54 的「if 只有一個」），改完要守得一樣嚴，report 逐條列新舊
bash 3.2+ 語法、只用 runner 內建的 gh、jq、git、timeout；shellcheck 零警告（執行檔 `/tmp/claude-0/s/228657440337/scratchpad/sc/bin/shellcheck`，把它的目錄放進 PATH，37 才不會跳過）
workflow 裡不把可由外人控制的字串（分支名等）直接插進 `run:`，一律走 env
GitHub 上真的跳過要等下次發正式版，標「未驗證」，不要寫成已驗證；本倉 public，不寫 email、session 連結
文案是繁體中文、簡短白話。例外：本任務的成員可以修改 `.dkbo/` 以外劃給自己的檔；工作最後由主樹的 `claude/ci-dedupe` 開 PR 到 beta，由領導交付；成員不推任何東西、不呼叫會寫入 GitHub 的 API

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `大`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/state/reviewer-p1.r2.report.md，格式固定
（以這裡的路徑為準，每一輪各寫一份、不覆寫上一輪的。各段只寫跟改過的地方有關的，沒有就寫「無」）
## 需求覆蓋
（逐條對照 request：人要的每一件事，brief 有沒有對應的驗收標準？
  漏的列出來，指明 request 的哪一段沒有被接住）
## 驗收標準可驗證性
（逐條 AC：能不能明確判定過或不過？不能的指出來，並給一個可驗證的改寫）
## 檔案所有權
（成員之間有無重疊或遺漏？有沒有哪條 AC 要動的檔沒有任何人擁有？獨佔資源欄有無漏）
## 波次切法
（順序合理嗎？同一波裡有沒有人其實要等另一個人的產出？共用契約有沒有指定擁有者）
## Minor
（其餘建議）
## 結論
一行，只能是 `可以開工` 或 `要改 N 處`（N = 前四段裡你認為**必須**改的條數）

## 開始與完成
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-cidedupe/state/reviewer-p1.r2.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r2: <可以開工|要改 N 處>，見 report"

## 改了什麼（diff）
``````diff
--- brief（第 1 輪）
+++ brief（現在）
@@ -9,37 +9,38 @@
 任何不確定（查不到、查詢失敗、資料不齊、tree 不同）都照跑整套；發布與 master 合回 beta 的行為不變。
 
 ## 全域約束
-保守優先：錯殺（多跑一次）可以，誤放（沒跑過卻跳過）不行。判斷腳本自己壞掉、逾時、沒輸出、輸出看不懂，結果都是照跑整套，不會讓 job 紅，也不會讓 publish 被 skip
+保守優先：錯殺（多跑一次）可以，誤放（沒跑過卻跳過）不行；master 一定要有效證據，唯一例外是 PR 可因分支那次正在跑而跳過（使用者看過提案同意）。判斷腳本自己壞掉、逾時、沒輸出、輸出看不懂，結果都是照跑整套，不會讓 job 紅，也不會讓 publish 被 skip
 不減少測試內容、不改 `tests/run.sh`、`tests/helpers.bash`、`tests/stub/`、`publish.yml`、`prepare-release.yml`、`.dkbo/VERSION`、`CHANGELOG.md`；不改分片方式
 既有測試不刪、不放寬；只有斷言的正是 ci.yml 本次改掉的結構時可改（37 的步驟抽取輔助函式、54 的「if 只有一個」），改完要守得一樣嚴，report 逐條列新舊
-bash 3.2+ 語法、只用 runner 內建的 gh、jq、git；shellcheck 零警告（執行檔 `/tmp/claude-0/s/228657440337/scratchpad/sc/bin/shellcheck`，把它的目錄放進 PATH，37 才不會跳過）
+bash 3.2+ 語法、只用 runner 內建的 gh、jq、git、timeout；shellcheck 零警告（執行檔 `/tmp/claude-0/s/228657440337/scratchpad/sc/bin/shellcheck`，把它的目錄放進 PATH，37 才不會跳過）
 workflow 裡不把可由外人控制的字串（分支名等）直接插進 `run:`，一律走 env
 GitHub 上真的跳過要等下次發正式版，標「未驗證」，不要寫成已驗證；本倉 public，不寫 email、session 連結
-文案是繁體中文、簡短白話。例外：本任務的成員可以修改 `.dkbo/` 以外劃給自己的檔；不推任何東西、不呼叫會寫入 GitHub 的 API
+文案是繁體中文、簡短白話。例外：本任務的成員可以修改 `.dkbo/` 以外劃給自己的檔；工作最後由主樹的 `claude/ci-dedupe` 開 PR 到 beta，由領導交付；成員不推任何東西、不呼叫會寫入 GitHub 的 API
 
 ## 名詞
 - **整套記號**：test job 裡一個固定名稱的步驟，只有「這一份真的以整套模式跑完且成功」才會執行並成功。精簡版（帶 `--changed`）、整套步驟被跳過時，它的結果是 skipped。
-- **有效證據**：ci.yml 的一次 run，全部符合：本倉（`head_repository.full_name` 等於 `GITHUB_REPOSITORY`）、`path` 是 `.github/workflows/ci.yml`、`event` 是 `push` 或 `workflow_dispatch`（不收 `pull_request`：它測的是合併後的 tree，不是 head_sha 的 tree）、`status=completed` 且 `conclusion=success`、`head_commit.tree_id` 等於要比對的 tree、jobs（最新 attempt）裡 `bats (1/N)`…`bats (N/N)` 每一份都在、都成功、且各自的整套記號步驟 `conclusion=success`。N 取 ci.yml 目前的分片數。
+- **有效證據**：ci.yml 的一次 run，全部符合：本倉（`head_repository.full_name` 等於 `GITHUB_REPOSITORY`）、`path` 是 `.github/workflows/ci.yml`、`event` 是 `push` 或 `workflow_dispatch`（不收 `pull_request`：它測的是合併後的 tree，不是 head_sha 的 tree）、`status=completed` 且 `conclusion=success`、`head_commit.tree_id` 等於要比對的 tree、jobs（最新 attempt）裡 `bats (1/N)`…`bats (N/N)` 每一份都在、都成功、且各自的整套記號步驟 `conclusion=success`。N 取 ci.yml 目前的分片數。查 `status=success` 的最近 100 筆 run（API 每頁上限）就好，更早的當查不到。
 
 ## 測試閘
 成員交件前在自己的 worktree 跑這一條；`dk-wave-close` 跑的也是它（寫在不進版控的 `.dkbo/settings.local.env`）。4 核約 90 秒，未改動時全綠。平常只跑自己動到的檔。
 ```
-tests/run.sh --version && ls -U tests/unit/{56,57}_*.bats tests/unit/25_docs_*.bats tests/unit/{04,21,24,35,37,42,52,53,54,55}_*.bats | LC_ALL=C.UTF-8 xargs -P4 -I{} tests/run.sh {}
+tests/run.sh --version && ls -U tests/unit/{56,57}_*.bats tests/unit/25_docs_*.bats tests/unit/{04,21,24,35,37,42,52,53,54,55}_*.bats | LC_ALL=C.UTF-8 PATH=/tmp/claude-0/s/228657440337/scratchpad/sc/bin:$PATH xargs -P4 -I{} tests/run.sh {}
 ```
 
 ## 驗收標準
 - [ ] AC1 master 的 push：有同 tree 的有效證據 → 4 份都跳過整套，publish 照常執行；test job 本身仍是 success 而不是 skipped（檢查：57 用假 gh 回應驗腳本輸出 skip；54 驗 job 沒有 job 層 `if`、`publish` 的 `needs`/`if` 未改）
-- [ ] AC2 不算有效證據的各種情況一律照跑：tree 不同、`pull_request` 事件、run 失敗／取消／進行中、少一份分片、某份記號是 skipped 或不存在（精簡版、beta push）、別的 repo、別的 workflow（檢查：57 每種各一條反例，輸出 full）
+- [ ] AC2 不算有效證據的各種情況一律照跑：tree 不同、`pull_request` 事件、run 失敗／取消／進行中、少一份分片、某份記號是 skipped 或不存在（精簡版、beta push）、別的 repo、別的 workflow；證據不在第一筆也要找得到（檢查：57 每種各一條反例，輸出 full；另一條正例排在後面）
 - [ ] AC3 查詢失敗一律照跑且步驟不紅：gh 不存在、非零退出、逾時、空輸出、非 JSON、欄位缺漏、runs 查得到但 jobs 查詢失敗（檢查：57 每種各一條，腳本 exit 0、輸出 full）；ci.yml 端只有輸出明確等於 skip 值才跳過，判斷步驟失敗也照跑（檢查：54 斷言）
-- [ ] AC4 本倉 `release/*` 或 `hotfix/*` 到 `master` 的 PR：checkout 的合併結果 tree 等於 PR head 的 tree，而且同一個 head sha、同一個分支有一次 `push`／`workflow_dispatch` 的 ci.yml run 正在排隊或進行，或有有效證據 → PR 跳過整套（檢查：57 兩種正例）
+- [ ] AC4 本倉 `release/*` 或 `hotfix/*` 到 `master` 的 PR：checkout 的合併結果 tree 等於 PR head 的 tree，而且同一個 head sha、同一個分支有一次 `push`／`workflow_dispatch` 的 ci.yml run 正在排隊或進行（status 只認 `queued`、`in_progress`、`pending`、`waiting`、`requested`，其他值一律照跑），或有有效證據 → PR 跳過整套（檢查：57 正例：release 與 hotfix 各至少一條，「進行中」與「有效證據」各至少一條）
 - [ ] AC5 AC4 以外的 PR 都不跳：tree 不同（master 比分支新）、fork 的同名分支、分支 run 失敗／被取消／不存在、其他分支到 master（檢查：57 各一條，輸出 full）；到 beta 的 PR 照舊跑精簡版、不查詢（檢查：57 與 54）
 - [ ] AC6 `push`／`workflow_dispatch` 的 `release/*`、`hotfix/*`，以及 tag、開發分支手動執行，都照舊跑整套、不查詢；prepare-release 仍指名跑 ci.yml，所以機器人開的 PR 仍有一次整套（檢查：57 斷言沒呼叫 gh；54 斷言 prepare-release.yml 有那一行）
 - [ ] AC7 整套記號只在整套真的跑完且成功時成立：精簡版、步驟被跳過、測試紅都不會有（檢查：54 斷言記號步驟的條件；腳本認的步驟名稱與 ci.yml 裡的逐字相同，由測試比對兩邊）
-- [ ] AC8 權限只多 test job 的 `actions: read`，其他 job 不變；判斷步驟對外的呼叫有逾時上限，整個判斷不超過約 2 分鐘（檢查：54 斷言權限；讀腳本）
+- [ ] AC8 權限只多 test job 的 `actions: read`（同時保留 `contents: read`），其他 job 不變；判斷步驟有 `timeout-minutes: 2` 與 `continue-on-error: true`，腳本每次呼叫 gh 都包 `timeout`，次數上限 × 秒數 ≤ 100（檢查：54 斷言權限與那兩行；57 用會睡住的假 gh 與可縮短的逾時變數，斷言在上限內結束、exit 0、輸出 full，並斷言預設值 × 次數上限 ≤ 100）
 - [ ] AC9 CI log 看得出這一份為什麼跳過（含那次 run 的連結）或為什麼照跑（檢查：57 驗理由文字；跳過時有 `::notice::`）
 - [ ] AC10 新腳本列進 ci.yml 的 shellcheck 清單與 37 的同一集合檢查，零警告；用 0.23.0 三次 run 的真實欄位形狀做假回應（檢查：37 全過、未被 skip）
-- [ ] AC11 `changes/README.md` 說明新流程：誰跑整套、何時跳過、分支那次沒跑完就合併會重跑、hotfix 與 release 內容不同會各跑一次；既有敘述不互相矛盾；小檔 `changes/2026-12-26-cidedupe.md` 有 `- fix(ci):` 條目與一條 `- 測試：+<M>（…）`（檢查：reviewer 對照；42、25_docs 全過）
+- [ ] AC11 `changes/README.md` 說明新流程（要改「發布 PR 合進 master、測試綠」那列與「完整測試只在往正式版的路上跑」那條；寫明 PR 跳過時自己會先綠，合併前要看分支那次也綠）：誰跑整套、何時跳過、分支那次沒跑完就合併會重跑、hotfix 與 release 內容不同會各跑一次；既有敘述不互相矛盾；小檔 `changes/2026-12-26-cidedupe.md` 有 `- fix(ci):` 條目與一條 `- 測試：+<M>（…）`（檢查：reviewer 對照；42、25_docs 全過）
 - [ ] AC12 測試閘指令 exit 0（檢查：結果寫進 report 的「## 測試」）
+- [ ] AC13 beta 的 `push`／`workflow_dispatch` 照舊：不查詢、不跑整套、沒有整套記號，test job 仍 success、publish 照常，所以 master 合回 beta 之後照樣接著出下一個 beta；`publish.yml`、`prepare-release.yml` 零差異（檢查：57 斷言 beta 兩種事件沒呼叫 gh；54 斷言整套步驟的條件仍排除 beta；`git diff <base> -- .github/workflows/publish.yml .github/workflows/prepare-release.yml` 為空）
 
 ## 檔案所有權
 | 成員 | 可改 | 只讀 | 獨佔資源 |
@@ -53,4 +54,4 @@
 ## 波次表
 | 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
 |---|---|---|---|---|---|---|
-| 1 | 實作 | it | 判斷腳本、ci.yml 接線、測試與說明（AC1–AC12） | L | AC1–AC12 過 | 預設 |
+| 1 | 實作 | it | 判斷腳本、ci.yml 接線、測試與說明（AC1–AC13） | L | AC1–AC13 過 | 預設 |
``````
