# 員工可選子代理 — 計畫審查第 2 輪（只複查改過的地方）
第 1 輪你提了意見，領導已照那些意見改過 brief。這一輪**只複查改過的地方**，不必整份重讀。
你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、不派工、不寫程式。
意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（依序）
1. 讀最下面的 diff：第 1 輪你讀的那一份 brief → 現在的 brief。
2. 到現在的 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/brief.md 讀改過的段落，以及**引用到**改過內容的段落（驗收標準、檔案所有權、
   共用契約、波次表常互相引用）：改了一處，別處有沒有跟著對不上？
   要對照人的原話時看需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/request.md。
3. 讀第 1 輪的報告，**逐條核對**每一條必改有沒有真的解決。沒解決的、修法引出新問題的，
   都寫進下面前四段裡對應的那一段，並算進必改：
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/state/reviewer-p1.report.md
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/state/reviewer-p2.report.md

## 全域約束（全文）
- 多窗格模式的行為、輸出、紀錄格式不變：既有 bats 一個字都不改就要全過；真的非改不可就 ESCALATE。既有測試有文件行數上限（run 篇 60 行、plan 篇 25 行、LEADER 30 行），放不下的細節寫進新檔 `.dkbo/SUBAGENTS.md`、篇裡只指路。
- 新測試自己清掉或設定 `CLAUDE_CODE_SESSION_ID`、`CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、`CLAUDE_CODE_EFFORT_LEVEL`、`HERDR_*`，不靠跑的人的環境。
- 純 bash 3.2 相容、不加依賴；shellcheck 乾淨（指令見 `.dkbo/PROJECT.md`）；註解與訊息用繁體中文，只寫必要的。
- 不改 `.dkbo/bin/dk-queue`、`.dkbo/bin/dk-boss`、`.dkbo/lib/boss-seat.sh`、`.dkbo/bin/dk-chore*`、`.dkbo/VERSION`、`CHANGELOG.md`、`.github/`。
- 任何會被 commit 的檔不得有 email、session id 或連結、環境編號、家目錄絕對路徑。
- 測試一律用 `tests/helpers.bash` 的暫存專案，不碰真的 repo、herdr、claude。
- 子代理能力的敘述只准照「查證結果」一節寫，不照記憶。

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/state/reviewer-p1.r2.report.md，格式固定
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
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-subworkers/state/reviewer-p1.r2.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r2: <可以開工|要改 N 處>，見 report"

## 改了什麼（diff）
``````diff
--- r1
+++ now
@@ -6,10 +6,11 @@
 
 ## 目標（≤3 行）
 任務可選員工方式：`panes`（herdr 多窗格，預設，行為一字不變）或 `subagents`（領導用 Claude Code 內建子代理當員工與審查員）。
-子代理模式走完整套流程與紀錄，單一任務從開任務到結案一次都不呼叫 herdr。
+子代理模式走完整套流程與紀錄，單一任務從開任務到結案一次都不呼叫 herdr（例外：走 PR 交付的 `dk-ship` 桌面通知，不改、寫進限制）。
 
 ## 全域約束
-- 多窗格模式的行為、輸出、紀錄格式不變：既有 bats 不改斷言就要全過（只准為新檔、新鍵加條目）。
+- 多窗格模式的行為、輸出、紀錄格式不變：既有 bats 一個字都不改就要全過；真的非改不可就 ESCALATE。既有測試有文件行數上限（run 篇 60 行、plan 篇 25 行、LEADER 30 行），放不下的細節寫進新檔 `.dkbo/SUBAGENTS.md`、篇裡只指路。
+- 新測試自己清掉或設定 `CLAUDE_CODE_SESSION_ID`、`CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、`CLAUDE_CODE_EFFORT_LEVEL`、`HERDR_*`，不靠跑的人的環境。
 - 純 bash 3.2 相容、不加依賴；shellcheck 乾淨（指令見 `.dkbo/PROJECT.md`）；註解與訊息用繁體中文，只寫必要的。
 - 不改 `.dkbo/bin/dk-queue`、`.dkbo/bin/dk-boss`、`.dkbo/lib/boss-seat.sh`、`.dkbo/bin/dk-chore*`、`.dkbo/VERSION`、`CHANGELOG.md`、`.github/`。
 - 任何會被 commit 的檔不得有 email、session id 或連結、環境編號、家目錄絕對路徑。
