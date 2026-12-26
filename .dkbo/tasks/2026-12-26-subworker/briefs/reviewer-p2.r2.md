# 員工可選子代理 — 計畫審查第 2 輪（只複查改過的地方）
第 1 輪你提了意見，領導已照那些意見改過 brief。這一輪**只複查改過的地方**，不必整份重讀。
你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、不派工、不寫程式。
意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（依序）
1. 讀最下面的 diff：第 1 輪你讀的那一份 brief → 現在的 brief。
2. 到現在的 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/brief.md 讀改過的段落，以及**引用到**改過內容的段落（驗收標準、檔案所有權、
   共用契約、波次表常互相引用）：改了一處，別處有沒有跟著對不上？
   要對照人的原話時看需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/request.md。
3. 讀第 1 輪的報告，**逐條核對**每一條必改有沒有真的解決。沒解決的、修法引出新問題的，
   都寫進下面前四段裡對應的那一段，並算進必改：
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-p1.report.md
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-p2.report.md

## 全域約束（全文）
- 例外：本任務的成員可以修改 .dkbo/ 底下檔案所有權劃給自己的檔；PROTOCOL 停止條件「不改 .dkbo/ 下的規則檔」對這些檔不適用。
- 多窗格路徑的行為、輸出與紀錄格式一字不變：既有測試的斷言不改（只有三個例外：AC9 的「沒裝 herdr」、23_leader_kind 之類數設定鍵個數的斷言、38_status 任務摘要的鍵清單）。
- 不改 dk-boss、dk-queue、dk-chore、dk-chore-close、dk-ws、lib/boss-seat.sh；佇列（含 BOSS 派的）與雜務固定用多窗格。
- bash 3.2+、不加新依賴（jq、git 既有）；shellcheck 要過（tests/unit/37_shellcheck.bats）。
- 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、本機帳號資訊。
- 不升版號、不改 CHANGELOG.md；只附 changes/2026-12-26-subworker.md（格式見 changes/README.md）。
- 文件只寫下面「子代理的事實」有列的能力與限制，標明查證版本；沒列的不寫成事實。
- 名詞：`panes`＝多窗格、`subagents`＝子代理模式。繁體中文文件照本倉口吻，短句。

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `大`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-p2.r2.report.md，格式固定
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
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-p2.r2.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r2: <可以開工|要改 N 處>，見 report"

## 改了什麼（diff）
``````diff
--- brief（第 1 輪）
+++ brief（現在）
@@ -12,7 +12,7 @@
 
 ## 全域約束
 - 例外：本任務的成員可以修改 .dkbo/ 底下檔案所有權劃給自己的檔；PROTOCOL 停止條件「不改 .dkbo/ 下的規則檔」對這些檔不適用。
-- 多窗格路徑的行為、輸出與紀錄格式一字不變：既有測試的斷言不改（唯二例外：AC9 的「沒裝 herdr」、23_leader_kind 之類數設定鍵個數的斷言）。
+- 多窗格路徑的行為、輸出與紀錄格式一字不變：既有測試的斷言不改（只有三個例外：AC9 的「沒裝 herdr」、23_leader_kind 之類數設定鍵個數的斷言、38_status 任務摘要的鍵清單）。
 - 不改 dk-boss、dk-queue、dk-chore、dk-chore-close、dk-ws、lib/boss-seat.sh；佇列（含 BOSS 派的）與雜務固定用多窗格。
 - bash 3.2+、不加新依賴（jq、git 既有）；shellcheck 要過（tests/unit/37_shellcheck.bats）。
 - 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、本機帳號資訊。
