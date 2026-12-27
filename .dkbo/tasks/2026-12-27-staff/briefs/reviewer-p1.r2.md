# 員工可選多窗格或子代理 — 計畫審查第 2 輪（只複查改過的地方）
第 1 輪你提了意見，領導已照那些意見改過 brief。這一輪**只複查改過的地方**，不必整份重讀。
你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、不派工、不寫程式。
意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（依序）
1. 讀最下面的 diff：第 1 輪你讀的那一份 brief → 現在的 brief。
2. 到現在的 brief <專案根>/.dkbo/tasks/2026-12-27-staff/brief.md 讀改過的段落，以及**引用到**改過內容的段落（驗收標準、檔案所有權、
   共用契約、波次表常互相引用）：改了一處，別處有沒有跟著對不上？
   要對照人的原話時看需求原文 <專案根>/.dkbo/tasks/2026-12-27-staff/request.md。
3. 讀第 1 輪的報告，**逐條核對**每一條必改有沒有真的解決。沒解決的、修法引出新問題的，
   都寫進下面前四段裡對應的那一段，並算進必改：
   - <專案根>/.dkbo/tasks/2026-12-27-staff/state/reviewer-p1.report.md

## 全域約束（全文）
- bash 3.2 相容寫法、shellcheck 全過；錯誤訊息與文件用平實短中文。
- herdr 模式一字不變：既有 bats 不得改斷言（只准因新增鍵／檔而補 fixture），既有輸出、process 行、herdr 呼叫都相同。
- 測試不受跑的地方影響：`tests/helpers.bash` 先清掉 `CLAUDECODE`、`CLAUDE_CODE_*`。
- 不改 `dk-queue`、`dk-boss`、`dk-pending`、`dk-ship`、`dk-chore*`、`dk-watch`、權限與 `.claude/settings.json`。
- 新增檔與紀錄不放 email、session 連結、環境編號、家目錄路徑。
- 名詞：設定鍵 `DK_STAFF`（settings.env，`herdr`｜`subagent`，缺＝`herdr`，其他值報錯）；任務凍結值 `DK_TASK_STAFF`（.task.env，缺或空＝`herdr`；讀之前先清掉繼承值，不吃環境變數）；席位＝這個領導的綁定鍵。
- 子代理的事實以官方文件（sub-agents、env-vars、hooks，2026-12-27 查）與本任務實測為準：可再開子代理（預設 3 層，`CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH=1` 關掉）；完成後用 SendMessage 帶 agentId 續傳、保留它自己的上下文；背景子代理的權限詢問會跳到主 session；子代理沿用主 session 的權限模式；自動壓縮不影響子代理紀錄；`/clear` 會換 session id（文件）；重開同一 session（`--resume`）還能續傳、換了 session 就回 `No transcript found`（實測），所以換 session 後要從 state 重派；子代理的 Bash 拿到跟領導一樣的 `CLAUDE_CODE_SESSION_ID`、`CLAUDECODE=1`，每次 Bash 前綴變數不留存（實測）；紀錄檔在 `~/.claude/projects/*/<session>/subagents/agent-<id>.jsonl`，每則回應有 `.message.model` 與 `.effort`（實測）；Agent 的 `model` 只收別名，`effort` 參數要 Claude Code 2.1.292 以上；`CLAUDE_CODE_EFFORT_LEVEL` 蓋過 effort 參數，`CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` 蓋過 model 參數。

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 <專案根>/.dkbo/tasks/2026-12-27-staff/state/reviewer-p1.r2.report.md，格式固定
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
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 <專案根>/.dkbo/tasks/2026-12-27-staff/state/reviewer-p1.r2.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r2: <可以開工|要改 N 處>，見 report"

## 改了什麼（diff）
``````diff
--- brief（第 1 輪）
+++ brief（現在）
@@ -11,6 +11,7 @@
 ## 全域約束
 - bash 3.2 相容寫法、shellcheck 全過；錯誤訊息與文件用平實短中文。
 - herdr 模式一字不變：既有 bats 不得改斷言（只准因新增鍵／檔而補 fixture），既有輸出、process 行、herdr 呼叫都相同。