@@ -26,38 +27,38 @@
 - 清上下文：逐字紀錄存在該 session 底下（`subagents/agent-<id>.jsonl`），壓縮不影響；重啟後 resume 同一個 session 可用 agentId 續。`/clear` 之後是新的 session，文件沒有保證續得到舊的子代理，所以設計成靠檔案接回：`dk-resume <短名>` 重新綁定，session 不同的成員一律 `dk-spawn --resume` 重派。
 
 ## 驗收標準
-- [ ] AC1 `settings.env` 新鍵 `DK_WORKERS`（`panes`｜`subagents`；沒有這個鍵＝`panes`；其他值 `dk-task-new` 死掉並列出合法值）（檢查：59_workers_task.bats 四種值各一條）
+- [ ] AC1 `settings.env` 新鍵 `DK_WORKERS`（`panes`｜`subagents`；沒有這個鍵＝`panes`；其他值 `dk-task-new` 死掉並列出合法值）；`.dkbo/settings.env` 與 `templates/seed/settings.seed.env` 都有 `DK_WORKERS="panes"` 加註解；`settings.local.env` 不收這個鍵（檢查：59_workers_task.bats 逐項）
 - [ ] AC2 `dk-task-new <short> "<名>" --workers panes|subagents` 蓋過專案設定；結果凍結在 `.task.env` 的 `DK_TASK_WORKERS`，process 記 `workers <值>`；之後改 settings.env、或環境變數帶同名鍵，都不影響這個任務；沒有這個鍵的舊任務當 `panes`；沒有任何指令能改已建立任務的值，`--workers` 與 `--gate1` 並用死掉（檢查：59 逐項）
 - [ ] AC3 佇列任務（含 BOSS 派的）一律 `panes`：專案設定是 `subagents` 時照走窗格並在 stderr 與 process 說明原因；明寫 `--workers subagents` 死掉（檢查：59）
