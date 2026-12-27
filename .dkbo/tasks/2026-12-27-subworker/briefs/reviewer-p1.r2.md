# 員工改由子代理擔任（二選一） — 計畫審查第 2 輪（只複查改過的地方）
第 1 輪你提了意見，領導已照那些意見改過 brief。這一輪**只複查改過的地方**，不必整份重讀。
你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、不派工、不寫程式。
意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（依序）
1. 讀最下面的 diff：第 1 輪你讀的那一份 brief → 現在的 brief。
2. 到現在的 brief ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/brief.md 讀改過的段落，以及**引用到**改過內容的段落（驗收標準、檔案所有權、
   共用契約、波次表常互相引用）：改了一處，別處有沒有跟著對不上？
   要對照人的原話時看需求原文 ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/request.md。
3. 讀第 1 輪的報告，**逐條核對**每一條必改有沒有真的解決。沒解決的、修法引出新問題的，
   都寫進下面前四段裡對應的那一段，並算進必改：
   - ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/state/reviewer-p1.report.md

## 全域約束（全文）
- bash 3.2+；shellcheck 乾淨；不加新相依。
- `panes` 模式行為不變：既有 bats 斷言不得放寬或刪除（只准因新增鍵數之類的事實更新數字）。
- 不改 BOSS（dk-boss、boss-seat、boss 篇）與佇列（dk-queue、auto 篇）的程式與行為；不改 `.dkbo/VERSION`、`CHANGELOG.md`。
- 用詞固定：設定鍵 `DK_WORKERS`、任務鍵 `DK_TASK_WORKERS`、值 `panes`／`subagents`；中文叫「窗格模式」「子代理模式」。
- 檔案不放 email、session 連結、session id、環境編號、本機家目錄路徑。
- 子代理模式不得依賴 `herdr`，也不得呼叫它（測試用「PATH 裡的 herdr 一被叫就記錄並失敗」驗）。唯一例外：`dk-pending`、`dk-ship` 既有的桌面通知（失敗本來就被吞掉），這兩支不改，寫進限制。
- 測試用 `tests/helpers.bash` 的夾具；否定斷言用 `refute`／`refute_grep`，不用 `!`。

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/state/reviewer-p1.r2.report.md，格式固定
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
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 ~/dkbo-team/.dkbo/tasks/2026-12-27-subworker/state/reviewer-p1.r2.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r2: <可以開工|要改 N 處>，見 report"

## 改了什麼（diff）
``````diff
--- brief（第 1 輪）
+++ brief（現在）
@@ -17,12 +17,12 @@
 - 不改 BOSS（dk-boss、boss-seat、boss 篇）與佇列（dk-queue、auto 篇）的程式與行為；不改 `.dkbo/VERSION`、`CHANGELOG.md`。
 - 用詞固定：設定鍵 `DK_WORKERS`、任務鍵 `DK_TASK_WORKERS`、值 `panes`／`subagents`；中文叫「窗格模式」「子代理模式」。
 - 檔案不放 email、session 連結、session id、環境編號、本機家目錄路徑。
-- 子代理模式的任何一條路徑都不得呼叫 `herdr`（測試用「PATH 裡的 herdr 一被叫就記錄並失敗」驗）。
+- 子代理模式不得依賴 `herdr`，也不得呼叫它（測試用「PATH 裡的 herdr 一被叫就記錄並失敗」驗）。唯一例外：`dk-pending`、`dk-ship` 既有的桌面通知（失敗本來就被吞掉），這兩支不改，寫進限制。
 - 測試用 `tests/helpers.bash` 的夾具；否定斷言用 `refute`／`refute_grep`，不用 `!`。
 
 ## 官方事實（2026-12-27 查 code.claude.com/docs/en/sub-agents 與 env-vars；標「實測」的是本任務在 Claude Code 2.1.358 做的）
 - 再開子代理：預設可以，最多三層；`CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH=1` 關掉。dkbo 用提示禁止，建議設 1。