+- 測試不受跑的地方影響：`tests/helpers.bash` 先清掉 `CLAUDECODE`、`CLAUDE_CODE_*`。
 - 不改 `dk-queue`、`dk-boss`、`dk-pending`、`dk-ship`、`dk-chore*`、`dk-watch`、權限與 `.claude/settings.json`。
 - 新增檔與紀錄不放 email、session 連結、環境編號、家目錄路徑。
 - 名詞：設定鍵 `DK_STAFF`（settings.env，`herdr`｜`subagent`，缺＝`herdr`，其他值報錯）；任務凍結值 `DK_TASK_STAFF`（.task.env，缺或空＝`herdr`；讀之前先清掉繼承值，不吃環境變數）；席位＝這個領導的綁定鍵。
@@ -21,13 +22,13 @@
 - [ ] AC2 佇列裡的任務（`dk_queue_dir` 在）一律 herdr：設定預設是 subagent 時照開 herdr、在 stderr 與 process 說明；明給 `--staff subagent` 就擋下（檢查：59_staff.bats 三種情況）
 - [ ] AC3 子代理模式下 `dk-task-new`（含 `--gate1`）、`dk-brief-review`（含 `--recheck`）、`dk-leader <short> --run`、`dk-wave-open`、`dk-spawn`、`dk-msg`、`dk-review`、`dk-wave-close`（含 `--agent`）、`dk-resume`、`dk-task-close`（合併、`--auto`、`--abandon`）在 PATH 沒有 herdr、沒有 HERDR_* 時跑得完（檢查：59_staff.bats 用「一被呼叫就記檔並 exit 97」的假 herdr 跑整個流程，記檔是空的）
 - [ ] AC4 席位：有 `HERDR_PANE_ID` 用它，沒有就用 `cc-$CLAUDE_CODE_SESSION_ID`；`/clear` 換 id 後 `dk-resume <任務>` 重新綁定；不在 Claude Code 裡（`CLAUDECODE` 不是 1）開子代理任務或派工就擋下並說明（檢查：59_staff.bats）