-- [ ] AC4 只支援 Claude，擋下不代換：子代理模式下 (a) `dk-task-new` 在 `DK_LEADER_KIND` 不是 claude 時死掉；`DK_REVIEW_KINDS` 或角色檔有非 claude 時逐一 WARN；(b) `dk-brief-check` 對波次表成員的角色 kind、審查欄 `kinds:` 含非 claude 記 FAIL；(c) `dk-spawn` 對非 claude（角色檔或 `--kind`）死掉，訊息含角色、kind、兩條出路（改 `--kind claude`；用多窗格重開任務）；(d) `dk-review`／`dk-brief-review` 的 kind 名單含非 claude 就整次死掉、一位都不派，並提示 `--kinds claude`（檢查：59 測 a、b，60 測 c、d）
-- [ ] AC5 不用 herdr：清掉 `HERDR_ENV`／`HERDR_PANE_ID`、PATH 上的 herdr 換成「一被呼叫就記錄並失敗」的替身，子代理任務跑完 task-new → brief-review → gate1 → `dk-leader --run` → wave-open → spawn → `[DONE]` → review-pack → review → wave-close → 整枝評議 → task-close（合併與 `--abandon` 各一），全部成功且替身零次被呼叫；`dk-resume`、`dk-status --json`、`dk-metrics`、`dk-timeline` 亦同（檢查：61_workers_flow.bats）
+- [ ] AC4 只支援 Claude，擋下不代換：子代理模式下 (a) `dk-task-new` 在 `DK_LEADER_KIND` 不是 claude 時死掉；`DK_REVIEW_KINDS` 或角色檔有非 claude 時逐一 WARN；(b) `dk-brief-check`：審查欄 `kinds:` 含非 claude → FAIL；波次表成員的角色 kind 非 claude → WARN「派工時要帶 `--kind claude`」；(c) `dk-spawn` 對非 claude（角色檔或 `--kind`）死掉，訊息含角色、kind、兩條出路（改 `--kind claude`；用多窗格重開任務）；(d) `dk-review`／`dk-brief-review` 的 kind 名單含非 claude 就整次死掉、一位都不派，並提示 `--kinds claude`；(e) `dk-leader --run` 帶 `--kind`／`--model`／`--effort` 死掉並說明沿用同一個 session（檢查：59 測 a、b、e，60 測 c、d）
+- [ ] AC5 不用 herdr：清掉 `HERDR_ENV`／`HERDR_PANE_ID`、PATH 上的 herdr 換成「一被呼叫就記錄並失敗」的替身，測試自設 `CLAUDE_CODE_SESSION_ID`，子代理任務跑完 task-new → brief-review → gate1 → `dk-leader --run` → wave-open → spawn → `[DONE]` → review-pack → review → wave-close → 整枝評議 → task-close（合併與 `--abandon` 各一），全部成功且替身零次被呼叫；`dk-resume`、`dk-pending add`、`dk-status --json`、`dk-metrics`、`dk-timeline` 亦同。領導人在 herdr 裡（有 `HERDR_ENV`、`HERDR_PANE_ID`）選子代理時，同一條合併流程替身也是零次。`install.sh` 找不到 herdr 只警告並繼續，版本過低照舊拒絕（檢查：61_workers_flow.bats；install 在 59）
 - [ ] AC6 `dk-spawn` 在子代理模式不開 pane，產出 `briefs/<state 名>.agent.json`（C3 形狀），`model`／`effort` 等於該檔位（含 `--model`／`--effort`／`--handoff` 覆寫）解析出的值；process 照樣有 `spawn …` 與 `model …` 行、格式與多窗格相同，`dk-metrics` 讀得到（檢查：60 逐欄比對、41 不變）
 - [ ] AC7 有 `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` 或 `CLAUDE_CODE_EFFORT_LEVEL` 時，`dk-spawn` 警告指定的 model／effort 會被蓋掉，並記 process `model-override …`（檢查：60）
-- [ ] AC8 訊息：C4 全部成立，含 dev `[DONE]` 的 state 形狀檢查、全員交件時 process 記 `dev-done wave <N>`、領導送 `[TASK]`／`[BUG]` 時重設交付狀態、員工對員工被拒、忘了 `--as` 被拒、隔離規則（檢查：60 逐條）
-- [ ] AC9 續傳與接回：`dk-spawn --agent-id` 登記；`dk-resume` 對每位成員印「同一個 session → SendMessage 給 <agentId>」或「session 不同／未登記 → `dk-spawn … --resume`」（含原本的 tier/model/effort；reviewer 走關掉再補派）；`dk-spawn --resume` 換掉舊列、提示檔帶續作說明；session id 只落在 `.blocked/`，結案後不留、不進 commit（檢查：59 測 resume、60 測登記與重派、61 測結案後 git 內容）
+- [ ] AC8 訊息：C4 全部成立，含 dev `[DONE]` 的 state 形狀檢查、全員交件時 process 記 `dev-done wave <N>`、領導送 `[TASK]`／`[BUG]` 時重設交付狀態、`--as` 送給 leader 以外的人 exit 2 且 messages.log 不增加、忘了 `--as` 被拒；兩波同成員時波 2 只有一位交件不記 `dev-done`，全員交了才記一次，重派後再交再記（檢查：60 逐條）
+- [ ] AC9 續傳與接回：`dk-spawn --agent-id` 登記；`dk-resume` 對每位成員印「同一個 session → SendMessage 給 <agentId>」或「session 不同／未登記 → `dk-spawn … --resume`」（含原本的 tier/model/effort；reviewer 走關掉再補派）；`dk-spawn --resume` 換掉舊列、提示檔帶續作說明；標記讀不到（`-`）一律當不同；session id 只落在不進版控的 `.sessions/`：合併、`--abandon`、`--auto` 退回三條路之後 `git log --all -p` 找不到測試用的 session id，前兩條之後 `.sessions/` 沒有指向本任務的綁定（含 `/clear` 前舊 session 的）（檢查：59 測 resume、60 測登記與重派、61 測三條路）
 - [ ] AC10 結波四道閘（裁定、報告、測試、所有權）在子代理模式照樣擋（檢查：60 或 61 各閘一條紅、一條綠）；`dk-wave-close --agent` 可收掉一位並提醒還在跑就先 TaskStop