-- 續傳訊：領導用 `SendMessage`，`to` 填 agent id，做完的也能叫醒，保留完整對話；收到「你自己停掉」的會被拒。紀錄與主對話壓縮無關；重開 Claude Code 要續接同一個 session 才叫得到。`/clear` 之後是新 session，舊 id 視為叫不到，改用 `dk-spawn … --resume` 從 state 檔重派。
+- 續傳訊：領導用 `SendMessage`，`to` 填 agent id，做完的也能叫醒，保留完整對話；收到「你自己停掉」的會被拒。紀錄與主對話壓縮無關；重開 Claude Code 要續接同一個 session 才叫得到。`/clear` 之後是新 session，舊 id 視為叫不到，改用 `dk-spawn … --resume` 從 state 檔重派。`/clear` 時還在跑的背景子代理會不會停，官方文件沒寫、本任務也沒驗到，所以 `/clear` 前要先等它做完或停掉；人也可以用 `/resume` 回到舊 session 續接。
 - 權限詢問：背景子代理要權限時，詢問出現在領導的主 session、標明是誰問的；按 Esc 只拒絕那一次。子代理沒有 `AskUserQuestion`。
 - 起始目錄是領導當下的目錄；子代理裡 `cd` 與 `export` 不跨 Bash 呼叫（實測）。`CLAUDE_CODE_SESSION_ID` 與領導相同（實測），所以分不出是誰在下指令，員工要用 `dk-msg --as`。
 - model：Agent 工具的 `model` 參數只收別名（haiku、sonnet、opus、fable），優先於 `CLAUDE_CODE_SUBAGENT_MODEL`；但 `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` 會蓋掉它。
@@ -33,26 +33,27 @@
 - [ ] AC1 `settings.env` 與 `templates/seed/settings.seed.env` 有 `DK_WORKERS="panes"`；沒有這個鍵或舊任務沒有 `DK_TASK_WORKERS` 一律當 `panes`；值不合法時 `dk-task-new` 拒絕並列出合法值，不建任務資料夾。（檢查：bats 三種情況）
 - [ ] AC2 `dk-task-new <short> "<名>" [--workers panes|subagents]` 蓋過專案預設並凍結成 `.task.env` 的 `DK_TASK_WORKERS`，process.md 記一行 `workers <值>`；之後改 `settings.env` 不影響已開的任務；`--workers` 與 `--gate1` 並用被拒；沒有任何指令能改已開任務的值。（檢查：bats 開任務後改設定，dk-spawn 仍走原模式）
 - [ ] AC3 佇列任務（`.sessions/queue/<短名>/` 在）一律 `panes`：專案預設是 `subagents` 時印一句說明並記 process；明寫 `--workers subagents` 則拒絕。（檢查：bats）
-- [ ] AC4 子代理模式的 `dk-spawn` 照常驗角色、檔位、切片波號、所有權 repo，記 `spawn …`、`model …` 行（格式與窗格模式相同，`dk-metrics` 讀得到）、寫 `.panes` 列，把首段提示寫進 `prompts/<agent>.md`，並在 stderr 印出領導呼叫 Agent 工具要填的 `subagent_type`、`description`、`model`、`effort`、`prompt`；stdout 第一行以 agent 名開頭。S/M/L 檔位、`--model`、`--effort` 都反映在 `model`／`effort`。（檢查：bats 逐欄比對三個檔位）
-- [ ] AC5 首段提示交代：worktree 絕對路徑、每次 Bash 要自己 `cd`、`dk-msg --as <agent>`、不得再開子代理、`dk-whoami` 印 leader 不算數、最後回覆只寫一句結果；`--resume`／`--handoff` 的段落照帶。（檢查：bats grep 提示檔）
+- [ ] AC4 子代理模式的 `dk-spawn` 照常驗角色、檔位、切片波號、所有權 repo，記 `spawn …`、`model …` 行（格式與窗格模式相同，`dk-metrics` 讀得到）、寫 `.panes` 列，把首段提示寫進 `prompts/<agent>.md`，並在 stderr 印出領導呼叫 Agent 工具要填的 `subagent_type`、`description`、`model`、`effort`、`prompt`；stdout 第一行以 agent 名開頭。S/M/L 檔位、`--model`、`--effort` 都反映在 `model`／`effort`。有設 `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1`、`CLAUDE_CODE_EFFORT_LEVEL` 時 stderr 警告實際值會被蓋掉。（檢查：bats 逐欄比對三個檔位，與兩個警告）
+- [ ] AC5 首段提示交代：worktree 與 `.dkbo` 的絕對路徑（文件裡的 `$DK_ROOT` 指哪裡；提示內不留未展開的 `$DK_ROOT`）、切片裡不帶 `--as` 的 `dk-msg` 也要加上 `--as`、每次 Bash 要自己 `cd`、`dk-msg --as <agent>`、不得再開子代理、`dk-whoami` 印 leader 不算數、最後回覆只寫一句結果；`--resume`／`--handoff` 的段落照帶。（檢查：bats grep 提示檔）
 - [ ] AC6 `dk-spawn --started <agent> <agent-id>` 登記 id；`dk-msg <員工>`（領導送）記 log、重設指派，並印出 `SendMessage` 要填的 `to` 與 `message`；沒登記 id、或 id 是別的 session 登記的，回非零並指路 `dk-spawn … --resume`（reviewer 指路 `dk-wave-close --agent` 後補派）。（檢查：bats 三種情況）