@@ -37,22 +37,22 @@
 - [ ] AC2 佇列任務（含 BOSS 派的）：專案預設是 subagents 時仍用 panes，印一行說明；明寫 `--workers subagents` 則 exit 1（檢查：05_task_new.bats 建假佇列目錄）
 - [ ] AC3 只支援 Claude：子代理模式下 (a) 不是在 Claude Code 裡跑（`CLAUDECODE` 不是 1）或 `claude --version` 低於 2.1.292 或 `.claude/agents/dkbo-worker.md` 不在 → `dk-task-new` exit 1 並說怎麼補；(b) 角色檔 kind 不是 claude 又沒帶 `--kind claude` → `dk-spawn` exit 1，訊息點名角色與 kind、給兩條出路（明寫 `--kind claude`，或另開 `--workers panes` 的任務）；明寫 `--kind codex` 也 exit 1；(c) `dk-review`／`dk-brief-review` 的 kind 名單（設定、brief 審查欄、`--kinds`）含非 claude → exit 1、一位都不派、說明用 `--kinds claude`；(d) `dk-brief-check` 對波次表裡這種成員與審查欄印 WARN（檢查：07_spawn、20_review、28_brief_review、16_brief_check 各至少一條，斷言沒有寫 `.panes`、沒有 spawned 行）
 - [ ] AC4 派工：`dk-spawn` 在子代理模式不叫 herdr，寫好派工檔 `briefs/<state 名>.dispatch.md`、`.panes` 加一列（格式同既有六欄，pane 欄寫 `subagent`、tab 欄 0）、記 `spawn` 與 `model` 行（格式同多窗格）、存 `.spawn` 快照；stdout 同既有契約「<agent> subagent」；stderr 印一段可照抄的 Agent 工具參數（subagent_type `dkbo-worker`、description、model、effort、run_in_background true、prompt「讀 <派工檔絕對路徑> 並照做」）與派出後要記的 `dk-process "agent-id <agent> <id>"`。`--tier/--kind/--model/--effort/--isolated/--resume/--handoff/--report` 照樣有效；`CLAUDE_CODE_SUBAGENT_MODEL_FORCE` 或 `CLAUDE_CODE_EFFORT_LEVEL` 有設就警告並記 process `model-override <變數名>`（檢查：07_spawn.bats，含「herdr 不在 PATH、HERDR_* 全 unset」一條）
