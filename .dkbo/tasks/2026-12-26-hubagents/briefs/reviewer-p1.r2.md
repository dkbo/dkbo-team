# 產品層改用 AGENTS.md — 計畫審查第 2 輪（只複查改過的地方）
第 1 輪你提了意見，領導已照那些意見改過 brief。這一輪**只複查改過的地方**，不必整份重讀。
你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、不派工、不寫程式。
意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（依序）
1. 讀最下面的 diff：第 1 輪你讀的那一份 brief → 現在的 brief。
2. 到現在的 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/brief.md 讀改過的段落，以及**引用到**改過內容的段落（驗收標準、檔案所有權、
   共用契約、波次表常互相引用）：改了一處，別處有沒有跟著對不上？
   要對照人的原話時看需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/request.md。
3. 讀第 1 輪的報告，**逐條核對**每一條必改有沒有真的解決。沒解決的、修法引出新問題的，
   都寫進下面前四段裡對應的那一段，並算進必改：
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/state/reviewer-p1.report.md

## 全域約束（全文）
- 例外：本任務的成員可以修改 .dkbo/ 底下檔案所有權劃給自己的檔（含 skills/init/SKILL.md）；PROTOCOL 停止條件「不改 .dkbo/ 下的規則檔」對這些檔不適用。
- bash 3.2+；不加新依賴（jq、git 既有）。shellcheck 要過（tests/unit/37_shellcheck.bats）。
- 絕不新增、修改、刪除底下任何 repo 的 AGENTS.md／CLAUDE.md／.claude/**。
- 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、使用者真實的產品或 repo 名稱。
- 不升版號、不改 CHANGELOG.md；只附 changes/2026-12-26-hubagents.md（格式見 changes/README.md）。
- 「多 repo」的定義只有一個：該資料夾 .dkbo/settings.env 的 DK_REPOS 去掉空白後非空（hub=. 單獨一項也算）。
- 「只有 @AGENTS.md」：是一般檔（不是 symlink），忽略行尾 CR／空白與空行後恰好一行 `@AGENTS.md`。

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `大`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/state/reviewer-p1.r2.report.md，格式固定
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
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-hubagents/state/reviewer-p1.r2.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r2: <可以開工|要改 N 處>，見 report"

## 改了什麼（diff）
``````diff
--- brief（第 1 輪）
+++ brief（現在）
@@ -5,11 +5,14 @@
 級別：大   （中｜大｜中（人指定）｜大（人指定）；預設取高的一級）
 （交件前要跑的測試可以另開一段 `## 測試閘`，指令逐字寫出，員工切片會原樣照抄。不加這段，切片印這台生效的 `DK_TEST_CMD`。結波實際跑的是 `DK_TEST_CMD`（多 repo 時主 repo 以外是 `DK_TEST_CMD_<名>`），寫了這段就要跟實際跑的一致）
 
+交付：本機自動合併進工作分支 claude/hub-agents-md，由雲端 session 推分支、開 PR 到 beta，CI 全綠才合併。CI 紅、有修不好的重要問題、要選方向、被安全檢查擋下就停下問人。執行領導不推送、不開 PR。
+
 ## 目標（≤3 行）
 多 repo 產品的產品資料夾只留 AGENTS.md，讓 Claude Code 在底下的 repo 同時讀得到產品層與 repo 自己的規則；
 單 repo 專案行為不變，使用者寫的內容一律不刪。
 
 ## 全域約束
+- 例外：本任務的成員可以修改 .dkbo/ 底下檔案所有權劃給自己的檔（含 skills/init/SKILL.md）；PROTOCOL 停止條件「不改 .dkbo/ 下的規則檔」對這些檔不適用。
 - bash 3.2+；不加新依賴（jq、git 既有）。shellcheck 要過（tests/unit/37_shellcheck.bats）。
 - 絕不新增、修改、刪除底下任何 repo 的 AGENTS.md／CLAUDE.md／.claude/**。
 - 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、使用者真實的產品或 repo 名稱。
@@ -27,14 +30,14 @@
 ## 驗收標準
 - [ ] AC1 多 repo 時 install.sh 不建立也不附加 CLAUDE.md，AGENTS.md 入口行照舊，連跑兩次一樣（檢查：tests/unit/14_install.bats 驗檔案不存在與 cksum）
 - [ ] AC2 `dk-ws init` 建出的產品沒有 CLAUDE.md（工作樹與第一個 commit 都沒有）；之後重跑 install.sh 與 dk-ws upgrade 都不長回來（檢查：tests/unit/48_ws.bats）
-- [ ] AC3 多 repo 且 CLAUDE.md 只有 @AGENTS.md：install.sh 移除它並印一行說明；`dk-ws upgrade` 的輸出看得到那一行、移除進升級 commit、工作樹乾淨；升級失敗時 CLAUDE.md 原樣還原（檢查：48_ws.bats 三條）
-- [ ] AC4 多 repo 且 CLAUDE.md 有其他內容，或是 symlink：檔案一個位元不變，install.sh 與 dk-ws upgrade 印一行提醒請使用者自己處理（檢查：14_install.bats 與 48_ws.bats 驗 cksum／readlink 與輸出）
+- [ ] AC3 多 repo 且 CLAUDE.md 只有 @AGENTS.md：install.sh 移除它並印一行說明；`dk-ws upgrade` 的輸出看得到那一行、移除進升級 commit、工作樹乾淨；升級失敗時 CLAUDE.md 原樣還原；CLAUDE.md 已進版控而有未 commit 的改動（含只 staged）時不刪、只提醒；手動重跑 install.sh 移除已進版控的檔時，那一行提醒要自己 commit（檢查：48_ws.bats 四條）
+- [ ] AC4 多 repo 且 CLAUDE.md 有其他內容，或是 symlink：檔案一個位元不變，install.sh 與 dk-ws upgrade 印一行提醒請使用者自己處理，提醒要給出路（內容併進 AGENTS.md 後自己刪掉它，或改使用者層設定，見 .dkbo/README.md）（檢查：14_install.bats 與 48_ws.bats 驗 cksum／readlink 與輸出）
 - [ ] AC5 DK_REPOS 空的專案行為不變：照舊建立或附加 @AGENTS.md、symlink 略過（檢查：14_install.bats 既有測試不改斷言就過）
 - [ ] AC6 init／add／upgrade／check 前後，底下 repo 的 AGENTS.md 與 CLAUDE.md 內容不變、沒有的不會生出來；repo 自帶 CLAUDE.md 時，dk-spawn 給員工的首段提示仍指名主樹 .dkbo 的角色檔、PROTOCOL.md、PROJECT.md 絕對路徑，不靠入口檔（檢查：48_ws.bats cksum＋首段提示斷言）
-- [ ] AC7 `dk-ws check` 對多 repo 產品：產品資料夾或總目錄 $DK_WS 有 CLAUDE.md、.claude/CLAUDE.md、CLAUDE.local.md 就各列一行（寫出完整路徑與原因），exit 3；使用者層的 ~/.claude/CLAUDE.md（總目錄恰好是 HOME 時）不列；使用者層 settings.json 已設 claude-md-and-agents-md（兩個外掛 id 任一）時這些檔不擋、不列；DK_REPOS 空的產品不列（檢查：48_ws.bats 每種一斷言，HOME 用暫存目錄）
+- [ ] AC7 `dk-ws check` 對多 repo 產品：產品資料夾或總目錄 $DK_WS 有 CLAUDE.md、.claude/CLAUDE.md、CLAUDE.local.md 就各列一行（寫出完整路徑與原因），exit 3；使用者層的 ~/.claude/CLAUDE.md（總目錄恰好是 HOME 時）不列；使用者層 settings.json 已設 claude-md-and-agents-md（兩個外掛 id 任一）時這些檔不擋、不列；DK_REPOS 空的產品不列；settings.json 不存在或不是合法 JSON 當成沒設（檢查：48_ws.bats 每種一斷言，HOME 用暫存目錄）
 - [ ] AC8 手動把資料夾 web-admin 以 `web_admin=web-admin` 寫進 DK_REPOS、`/web-admin/` 寫進 .gitignore、補 DK_TEST_CMD_web_admin 後，`dk-ws check` 印「沒有問題」exit 0（檢查：48_ws.bats）
-- [ ] AC9 README.md、README.en.md、.dkbo/README.md 寫明：多 repo 產品只用 AGENTS.md；2.1.277 以上；舊版要升級、不能移除 CLAUDE.md 時的設定（含上面的完整 JSON 位置）；`web_admin=web-admin` 手動加法。.dkbo/README.md 的安裝步驟、驗證段與 .dkbo/skills/init/SKILL.md 第 3b 步不再叫多 repo 產品建 CLAUDE.md（init 在單 repo 轉成多 repo 時重跑 install.sh 收掉只有 @AGENTS.md 的那個）（檢查：新檔 tests/unit/25_docs_hubagents.bats，含 changes_text）
-- [ ] AC10 用 `claude -p` 實測：在不在 /tmp 底下的臨時目錄照真的 dk-ws init 產出產品層，底下放一個只有 AGENTS.md 的 repo，工作目錄在 repo，產品層與 repo 兩個標記詞都回得出來；repo 另有 CLAUDE.md 的情形，記錄讀到什麼（檢查：qa report 附指令、claude 版本與原始輸出；做不到就寫明沒測與原因）
+- [ ] AC9 README.md、README.en.md、.dkbo/README.md 寫明：多 repo 產品只用 AGENTS.md；直讀需 2.1.277 以上（2.1.281 之前部分環境如 Bedrock、關閉遙測仍讀不到）；底下 repo 自帶 CLAUDE.md（或 .claude/CLAUDE.md、CLAUDE.local.md）時，在那裡開的 session 預設讀不到產品層 AGENTS.md，dkbo 員工不受影響（首段提示指名規範檔），要兩層都讀就設 claude-md-and-agents-md；舊版要升級、不能移除 CLAUDE.md 時的設定（含上面的完整 JSON 位置）；`web_admin=web-admin` 手動加法。.dkbo/README.md 的安裝步驟、驗證段與 .dkbo/skills/init/SKILL.md 第 3b 步不再叫多 repo 產品建 CLAUDE.md（init 在單 repo 轉成多 repo 時重跑 install.sh 收掉只有 @AGENTS.md 的那個）（檢查：新檔 tests/unit/25_docs_hubagents.bats，含 changes_text）
+- [ ] AC10 用 `claude -p` 實測。條件：臨時目錄不在 /tmp、也不在本倉底下，從它到 / 的每一層都沒有 CLAUDE.md、.claude/CLAUDE.md、CLAUDE.local.md（~/.claude/CLAUDE.md 除外）；記下使用者層 instructionFiles 的值（要是沒設）；執行時禁用讀檔與 Bash 類工具、提示詞不含標記詞、unset 繼承的 CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD 與 CLAUDE_ADDITIONAL_DIRECTORIES。產品層用本次的 dk-ws init 實際產出，工作目錄在底下的 repo。三組：(a) 產品層＋repo 都只有 AGENTS.md → 兩個標記詞都要出現（不成立就是不過）；(b) 對照組：產品層補回只有 @AGENTS.md 的 CLAUDE.md → repo 的標記詞不得出現，結果照實記錄；(c) repo 另有自己的 CLAUDE.md → 照實記錄讀到什麼（檢查：qa report 附指令、claude 版本與原始輸出；做不到就寫明沒測與原因）
 
 ## 檔案所有權
 | 成員 | 可改 | 只讀 | 獨佔資源 |
``````