-- [ ] AC7 `dk-msg --as <agent>` 讓員工留話給 leader 或同波夥伴：只記 `messages.log`、不叫任何人，stdout 說明要由領導轉達；dev 的 `[DONE]` 仍驗 state；本波非待命的 dev 全部交件時記一次 `dev-done wave N`；`--as` 的名字不在 `.panes` 就拒絕；reviewer 仍只能對 leader 說；窗格模式帶 `--as` 被拒。（檢查：bats）
+- [ ] AC6b 換人與收尾要先停舊的：`dk-spawn --resume`／`--handoff`、`dk-wave-close`（含 `--agent`、`--force`）、`dk-task-close --abandon` 遇到已登記 id、state 不是 done 的員工，stderr 印「先用 TaskStop 停掉 <agent-id>」；登記的 session（比 `CLAUDE_CODE_SESSION_ID`，不是綁定鍵）不是這一個時，改印「這個 session 停不掉它，先確認它已停」。只提醒、不擋。（檢查：bats grep 兩種訊息）
+- [ ] AC7 `dk-msg --as <agent>` 讓員工留話給 leader 或同波夥伴：只記 `messages.log`、不叫任何人，stdout 說明要由領導轉達；dev 的 `[DONE]` 仍驗 state；本波非待命的 dev 全部交件時記一行 `dev-done wave N …`（格式同 dk-watch；返工後再次全員交件再記一次）；沒帶 `--as` 卻送給 leader 的一律拒絕並提示要帶 `--as`；`--as` 的名字不在 `.panes` 就拒絕；reviewer 仍只能對 leader 說；窗格模式帶 `--as` 被拒。（檢查：bats）
 - [ ] AC8 codex／agy 一律擋下、exit 非零、不寫 `.panes` 與 spawn 行、訊息指名 kind 來源與兩條出路（明寫 `--kind claude`／`--kinds claude`，或改開窗格模式的任務）：角色檔 kind、`--kind`、`DK_REVIEW_KINDS`、brief 審查欄 `kinds:`、`dk-review`／`dk-brief-review --kinds`。名單混到（`claude codex`）也整個擋下，不得只派 claude。`dk-task-new` 開子代理任務時先列出專案裡非 claude 的角色與 `DK_REVIEW_KINDS`（只提醒）。（檢查：bats 每個來源各一條）
 - [ ] AC9 沒有 herdr（PATH 裡沒有、也沒有任何 `HERDR_*`）時，子代理模式依序跑完 `dk-task-new`、`dk-brief-check`、`dk-brief-review`、`--recheck`、`--gate1`、`dk-leader --run`、`dk-wave-open`、`dk-spawn`、`dk-msg`、`dk-review-pack`、`dk-review`、`dk-wave-close`（含 `--agent`）、`dk-resume`、`dk-review --task`、`dk-task-close`（含 `--auto`、`--abandon`）。（檢查：一條端到端 bats，員工的產出由測試代寫）
 - [ ] AC10 子代理模式的任務綁定用 `CLAUDE_CODE_SESSION_ID`（有 `HERDR_PANE_ID` 時照舊用它）；`dk-resume <任務>` 在新 session 重新綁定；兩者都沒有就拒絕並說明要在 Claude Code 裡跑。session id 不得出現在會進版控的檔。（檢查：bats 換 session id 後 dk-resume 綁得回來、記憶 commit 裡 grep 不到 id）
 - [ ] AC11 `dk-leader <short> --run` 在子代理模式只切 worktree、跑依賴鉤子、寫 `.repos` 與 `handoff run-leader` 行，不開 tab、不起新領導，印「你就是執行領導，照 run 篇往下」；重跑是冪等的；帶 `--kind`／`--model`／`--effort` 被拒並說明；失敗照樣 rollback。（檢查：bats）
 - [ ] AC12 `dk-resume` 在子代理模式印員工模式、每位的 agent id 與能不能續傳訊（同 session／要重派），不印守望死掉之類的假警報；`dk-watch --ensure` 印「子代理模式不需要守望」並 exit 0。（檢查：bats）