-- [ ] AC5 派工檔自足：身分、要讀的檔、工作目錄（說明每次 Bash 先 cd、檔案一律用 worktree 絕對路徑、不得改主樹的業務檔）、每次跑 `dk-*` 前要帶的整段環境變數（DK_ROOT、DK_TASK_DIR、DK_ROLE、DK_AGENT、DK_LEADER、DK_ISOLATED）、不得再開子代理、伙伴訊息一律經領導、做完或要升報時先寫 state／report 再 dk-msg 再結束並回一句結果；其餘內容（TDD、等上游、續作／接手、多 repo）與多窗格首段提示同一份來源（檢查：07_spawn.bats 照派工檔裡的環境變數實際跑 dk-whoami 與 dk-msg）
-- [ ] AC6 通訊：子代理模式的 `dk-msg` 不叫 herdr。員工→leader：格式、長度、dev 的 state 檢查照舊，寫 messages.log 即 exit 0；全波 dev（待命除外）這一波都交了就記 `dev-done wave N (…)`（格式與 dk-watch 相同，dk-timeline、dk-metrics 讀得到）；員工→別的員工 exit 2 並叫他寫給 leader 轉。領導→員工：照樣寫 log、重新指派（清 latch、快照、計時），並印出要貼進 SendMessage 的 `to`（最後一條 `agent-id` 記錄；沒有就寫明用 dk-spawn --resume）與內文；送 `[BUG]` 給 dev 的 rework 提醒照舊。沒帶身分的 `dk-msg leader`（DK_AGENT 空、非 DECISION）exit 2 並提示要帶派工檔那段環境變數（檢查：06_msg.bats）
-- [ ] AC7 波與審查：不裝 herdr 時 dk-wave-open、dk-spawn、dk-review-pack、dk-review（含等級、分工、補派）、dk-brief-review（含 `--recheck` 兩種：在名單上印續傳訊、不在就派替補）、dk-wave-close（四道閘照舊；`--agent` 只移除名單）、整枝評議都走得完，process 行格式與多窗格相同；`dk-watch` 在子代理任務一律印「子代理模式不用守望」、exit 0、不起背景行程；`dk-wave-close` 發現主樹（worktree 與主樹不同時）有開波後才出現的已追蹤業務檔改動就警告（子代理的起始目錄是主樹，容易寫錯地方）（檢查：18、20、28、08、09 各檔）
-- [ ] AC8 任務頭尾不需要 herdr：session 綁定的鍵改由一支共用函式決定（`HERDR_PANE_ID` 有就用它，否則 `cc-$CLAUDE_CODE_SESSION_ID`，再否則 none）；子代理任務的 `dk-task-new`（含 --gate1）、`dk-leader <短名> --run`（切 worktree、寫 .repos、跑依賴鉤子、失敗還原，但不開 tab、不起第二個領導、不改綁，印「同一個 session 接著照 run 篇跑」，重跑冪等）、`dk-resume`（在線員工改印 state 與 agent-id，提醒換過 session 要用 --resume 重派）、`dk-task-close`（含 --auto、--abandon、merge-close 當成 merge）在沒有 herdr 時都走得完（檢查：05、13、10、12 各檔，加一條從 dk-task-new 走到 dk-task-close 的端到端 bats，herdr 不在 PATH）
-- [ ] AC9 安裝：`install.sh` 把 `.dkbo/agents/dkbo-worker.md` 連到 `.claude/agents/dkbo-worker.md`（同 skills 的規則：已有非 symlink 就不動、重跑冪等）；沒裝 herdr 時改成警告（多窗格、佇列、BOSS、雜務用不了，只能用子代理模式）後照裝，版本太舊照舊擋（檢查：14_install.bats）
-- [ ] AC10 guard：`dkbo-worker` 定義檔掛 dk-guard（PreToolUse Bash）、`disallowedTools` 含 Agent、Workflow、SendMessage、EnterWorktree、ExitWorktree；環境沒有 DK_ROOT／DK_TASK_DIR 時，dk-guard 從 CLAUDE_PROJECT_DIR 與輸入的 session_id 找到專案設定與任務，guard.log 記得到是哪位員工（查 agent-id 行，查不到記 agent_id）；多窗格路徑判定不變；任何一步找不到照舊失敗放行（檢查：40_guard.bats）
-- [ ] AC11 文件：README.md、README.en.md、.dkbo/README.md 有一節寫怎麼選（設定、旗標、範例指令）、兩種模式的差別對照表、限制（只支援 Claude 與最低版本、資料夾要信任 guard 才會跑、沒有守望所以沒有逾時／卡審批／額度的自動通知與自動熔斷、員工之間不能直接傳訊、換 session 要重派、每位做完都會叫醒領導、佇列／BOSS／雜務固定多窗格、模型紀錄記的是指定值、不會自動換 kind）；LEADER、PROTOCOL、plan／run／brain／init 篇各補子代理模式該怎麼做，run 篇第 0 步在子代理任務改成「跑 dk-leader --run 後同一個 session 接著跑」；CLOUD.md 寫雲端可不裝 herdr；status-schema 補 workers；changes 小檔照格式（檢查：新檔 tests/unit/25_docs_subworker.bats）
-- [ ] AC12 真跑：在 `$HOME/.dkbo-verify/project` 全新裝這個分支的 dkbo，HERDR_* 全 unset、herdr 不在 PATH，用 `claude -p` 當領導開一個 `--workers subagents` 的小任務，從開任務、計畫審查、派工、波審查跑到 dk-task-close 合併；事後核對 process.md、report.md、模型行、程式真的合進去、子代理紀錄裡實際用的 model 與指定的相同；另開一個故意派 codex 角色的情形看到擋下（檢查：qa report 貼指令、版本、process.md 全文與結果；跑不成就寫明卡在哪）
+- [ ] AC5 派工檔自足：身分、要讀的檔、工作目錄（說明每次 Bash 先 cd、檔案一律用 worktree 絕對路徑、不得改主樹的業務檔）、每次跑 `dk-*` 前要帶的整段環境變數（DK_ROOT、DK_TASK_DIR、DK_ROLE、DK_AGENT、DK_LEADER、DK_ISOLATED）、不得再開子代理、身分以派工檔為準（不帶環境變數跑 dk-whoami 會得到 leader，不算數）、伙伴訊息一律經領導、同波有 dev 時 qa「前置做完、上游還沒交就寫 state 後結束，等領導續傳訊」（不寫「送來 [DONE]」、不輪詢）、做完或要升報時先寫 state／report 再 dk-msg 再結束並回一句結果；其餘內容（TDD、等上游、續作／接手、多 repo）與多窗格首段提示同一份來源（檢查：07_spawn.bats 斷言 qa 派工檔有這句而沒有「送來 [DONE]」，並照派工檔裡的環境變數實際跑 dk-whoami 與 dk-msg）
+- [ ] AC6 通訊：子代理模式的 `dk-msg` 不叫 herdr。員工→leader：格式、長度、dev 的 state 檢查照舊，寫 messages.log 即 exit 0；全波 dev（待命除外）這一波都交了就記 `dev-done wave N (…)`（格式與 dk-watch 相同，dk-timeline、dk-metrics 讀得到）；`dev-done` 要上鎖，同時交件也只記一次，返工重新指派後可再記（各一條測試）；記下時若同波有待命的 qa，在 log 與 dk-msg 輸出提醒領導「續傳訊叫 qa 開始」；員工→別的員工 exit 2 並叫他寫給 leader 轉。領導→員工：照樣寫 log、重新指派（清 latch、快照、計時），並印出要貼進 SendMessage 的 `to`（最後一條 `agent-id` 記錄；沒有就寫明用 dk-spawn --resume）與內文；送 `[BUG]` 給 dev 的 rework 提醒照舊。沒帶身分的 `dk-msg leader`（DK_AGENT 空、非 DECISION）exit 2 並提示要帶派工檔那段環境變數（檢查：06_msg.bats）
+- [ ] AC7 波與審查：不裝 herdr 時 dk-wave-open、dk-spawn、dk-review-pack、dk-review（含等級、分工、補派）、dk-brief-review（含 `--recheck` 兩種：在名單上印續傳訊、不在就派替補）、dk-wave-close（四道閘照舊；`--agent` 只移除名單）、整枝評議都走得完，process 行格式與多窗格相同；`dk-watch` 在子代理任務一律印「子代理模式不用守望」、exit 0、不起背景行程；`dk-wave-open` 在子代理任務判「上一波還有人沒關」時看 pane 欄 `subagent`（不因 tab 欄 0 略過）；並在 worktree 與主樹不同時記下主樹的 `git status --porcelain`（含未追蹤）與那些檔的 cksum，`dk-wave-close` 列出之後多出來或內容變了的路徑並警告，`.dkbo/tasks/`、`.dkbo/.sessions/` 不算（08_wave_close 測改檔、新增檔、開波前就髒的檔三種）（檢查：18、20、28、08、09 各檔）
+- [ ] AC8 任務頭尾不需要 herdr：session 綁定的鍵改由一支共用函式決定（`HERDR_PANE_ID` 有就用它，否則 `cc-$CLAUDE_CODE_SESSION_ID`，再否則 none）；子代理任務的 `dk-task-new`（含 --gate1）、`dk-leader <短名> --run`（切 worktree、寫 .repos、跑依賴鉤子、失敗還原，但不開 tab、不起第二個領導，把任務綁到目前 session 的鍵，印「同一個 session 接著照 run 篇跑」，重跑冪等）、`dk-resume`（`dk-resume <短名>` 把任務重綁到目前 session 的鍵；在線員工改印 state 與 agent-id，提醒換過 session 要用 --resume 重派）、`dk-task-close`（含 --auto、--abandon、merge-close 當成 merge）在沒有 herdr 時都走得完；結案時清掉這個任務的所有 `cc-*` 綁定；`dk-status --json` 任務摘要多 `workers`，值 `panes`｜`subagents`，舊任務＝`panes`（檢查：38_status；13、10 各用兩個不同的 CLAUDE_CODE_SESSION_ID：A 開題到 gate1，B 跑 --run 或 dk-resume <短名> 後 dk-wave-open 1 成功；05、13、10、12 各檔，加一條從 dk-task-new 走到 dk-task-close 的端到端 bats，herdr 不在 PATH）
+- [ ] AC9 安裝：`install.sh` 把 `.dkbo/agents/dkbo-worker.md` 連到 `.claude/agents/dkbo-worker.md`（同 skills 的規則：已有非 symlink 就不動、重跑冪等），並把這條路徑補進專案的 `.gitignore`（已有就不重複；新 clone 要重跑 install.sh，AC3(a) 的訊息要講）；沒裝 herdr 時改成警告（多窗格、佇列、BOSS、雜務用不了，只能用子代理模式）後照裝，版本太舊照舊擋（檢查：14_install.bats；48_ws.bats 斷言不改照樣全過）
+- [ ] AC10 guard：`dkbo-worker` 定義檔掛 dk-guard（PreToolUse Bash）、`disallowedTools` 含 Agent、Workflow、SendMessage、EnterWorktree、ExitWorktree；環境沒有 DK_ROOT／DK_TASK_DIR 時，dk-guard 從 CLAUDE_PROJECT_DIR 找到專案設定，任務綁定用與 `dk_session_key` 相同的順序找（有 HERDR_PANE_ID 用它，否則 `cc-<輸入的 session_id>`），guard.log 記得到是哪位員工（查 agent-id 行，查不到記 agent_id）；多窗格路徑判定不變；任何一步找不到照舊失敗放行（檢查：40_guard.bats 兩種鍵各一條，都斷言 guard.log 有員工名）
+- [ ] AC11 文件：README.md、README.en.md、.dkbo/README.md 有一節寫怎麼選（設定、旗標、範例指令）、兩種模式的差別對照表、限制（只支援 Claude 與最低版本、資料夾要信任 guard 才會跑、沒有守望所以沒有逾時／卡審批／額度的自動通知與自動熔斷、員工之間不能直接傳訊、換 session 要重派、每位做完都會叫醒領導、佇列／BOSS／雜務固定多窗格、模型紀錄記的是指定值且會被 CLAUDE_CODE_SUBAGENT_MODEL_FORCE／CLAUDE_CODE_EFFORT_LEVEL 蓋掉、沒有 herdr 時沒有「/clear 後自動補進度」與對話太長提醒、換 session 或 /clear 後先 `dk-resume <短名>` 再用 --resume 重派、不會自動換 kind）；LEADER、PROTOCOL、plan／run／brain／init 篇各補子代理模式該怎麼做，run 篇第 0 步在子代理任務改成「跑 dk-leader --run 後同一個 session 接著跑」；CLOUD.md 寫雲端可不裝 herdr；status-schema 補 workers；細節集中寫新檔 `.dkbo/SUBAGENTS.md`，skill 篇與 LEADER 的行數上限不改，只在既有行內加短句指路；run 篇要有「dev-done 後續傳訊叫 qa」這一步；changes 小檔照格式（檢查：新檔 tests/unit/25_docs_subworker.bats）
+- [ ] AC12 真跑：在 `$HOME/.dkbo-verify/project` 全新裝這個分支的 dkbo，HERDR_* 全 unset、herdr 不在 PATH，用 `claude -p` 當領導開一個 `--workers subagents` 的小任務，從開任務、計畫審查、派工、波審查跑到 dk-task-close 合併；事後核對 process.md、report.md、模型行、程式真的合進去、子代理紀錄裡實際用的 model 與指定的相同；另開一個故意派 codex 角色的情形看到擋下（檢查：qa report 貼指令、版本、process.md 全文與結果；report 明寫「跑成」或「沒跑成」；沒跑成就寫卡在哪，這條標 `【未達成】`，PR 內文也要寫）。先用小例子確認 `claude -p` 會不會等背景子代理做完、權限詢問怎麼處理，再跑整個流程；另讓員工試一條會被擋的無害指令，核對 guard.log
 
 ## 檔案所有權
 | 成員 | 可改 | 只讀 | 獨佔資源 |
 |---|---|---|---|