-- [ ] AC5 `dk-spawn` 在子代理模式不開 pane：照舊驗角色、檔位、切片波號、熔斷，寫 `.panes`、state 快照、`spawn` 與 `model` 兩行 process，產生派工單 `dispatch/<成員>.md`（給子代理的完整提示）並在 stderr 印出 Agent 工具要帶的 subagent_type、model、effort、prompt；領導開完用 `dk-spawn --started <員工> <agentId>` 記下 id（檢查：59_staff.bats 驗檔案內容、三檔 model/effort、`--model/--effort` 覆寫、`--resume`、`--handoff`）
-- [ ] AC6 kind 不是 claude 就擋：`dk-spawn` 命中 codex／agy 的角色 exit 非 0、什麼都不寫，訊息講出角色、kind 與兩條出路（明寫 `--kind claude` 或用 herdr 模式開任務）；`dk-review`、`dk-brief-review` 的名單含非 claude 時整批不派；`dk-brief-check` 在計畫階段就報：審查名單 FAIL、角色 kind WARN（檢查：59_staff.bats 每種一條）
-- [ ] AC7 `dk-msg` 在子代理模式：員工用 `--as <員工>` 表明身分（不在 `.panes` 就擋；reviewer 只能對 leader）；送 leader 的只落盤；領導送員工的照舊落盤並重設指派、印出要用 SendMessage 送的 agentId 與全文；員工互送的只落盤並提示由領導轉；dev 的 `[DONE]` 檢查不變，本波 dev（待命除外）都交齊時記 `dev-done wave N`（檢查：59_staff.bats；`dk-timeline` 印得出 dev 時長）
+- [ ] AC5 `dk-spawn` 在子代理模式不開 pane：照舊驗角色、檔位、切片波號、熔斷，寫 `.panes`、state 快照、`spawn` 與 `model` 兩行 process，產生派工單 `dispatch/<成員>.md`（給子代理的完整提示）並在 stderr 印出 Agent 工具要帶的 subagent_type、model、effort、prompt；領導開完用 `dk-spawn --started <員工> <agentId>` 記下 id。派工單自足：不靠環境變數，寫出 `.dkbo` 的實際路徑、worktree 路徑（先 cd 進去）、切片／state／report 路徑，與可直接貼上的 `DK_TASK_DIR=… <實際路徑>/bin/dk-msg --as <員工> leader "[DONE] …"`，並寫明不跑 dk-whoami、不開子代理、最後回覆三行以內（檢查：60_staff_dispatch.bats 驗檔案內容、三檔 model/effort、`--model/--effort` 覆寫、`--resume`、`--handoff`）
+- [ ] AC6 kind 不是 claude 就擋：`dk-spawn` 命中 codex／agy 的角色 exit 非 0、什麼都不寫，訊息講出角色、kind 與兩條出路（明寫 `--kind claude` 或用 herdr 模式開任務）；`dk-review`、`dk-brief-review` 的名單含非 claude 時整批不派；`dk-brief-check` 在計畫階段就報：波次表審查欄 `kinds:` 含非 claude FAIL；預設名單 `DK_REVIEW_KINDS`（該波用預設時）與角色 kind 只 WARN 並講要帶 `--kinds claude`／`--kind claude`，不擋（檢查：60_staff_dispatch.bats 驗派工那三支、59_staff.bats 驗 brief-check，每種一條）
+- [ ] AC7 `dk-msg` 在子代理模式：員工用 `--as <員工>` 表明身分（不在 `.panes` 就擋；reviewer 只能對 leader）；沒帶 `--as` 就是領導，送 leader 一律擋下並提示帶 `--as`；`--as` 在 herdr 任務擋下；送 leader 的只落盤；領導送員工的照舊落盤並重設指派、印出要用 SendMessage 送的 agentId 與全文；員工互送的只落盤並提示由領導轉（qa 送 dev 的 `[BUG]` 在 qa 落盤那一步記 `rework … qa`，領導轉送不再記）；dev 的 `[DONE]` 檢查不變，本波 dev（待命除外）都交齊時記 `dev-done wave N`（檢查：60_staff_dispatch.bats；`dk-timeline` 印得出 dev 時長）
 - [ ] AC8 `dk-leader <short> --run` 在子代理模式切 worktree、跑依賴鉤子、寫 `.repos` 與 `.task.env`、記 materialize 與 handoff，不開 tab、不換領導；重跑冪等、失敗會還原（檢查：59_staff.bats）
-- [ ] AC9 環境變數會蓋掉指定的 model／effort 時（全域約束所列兩個），`dk-spawn` 警告並記 process；`--started` 讀得到子代理紀錄就把實際值記成 `model-actual <員工> <model>/<effort>`，讀不到就記 `model-actual <員工> unknown`（檢查：59_staff.bats 用假的紀錄檔）
+- [ ] AC9 環境變數會蓋掉指定的 model／effort 時（全域約束所列兩個），`dk-spawn` 警告並記 process；`--started` 讀得到子代理紀錄就把實際值記成 `model-actual <員工> <model>/<effort>`，讀不到先不記，`dk-wave-close`（含 `--agent`）補讀一次、仍讀不到才記 `model-actual <員工> unknown`（檢查：60_staff_dispatch.bats 用假的紀錄檔）
 - [ ] AC10 不做 herdr 才有的事並說明：子代理模式不起守望（沒有自動 BLOCKED／TIMEOUT／LIMIT）、`dk-guard` 不會自動掛上、不能用 codex／agy、佇列／BOSS／雜務仍要 herdr（檢查：文件有寫；59_staff.bats 驗沒有守望行程與 pid）