-- [ ] AC13 `install.sh --workers subagents` 在沒有 herdr 時可以安裝，並把新 seed 的 `settings.env` 設成 `DK_WORKERS="subagents"`；已有的 `settings.env` 不改值，但值已是 `subagents` 時也不檢查 herdr；不帶旗標又沒有 herdr 照舊拒絕，訊息多一句這個選項。（檢查：bats）
+- [ ] AC13 `install.sh --workers subagents` 在沒有 herdr 時可以安裝，並把新 seed 的 `settings.env` 設成 `DK_WORKERS="subagents"`；已有的 `settings.env` 不改值，但值已是 `subagents` 時也不檢查 herdr；不帶旗標又沒有 herdr 照舊拒絕，訊息多一句這個選項。`dk_kinds_available` 在沒有 herdr 執行檔時改列 `kinds/*.sh` 中 PATH 找得到的 CLI；有 herdr 時輸出不變。（檢查：bats）
 - [ ] AC14 既有測試全過（`tests/run.sh --changed 04a619a`，只容許乾淨版本就紅的）；新增 `tests/unit/59_subagents.bats`。（檢查：跑）
-- [ ] AC15 文件：`README.md`、`README.en.md`、`.dkbo/README.md` 各有一段「窗格或子代理」：怎麼選（專案設定、開任務臨時改）、差別表、限制（只支援 Claude；沒有員工 guard；沒有守望與逾時提醒；員工之間不能直接叫醒；`/clear` 後要重派；看不到即時畫面；model／effort 會被哪些環境變數蓋掉；雜務、佇列、BOSS、第二位領導、`dk-verify` 仍要 herdr 與原因）；能力事實附官方連結與查證日期。（檢查：`tests/unit/25_docs_subworker.bats` 錨字）
-- [ ] AC16 `LEADER.md`、`PROTOCOL.md`、plan、run、brain、init 篇寫明子代理模式怎麼做：派工三步（`dk-spawn` → Agent 工具照抄參數 → `--started`）、完成通知代替 `[DONE]` 叫醒、轉達員工訊息、`dk-msg` 後用 `SendMessage`、權限詢問、API 錯誤／額度、`/clear` 之後。`settings.env` 的鍵說明與 init 的鍵數同步。（檢查：25_docs_subworker.bats 錨字）
+- [ ] AC15 文件：`README.md`、`README.en.md`、`.dkbo/README.md` 各有一段「窗格或子代理」：怎麼選（專案設定、開任務臨時改）、差別表、限制（只支援 Claude；沒有員工 guard；沒有守望與逾時提醒；員工之間不能直接叫醒；`/clear` 後要重派；看不到即時畫面；換人要自己停舊的；model／effort 會被哪些環境變數蓋掉；雜務、佇列、BOSS、第二位領導、`dk-verify` 仍要 herdr 與原因）；能力事實附官方連結與查證日期。（檢查：`tests/unit/25_docs_subworker.bats` 錨字）
+- [ ] AC16 `LEADER.md`、`PROTOCOL.md`、plan、run、brain、init 篇寫明子代理模式怎麼做：派工三步（`dk-spawn` → Agent 工具照抄參數 → `--started`）、完成通知代替 `[DONE]` 叫醒、轉達員工訊息、`dk-msg` 後用 `SendMessage`、權限詢問、API 錯誤／額度、換人前先 TaskStop 舊的、`/clear` 前先等員工做完或停掉、`/clear` 之後怎麼接。init 篇第 1、2a 步寫明沒有 herdr 時怎麼做。`settings.env` 的鍵說明與 init 的鍵數同步。（檢查：25_docs_subworker.bats 錨字）
 - [ ] AC17 `changes/2026-12-27-subworker.md` 照 `changes/README.md` 格式。（檢查：25_docs_subworker.bats 與 42 號測試）
 - [ ] AC18 領導用這一版在暫存專案以子代理模式實跑一個小任務（真的子代理），從 `dk-task-new` 到 `dk-task-close`，結果寫進 report.md；沒跑成就明說。（檢查：report.md 有逐步結果表）
 
 ## 檔案所有權
 | 成員 | 可改 | 只讀 | 獨佔資源 |
 |---|---|---|---|