-| backend-flow | .dkbo/lib/common.sh, .dkbo/bin/dk-task-new, .dkbo/bin/dk-leader, .dkbo/bin/dk-resume, .dkbo/bin/dk-task-close, .dkbo/bin/dk-status, .dkbo/bin/dk-pending, .dkbo/bin/dk-brief-check, .dkbo/bin/dk-kind, .dkbo/install.sh, .dkbo/agents/**, .dkbo/settings.env, .dkbo/templates/task.env, .dkbo/templates/seed/**, .gitignore, tests/helpers.bash, tests/unit/01_common.bats, tests/unit/05_task_new.bats, tests/unit/10_resume.bats, tests/unit/12_task_close.bats, tests/unit/13_leader.bats, tests/unit/14_install.bats, tests/unit/16_brief_check.bats, tests/unit/23_leader_kind.bats, tests/unit/36_fixture.bats, tests/unit/38_status.bats, tests/unit/43_pending.bats, tests/unit/59_workers_e2e.bats | .dkbo/**, tests/** |  |
+| backend-flow | .dkbo/lib/common.sh, .dkbo/bin/dk-task-new, .dkbo/bin/dk-leader, .dkbo/bin/dk-resume, .dkbo/bin/dk-task-close, .dkbo/bin/dk-status, .dkbo/bin/dk-brief-check, .dkbo/install.sh, .dkbo/agents/**, .dkbo/settings.env, .dkbo/templates/task.env, .dkbo/templates/seed/**, .gitignore, tests/helpers.bash, tests/unit/01_common.bats, tests/unit/05_task_new.bats, tests/unit/10_resume.bats, tests/unit/12_task_close.bats, tests/unit/13_leader.bats, tests/unit/14_install.bats, tests/unit/16_brief_check.bats, tests/unit/23_leader_kind.bats, tests/unit/36_fixture.bats, tests/unit/38_status.bats, tests/unit/59_workers_e2e.bats | .dkbo/**, tests/** |  |
 | backend-disp | .dkbo/lib/workers.sh, .dkbo/lib/prompt.sh, .dkbo/lib/review.sh, .dkbo/lib/layout.sh, .dkbo/bin/dk-spawn, .dkbo/bin/dk-msg, .dkbo/bin/dk-watch, .dkbo/bin/dk-wave-open, .dkbo/bin/dk-wave-close, .dkbo/bin/dk-review, .dkbo/bin/dk-brief-review, .dkbo/hooks/dk-guard, tests/unit/06_msg.bats, tests/unit/07_spawn.bats, tests/unit/08_wave_close.bats, tests/unit/09_watch.bats, tests/unit/18_wave_open.bats, tests/unit/20_review.bats, tests/unit/28_brief_review.bats, tests/unit/40_guard.bats | .dkbo/**, tests/** |  |
-| backend-docs | README.md, README.en.md, .dkbo/README.md, .dkbo/CLOUD.md, .dkbo/LEADER.md, .dkbo/PROTOCOL.md, .dkbo/status-schema.md, .dkbo/skills/**, changes/2026-12-26-subworker.md, tests/unit/25_docs_subworker.bats | .dkbo/**, tests/** |  |
-| qa | — | .dkbo/**, tests/** |  |
+| backend-docs | README.md, README.en.md, .dkbo/README.md, .dkbo/SUBAGENTS.md, .dkbo/ENTRY.md, .dkbo/CLOUD.md, .dkbo/LEADER.md, .dkbo/PROTOCOL.md, .dkbo/status-schema.md, .dkbo/skills/**, changes/2026-12-26-subworker.md, tests/unit/25_docs_subworker.bats | .dkbo/**, tests/** |  |
+| qa | — | .dkbo/**, tests/** | $HOME/.dkbo-verify |
 
 ## 共用契約
 | 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
@@ -66,7 +66,9 @@
 - `dk_require_herdr` 在腳本最前面、還沒讀任務；換成 dk_require_host 時注意 dk-task-new（新任務的模式由旗標與設定決定）與 dk-msg 的雜務路徑（照舊要 herdr）。
 - 佇列判斷沿用 `dk_queue_dir`／`DK_QUEUED`。
 - 沒有 herdr 時，既有「失敗就吞掉」的 herdr 呼叫（桌面通知、改名、關 pane／tab、均分）在子代理任務直接不叫，不留 `herdr-degraded`。
-- 先寫共用契約那幾支函式並通知夥伴，再做各自的部分。整合測試 59_workers_e2e.bats 等 backend-disp 交件後再定稿。
+- 先寫共用契約那幾支函式並通知夥伴，再做各自的部分。整合測試 59_workers_e2e.bats 等 backend-disp 交件後再定稿；抓到 backend-disp 的錯由領導轉 [BUG]。
+- backend-docs 交件前對照兩位 backend 最終的旗標、訊息與輸出。
+- 波 1 兩位 L 前後相接，可能超過整波逾時；逾時通知先看 state 有沒有在動，再決定要不要介入。
 
 ## 波次表
 | 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
``````