-- [ ] AC11 文件：README.md、README.en.md、`.dkbo/README.md`、`.dkbo/CLOUD.md`（若有相衝的句子）、LEADER、PROTOCOL、ENTRY、plan/run/init 篇寫清楚：怎麼選（設定與 `--workers`）、差別表、限制（只支援 Claude、沒有守望／逾時／額度自動熔斷、沒有 dk-guard、員工不能互傳、每位做完都會叫醒領導、模型與 effort 可能被環境變數蓋掉、`/clear` 接回方式、雜務／佇列／BOSS／第二領導仍需 herdr 與原因）（檢查：25_docs_workers.bats 逐項 grep）
+- [ ] AC11 文件：README.md、README.en.md、`.dkbo/README.md`、`.dkbo/SUBAGENTS.md`（完整說明）、LEADER、PROTOCOL、ENTRY、plan/run/init 篇寫清楚：怎麼選（設定與 `--workers`）、差別表、限制（只支援 Claude、沒有守望／逾時／額度自動熔斷、沒有 dk-guard、員工不能互傳、每位做完都會叫醒領導、員工不能再開子代理、權限詢問出現在領導的 session、effort 參數要 Claude Code 2.1.292 以上否則記 `effort-unapplied`、模型與 effort 可能被環境變數蓋掉、`/clear` 接回方式、雜務／佇列／BOSS／第二領導仍需 herdr 與原因、`dk-ship` 通知例外）；run 篇寫明：領導在 dev 全員完成後才派 qa、qa 的 BUG 由領導轉並自己記 `rework <波> <成員> qa`（檢查：25_docs_workers.bats 每個檔、每個限制各一個關鍵句 grep）
 - [ ] AC12 `changes/2026-12-27-subworkers.md` 符合 changes/README 格式，含 feat、升級說明與測試條數（檢查：42 既有測試＋25_docs_workers）
-- [ ] AC13 用子代理模式在暫存專案實跑一個小任務到合併，結果與踩到的問題寫進 report；沒跑成就明說（檢查：report.md「驗證」段有步驟表）
+- [ ] AC13 用子代理模式在暫存專案實跑一個小任務到合併，結果與踩到的問題寫進 report；沒跑成就明說；由領導在波 2 結波前做（子代理開不了子代理）（檢查：report.md「驗證」段有步驟表）
 - [ ] AC14 整套 `tests/run.sh` 與起點相比沒有新的紅，shellcheck 零告警（檢查：兩份輸出比對）
 
 ## 檔案所有權
 | 成員 | 可改 | 只讀 | 獨佔資源 |
 |---|---|---|---|
-| backend-task | .dkbo/lib/workers.sh, .dkbo/lib/common.sh, .dkbo/lib/title.sh, .dkbo/settings.env, .dkbo/templates/task.env, .dkbo/bin/dk-task-new, .dkbo/bin/dk-leader, .dkbo/bin/dk-task-close, .dkbo/bin/dk-watch, .dkbo/bin/dk-resume, .dkbo/bin/dk-status, .dkbo/bin/dk-brief-check, tests/unit/59_workers_task.bats | .dkbo/lib/brief.sh | — |
+| backend-task | .dkbo/lib/workers.sh, .dkbo/lib/common.sh, .dkbo/lib/title.sh, .dkbo/settings.env, .dkbo/templates/seed/settings.seed.env, .dkbo/install.sh, .dkbo/bin/dk-pending, .dkbo/templates/task.env, .dkbo/bin/dk-task-new, .dkbo/bin/dk-leader, .dkbo/bin/dk-task-close, .dkbo/bin/dk-watch, .dkbo/bin/dk-resume, .dkbo/bin/dk-status, .dkbo/bin/dk-brief-check, tests/unit/59_workers_task.bats | .dkbo/lib/brief.sh | — |
 | backend-dispatch | .dkbo/bin/dk-spawn, .dkbo/bin/dk-msg, .dkbo/bin/dk-wave-open, .dkbo/bin/dk-wave-close, .dkbo/bin/dk-review, .dkbo/bin/dk-brief-review, .dkbo/lib/review.sh, .dkbo/lib/prompt.sh, tests/unit/60_workers_dispatch.bats | .dkbo/lib/workers.sh | — |