-| backend | .dkbo/bin/dk-task-new, .dkbo/bin/dk-spawn, .dkbo/bin/dk-msg, .dkbo/bin/dk-leader, .dkbo/bin/dk-wave-open, .dkbo/bin/dk-wave-close, .dkbo/bin/dk-task-close, .dkbo/bin/dk-resume, .dkbo/bin/dk-watch, .dkbo/bin/dk-review, .dkbo/bin/dk-brief-review, .dkbo/bin/dk-whoami, .dkbo/lib/common.sh, .dkbo/lib/review.sh, .dkbo/lib/prompt.sh, .dkbo/lib/layout.sh, .dkbo/lib/subagent.sh, .dkbo/install.sh, .dkbo/settings.env, .dkbo/templates/task.env, .dkbo/templates/seed/settings.seed.env, tests/unit/59_subagents.bats, tests/unit/0*.bats, tests/unit/1*.bats, tests/unit/20_review.bats, tests/unit/21_version.bats, tests/unit/22_ownership.bats, tests/unit/23_leader_kind.bats, tests/unit/24_portability.bats, tests/unit/25_docs_autoq.bats, tests/unit/25_docs_boss.bats, tests/unit/25_docs_clearchore.bats, tests/unit/25_docs_cloudchief.bats, tests/unit/25_docs_hubagents.bats, tests/unit/25_docs_lanes.bats, tests/unit/25_docs_parallel.bats, tests/unit/25_docs_policy.bats, tests/unit/25_docs_prflow.bats, tests/unit/25_docs_shipci.bats, tests/unit/25_docs_tier.bats, tests/unit/25_docs_tierstats.bats, tests/unit/25_docs_titlerc.bats, tests/unit/25_docs_wsrepo.bats, tests/unit/26_watch_events.bats, tests/unit/27_qa_gate.bats, tests/unit/28_brief_review.bats, tests/unit/29_constraints.bats, tests/unit/3*.bats, tests/unit/4*.bats, tests/unit/5*.bats | .dkbo/** | — |
+| backend | .dkbo/bin/dk-task-new, .dkbo/bin/dk-spawn, .dkbo/bin/dk-msg, .dkbo/bin/dk-leader, .dkbo/bin/dk-wave-open, .dkbo/bin/dk-wave-close, .dkbo/bin/dk-task-close, .dkbo/bin/dk-resume, .dkbo/bin/dk-watch, .dkbo/bin/dk-review, .dkbo/bin/dk-brief-review, .dkbo/bin/dk-whoami, .dkbo/lib/common.sh, .dkbo/lib/kinds.sh, .dkbo/lib/review.sh, .dkbo/lib/prompt.sh, .dkbo/lib/layout.sh, .dkbo/lib/subagent.sh, .dkbo/install.sh, .dkbo/settings.env, .dkbo/templates/task.env, .dkbo/templates/seed/settings.seed.env, tests/unit/59_subagents.bats, tests/helpers.bash, tests/unit/0*.bats, tests/unit/1*.bats, tests/unit/20_review.bats, tests/unit/21_version.bats, tests/unit/22_ownership.bats, tests/unit/23_leader_kind.bats, tests/unit/24_portability.bats, tests/unit/25_docs_autoq.bats, tests/unit/25_docs_boss.bats, tests/unit/25_docs_clearchore.bats, tests/unit/25_docs_cloudchief.bats, tests/unit/25_docs_hubagents.bats, tests/unit/25_docs_lanes.bats, tests/unit/25_docs_parallel.bats, tests/unit/25_docs_policy.bats, tests/unit/25_docs_prflow.bats, tests/unit/25_docs_shipci.bats, tests/unit/25_docs_tier.bats, tests/unit/25_docs_tierstats.bats, tests/unit/25_docs_titlerc.bats, tests/unit/25_docs_wsrepo.bats, tests/unit/26_watch_events.bats, tests/unit/27_qa_gate.bats, tests/unit/28_brief_review.bats, tests/unit/29_constraints.bats, tests/unit/3*.bats, tests/unit/4*.bats, tests/unit/5*.bats | .dkbo/** | — |
 | it-docs | README.md, README.en.md, .dkbo/README.md, .dkbo/LEADER.md, .dkbo/PROTOCOL.md, .dkbo/ENTRY.md, .dkbo/PROJECT.md, .dkbo/skills/plan/SKILL.md, .dkbo/skills/run/SKILL.md, .dkbo/skills/brain/SKILL.md, .dkbo/skills/init/SKILL.md, changes/2026-12-27-subworker.md, tests/unit/25_docs_subworker.bats | .dkbo/** | — |
 
 ## 共用契約
@@ -65,3 +66,4 @@
 |---|---|---|---|---|---|---|
 | 1 | 實作 | backend | AC1–AC14：腳本與測試 | L | 相關測試與 --changed 過 | 預設 |
 | 1 | 實作 | it-docs | AC15–AC17：文件、changes、25_docs_subworker.bats | M | 文件測試過 | |
+波 1 審完後領導做 AC18 實跑；審查與實跑找到的問題集中開一個修復波。
``````