-- [ ] AC11 README.md、README.en.md、.dkbo/README.md、LEADER.md、PROTOCOL.md、plan／run／init 三篇 skill、settings.env 註解、changes 小檔寫清楚怎麼選、差別、限制（含 AC10 與需求 5 的四個問題，各附官方文件連結或「實測」）（檢查：25_docs_staff.bats 逐檔驗關鍵字）
+- [ ] AC11 README.md、README.en.md、.dkbo/README.md、LEADER.md、PROTOCOL.md、CLOUD.md、plan／run／init 三篇 skill、settings.env 註解、changes 小檔寫清楚怎麼選、差別、限制（含 AC10、舊版 Claude Code 不照 effort、換 session 後要 `dk-spawn --resume` 重派不能續傳，與需求 5 的四個問題，各附官方文件連結或「實測」）（檢查：25_docs_staff.bats 逐檔驗關鍵字）
 - [ ] AC12 在暫存專案用真的 `claude -p` 當領導、以子代理模式跑完一個小任務：計畫審查、派 dev、波審查、結波、合併都成功，附 process.md 摘錄（檢查：qa 的 report 有指令、結果與模型紀錄；沒跑成要寫明卡在哪）
 - [ ] AC13 整套 bats 與 shellcheck 全綠（檢查：`tests/run.sh` 四份並行與 CI 的 shellcheck 檔案集合）
 
@@ -42,9 +43,10 @@
 ## 共用契約
 | 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
 |---|---|---|---|---|
-| 模式與席位函式 | backend-core | backend-dispatch | `lib/staff.sh` 由 common.sh source：`dk_staff_sub`（已 dk_task_env 後，子代理任務回 0）；`dk_seat`（印席位；都沒有印 none）；`dk_require_host`（在 dk_task_dir 可解析且該任務是 subagent 時檢查 CLAUDECODE=1，否則就是 dk_require_herdr 原行為）；`dk_staff_kind_check <kind> <誰>`（非 claude 就 dk_die，訊息照 AC6）；`dk_staff_dev_done <任務目錄> <波>`（本波 dev 都交齊回 0） | 動它要先 ESCALATE |
-| .panes 列（子代理） | backend-dispatch | backend-core | `<員工> sub:<agentId 或 -> <epoch> <group> 1 <slot>`，六欄同 herdr | 動它要先 ESCALATE |
+| 模式與席位函式 | backend-core | backend-dispatch | `lib/staff.sh` 由 common.sh source：`dk_staff_sub`（已 dk_task_env 後，子代理任務回 0）；`dk_seat`（印席位；都沒有印 none）；`dk_require_host <模式>`（參數 `subagent` 時檢查 CLAUDECODE=1，其他就是 dk_require_herdr 原行為）；`dk_task_staff [任務目錄]`（印該任務凍結的模式，不 source 它的 .task.env；省略目錄時用 dk_task_dir，解析不到印 herdr）。呼叫端先決定是哪個任務再問模式：開新任務看旗標與設定、`--gate1`／`--run`／`dk-resume <任務>` 看指名的任務、其餘看綁定的任務，不看席位上綁的別的任務；`dk_staff_kind_check <kind> <誰>`（非 claude 就 dk_die，訊息照 AC6）；`dk_staff_dev_done <任務目錄> <波>`（本波波次表上的 dev（待命除外）都在 `.panes`、state 是 done、且 cksum 跟 `.blocked/<員工>.spawn` 快照不同才回 0；上一波留下的 done 不算） | 動它要先 ESCALATE |
+| .panes 列（子代理） | backend-dispatch | backend-core | `<員工> sub:<agentId 或 -> <epoch> <group> <tab> <slot>`，六欄同 herdr；tab 固定 1，角色檔 `worktree: false`（pm）記 `0 0`，不擋 `dk-wave-open` | 動它要先 ESCALATE |
 | 派工介面 | backend-dispatch | backend-docs, qa | `dk-spawn …` → 派工單 `dispatch/<成員>.md`；`dk-spawn --started <員工> <agentId>`；`dk-msg --as <員工> <對象> "[TYPE] …"` | 動它要先 ESCALATE |
+| 波 1 先後 | backend-core | backend-dispatch | core 第一步先交 `lib/staff.sh` 與 common.sh 的接線（先寫好再做其他的）；dispatch 沒等到就先照簽名寫，不等；AC3 整條流程的 bats 由 core 在 dispatch 的 state 是 done 之後才跑通 | 動它要先 ESCALATE |
 
 ## 波次表
 | 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
``````