-| backend-docs | README.md, README.en.md, .dkbo/README.md, .dkbo/CLOUD.md, .dkbo/ENTRY.md, .dkbo/LEADER.md, .dkbo/PROTOCOL.md, .dkbo/PROJECT.md, .dkbo/skills/**, .dkbo/templates/report-employee.md, changes/2026-12-27-subworkers.md, tests/unit/25_docs_workers.bats | .dkbo/bin/** | — |
+| backend-docs | README.md, README.en.md, .dkbo/README.md, .dkbo/SUBAGENTS.md, .dkbo/CLOUD.md, .dkbo/ENTRY.md, .dkbo/LEADER.md, .dkbo/PROTOCOL.md, .dkbo/PROJECT.md, .dkbo/skills/**, .dkbo/templates/report-employee.md, changes/2026-12-27-subworkers.md, tests/unit/25_docs_workers.bats | .dkbo/bin/** | — |
 | qa | tests/unit/61_workers_flow.bats | .dkbo/** | — |
 
 ## 共用契約
 | 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
 |---|---|---|---|---|
-| C1 模式判斷 | backend-task | backend-dispatch, qa@波2 | `lib/workers.sh`（由 common.sh 尾端 source，每支腳本都有）：`dk_workers_of DIR` 印 `panes`\|`subagents`，**只讀** `DIR/.task.env` 檔內的 `DK_TASK_WORKERS=`，不吃環境變數，缺＝panes；`dk_sub_mode [DIR]`（預設 `dk_task_dir`）子代理模式回 0；`dk_require_workers`：先試著找綁定任務，子代理模式直接回 0，否則等同 `dk_require_herdr`。**開工第一件事就先交這個檔**（先於其他工作），dispatch 在它出現前可自己照簽名寫測試 | ESCALATE |
+| C1 模式判斷 | backend-task | backend-dispatch, qa@波2 | `lib/workers.sh`（由 common.sh 尾端 source，每支腳本都有）：`dk_workers_of DIR` 印 `panes`\|`subagents`，**只讀** `DIR/.task.env` 檔內的 `DK_TASK_WORKERS=`，不吃環境變數，缺＝panes；`dk_sub_mode [DIR]`（預設 `dk_task_dir`）子代理模式回 0；`dk_require_workers`：先試著找綁定任務，子代理模式直接回 0，否則等同 `dk_require_herdr`。沒有綁定任務時安靜回非零。**開工第一件事就先交** workers.sh 與 common.sh 的三處（source、`dk_task_dir` 改用 `dk_bind_key`、`dk_settings` 新鍵），dispatch 在它出現前先照簽名寫測試 | ESCALATE |
 | C2 綁定鍵 | backend-task | backend-dispatch | `dk_bind_key`：有 `HERDR_PANE_ID` 用它，否則 `cc-<CLAUDE_CODE_SESSION_ID>`（只收 `[A-Za-z0-9_-]`），兩者都沒有回非零。`dk_task_dir` 與所有讀寫 `.sessions/<鍵>` 的地方改用它；`.sessions/` 不進版控。`dk_session_mark` 印目前 session 標記（`CLAUDE_CODE_SESSION_ID` 或空） | ESCALATE |
-| C3 派工單 | backend-dispatch | backend-task, qa@波2, backend-docs@波2 | `briefs/<state 名>.agent.json`：`{"description","subagent_type":"general-purpose","model","effort","run_in_background":true,"prompt"}`，用 jq 產生。`dk-spawn` stdout 第一行 `<agent> sub:-`（呼叫端照舊取第一個字），stderr 告訴領導：用 Agent 工具照這份檔開、開好跑 `dk-spawn --agent-id <agent> <agentId>`；沒有 effort 參數就記 `dk-process "effort-unapplied <agent>: <原因>"`。`.panes` 列維持六欄 `<agent> sub:<agentId或-> <epoch> <group> <1；worktree:false 的角色是 0> 0`。`--agent-id` 把第二欄換成 `sub:<id>` 並寫 `.blocked/<agent>.sub`（一行 `<agentId> <session 標記或->`）；id 只收 `[A-Za-z0-9_-]+`，agent 不在 .panes 就死 | ESCALATE |
-| C4 子代理訊息 | backend-dispatch | backend-task, qa@波2, backend-docs@波2 | 員工：`$DK_ROOT/bin/dk-msg --as <agent> --task <任務目錄> leader "[TYPE] …"`，只寫 messages.log（跑完 state 檢查），不送 herdr；真正叫醒領導的是子代理結束這一輪，所以提示要求最後一則回覆就是那句訊息。`--as` 的 agent 要在 .panes；目標不是 leader → exit 2，說明由領導轉。子代理模式下沒有 `--as` 又寄給 leader → exit 2。領導：`dk-msg <agent> "[TASK] …"` 做既有檢查與 redispatch、寫 log，stdout 印「用 SendMessage 送給 <agentId>：」與整句內文，回 0；沒登記 agentId → exit 1 並提示先登記或 `dk-spawn --resume`（log 記 UNDELIVERED）。dev `[DONE]` 使本波 dev 全員 status: done 時 process 記一次 `dev-done wave <N>`，重派後可再記。多窗格模式用 `--as`／`--task` → 死 | ESCALATE |
-| C5 首段提示 | backend-dispatch | backend-docs@波2 | `dk_first_prompt` 的內容加上子代理專用段：你沒有自己的 DK_* 環境變數，不要跑 dk-whoami、dk-process 或其他領導指令；訊息一律用 C4 寫法（印出填好的整句）；`$DK_ROOT` 換成絕對路徑；`cd` 不保留，指令一律 `git -C`／絕對路徑或同一行 `cd … &&`，worktree 路徑寫明；不准再開子代理；要問人或要別人改檔就送 ESCALATE／QUESTION 給 leader 然後結束；沒有 dk-guard，照 PROTOCOL「停止條件」自律（reviewer 只讀） | ESCALATE |
-| C6 交棒 | backend-task | qa@波2, backend-docs@波2 | 子代理模式 `dk-leader <short> --run`：切 worktree、寫 .repos、跑依賴鉤子，不開 tab、不起新領導，記 `materialize repos …` 與 `handoff same-session`，印「同一個 session 接著照 run 篇跑波」；重跑冪等。`dk-watch`（含 `--ensure`／`--events`）在子代理任務印 `watch: 子代理模式不用守望` 並 exit 0、不起行程。`dk-task-close`：`merge-close` 等同 `merge`（沒有 tab）；通知改成只印文字 | ESCALATE |
+| C3 派工單 | backend-dispatch | backend-task, qa@波2, backend-docs@波2 | `briefs/<state 名>.agent.json`：`{"description","subagent_type":"general-purpose","model","effort","run_in_background":true,"prompt"}`，用 jq 產生。`dk-spawn` stdout 第一行 `<agent> sub:-`（呼叫端照舊取第一個字），stderr 告訴領導：用 Agent 工具照這份檔開、開好跑 `dk-spawn --agent-id <agent> <agentId>`；沒有 effort 參數就記 `dk-process "effort-unapplied <agent>: <原因>"`。`.panes` 列維持六欄 `<agent> sub:<agentId或-> <epoch> <group> <1；worktree:false 的角色是 0> 0`。`--agent-id` 把第二欄換成 `sub:<id>` 並寫 `.sessions/sub/<任務目錄名>/<agent>`（一行 `<agentId> <session 標記或->`；`dk-wave-close`（含 `--agent`）與重派時刪掉，結案由 dk-task-close 整個刪）；id 只收 `[A-Za-z0-9_-]+`，agent 不在 .panes 就死 | ESCALATE |
+| C4 子代理訊息 | backend-dispatch | backend-task, qa@波2, backend-docs@波2 | 員工：`$DK_ROOT/bin/dk-msg --as <agent> --task <任務目錄> leader "[TYPE] …"`，只寫 messages.log（跑完 state 檢查），不送 herdr；真正叫醒領導的是子代理結束這一輪，所以提示要求最後一則回覆就是那句訊息。`--as` 的 agent 要在 .panes；目標不是 leader → exit 2，說明由領導轉。子代理模式下沒有 `--as` 又寄給 leader → exit 2。領導：`dk-msg <agent> "[TASK] …"` 做既有檢查與 redispatch、寫 log，stdout 印「用 SendMessage 送給 <agentId>：」與整句內文，回 0；沒登記 agentId → exit 1 並提示先登記或 `dk-spawn --resume`（log 記 UNDELIVERED）。本波波次表的 dev（不含待命）全員都在這一輪交付（判準同 dk-watch 的 `dev_delivered`：status: done 且內容與 `dk-spawn`／重派時的快照不同、或已有本波 latch；還沒派出的算未交）才在 process 記一次 dk-watch 同格式的 `dev-done wave <N>` 行，重派後再交再記。多窗格模式用 `--as`／`--task` → 死 | ESCALATE |
+| C5 首段提示 | backend-dispatch | backend-docs@波2 | `dk_first_prompt` 在子代理模式換掉多窗格專用的句子（交接對象、等 dev 送 [DONE]），並加：角色檔、PROTOCOL、切片裡的 dk-msg 一律改用本段寫法、原本寄給 qa／dev 的改寄 leader；qa 發現上游沒交就做完前置、結束這一輪等領導續傳；你沒有自己的 DK_* 環境變數，不要跑 dk-whoami、dk-process 或其他領導指令；訊息一律用 C4 寫法（印出填好的整句）；`$DK_ROOT` 換成絕對路徑；`cd` 不保留，指令一律 `git -C`／絕對路徑或同一行 `cd … &&`，worktree 路徑寫明；不准再開子代理；要問人或要別人改檔就送 ESCALATE／QUESTION 給 leader 然後結束；沒有 dk-guard，照 PROTOCOL「停止條件」自律（reviewer 只讀） | ESCALATE |
+| C6 交棒 | backend-task | qa@波2, backend-docs@波2 | 子代理模式 `dk-leader <short> --run`：切 worktree、寫 .repos、跑依賴鉤子，不開 tab、不起新領導，記 `materialize repos …` 與 `handoff run-leader pane same-session`（行首沿用，dk-session、title.sh、dk-boss 才認得是執行階段），印「同一個 session 接著照 run 篇跑波」；重跑冪等。`dk-watch`（含 `--ensure`／`--events`）在子代理任務印 `watch: 子代理模式不用守望` 並 exit 0、不起行程。`dk-task-close`：`merge-close` 等同 `merge`（沒有 tab）；通知改成只印文字；結案清掉 `.sessions/` 裡所有指向本任務的綁定與 `.sessions/sub/<任務>`。`dk-status` 不加欄位 | ESCALATE |
 
 ## 波次表
 | 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
@@ -68,4 +69,4 @@
 | 2 | 驗收 | qa | AC5、AC10 的全流程測試 61，並逐條驗 AC1–AC12 | M | 61 全綠、逐條驗收紀錄 | |
 
 ## 測試閘
-員工交件前跑：`tests/run.sh --changed 04a619a`（在自己的 worktree）與 PROJECT.md 的 shellcheck。整套由領導跑。
+波 2 的 qa 找到波 1 的錯：回報領導，領導開修復波。員工交件前跑：`tests/run.sh --changed 04a619a`（在自己的 worktree）與 PROJECT.md 的 shellcheck。整套由領導跑。
``````
