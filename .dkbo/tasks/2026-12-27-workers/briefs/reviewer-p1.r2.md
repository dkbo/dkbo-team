# 派員工方式二選一：多窗格或子代理 — 計畫審查第 2 輪（只複查改過的地方）
第 1 輪你提了意見，領導已照那些意見改過 brief。這一輪**只複查改過的地方**，不必整份重讀。
你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、不派工、不寫程式。
意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（依序）
1. 讀最下面的 diff：第 1 輪你讀的那一份 brief → 現在的 brief。
2. 到現在的 brief /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/brief.md 讀改過的段落，以及**引用到**改過內容的段落（驗收標準、檔案所有權、
   共用契約、波次表常互相引用）：改了一處，別處有沒有跟著對不上？
   要對照人的原話時看需求原文 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/request.md。
3. 讀第 1 輪的報告，**逐條核對**每一條必改有沒有真的解決。沒解決的、修法引出新問題的，
   都寫進下面前四段裡對應的那一段，並算進必改：
   - /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/state/reviewer-p1.report.md

## 全域約束（全文）
- 純 bash（同現有寫法），過 shellcheck；不新增依賴；程式註解與訊息用繁體中文、簡短。
- 多窗格模式：任務沒有 `DK_TASK_WORKERS` 或值是 `panes` 時，輸出、process.md、herdr 呼叫次序都與現在相同；既有測試不得改斷言來遷就（只有 settings／task.env 範本多一鍵造成的逐字比對可以改）。
- 子代理模式一律不呼叫 herdr：PATH 裡沒有 herdr、沒有任何 `HERDR_*` 變數也要能跑完。
- 公開 repo：不寫 email、session 連結、環境編號、本機帳號路徑。
- 不 push、不 commit（結波由 dk-wave-close 提交）、不看遠端分支或 PR；參考只看這個 worktree 與需求原文。
- 不改：dk-boss、dk-queue、dk-verify、dk-chore、dk-chore-close、dk-ship、dk-ws、VERSION、CHANGELOG.md、.github/。
- 文件寫的子代理能力只能來自 request.md 的「官方文件事實」段或本任務實測，沒實測的寫「未驗證」。

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

流程級別（brief 標頭的 `級別：`）這份標的是 `大`：預計會改到 `dk-tier` 的危險類別（/home/user/dkbo-team/.dkbo/lib/tier.sh）或 `settings.env` 的 `DK_RISK_PATHS`、牽涉時序、安全閘、合併或範圍大，卻標 `中` 算必改，標 `中（人指定）` 只寫進 Minor 提醒風險；檢查方法寫不出過或不過的分界也算必改。

## 報告寫到 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/state/reviewer-p1.r2.report.md，格式固定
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
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/user/dkbo-team/.dkbo/tasks/2026-12-27-workers/state/reviewer-p1.r2.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r2: <可以開工|要改 N 處>，見 report"

## 改了什麼（diff）
``````diff
--- brief（第 1 輪）
+++ brief（現在）
@@ -28,22 +28,24 @@
 - [ ] AC5 沒有 herdr（PATH 找不到、無 `HERDR_*`）時，子代理任務可依序完成：dk-task-new → dk-brief-check → dk-brief-review → verdict → `dk-wave-close --agent` → `--gate1` → `dk-leader <short> --run` → dk-wave-open → dk-spawn → dk-msg → dk-review-pack → dk-review → dk-wave-close → `dk-review --task` → dk-task-close 合併成功（檢查：一條端到端 bats，由測試扮演員工寫 state／report）
 - [ ] AC6 領導的綁定：沒有 `HERDR_PANE_ID` 時用 `CLAUDE_CODE_SESSION_ID`（`.sessions/cc-<id>`）；兩者都沒有就說明原因並 exit 非 0。`/clear` 換了 session id 之後 `dk-resume <短名>` 重新綁定（檢查：bats 換 id 後 dk-resume 帶短名成功、之後不帶也成功）
 - [ ] AC7 `dk-leader <short> --run` 在子代理模式只切 worktree、寫 `.repos`、`.task.env`、跑依賴鉤子；不開 tab、不起執行領導，印「這個 session 就是執行領導，繼續照 run 篇做」；重跑冪等；失敗還原（檢查：bats）
-- [ ] AC8 `dk-spawn` 在子代理模式：角色、檔位、`--model/--effort/--tier/--resume/--handoff/--isolated/--report` 的驗證與紀錄（`spawn …`、`model …`、ruling）跟多窗格相同；寫出 `.workers/<agent>.prompt.md` 與包裝腳本，印出要領導照抄的 Agent 呼叫（subagent_type、model、effort、description、prompt、背景）；領導派出後 `dk-spawn --bind <agent> <agent id>` 記下 id（檢查：bats 逐項比對輸出與 process.md）
-- [ ] AC9 只支援 claude：角色檔 kind、`--kind`、`DK_REVIEW_KINDS`、brief 審查欄 `kinds:` 任一解析成非 claude 時，`dk-spawn`／`dk-review`／`dk-brief-review` 擋下（exit 非 0、不記 spawned、訊息點名是哪個 kind、來自哪裡、怎麼改），`dk-brief-check` 在計畫階段就 FAIL；絕不自動換成 claude（檢查：bats 每個來源各一條）
-- [ ] AC10 `dk-msg` 在子代理模式：員工→領導只落盤 `messages.log`、exit 0（dev `[DONE]` 的 state 檢查照舊）；本波 dev 全員 done 時記 `dev-done wave N`（同一次交付只記一次，返工再交再記）；領導→員工落盤並印出 `SendMessage(to="<id>", …)` 要領導照送，沒綁 id 就 exit 非 0 並說怎麼辦；員工→員工（含 qa 的 `[BUG]`）落盤並排進待轉清單，`dk-msg --relay` 印出要領導轉送的 SendMessage 並清空清單；`[BUG]` 自動記 rework 照舊；隔離規則照舊（檢查：bats）
-- [ ] AC11 `dk-wave-close`（含 `--agent`）、`dk-task-close`、`dk-resume`、`dk-watch` 在子代理模式不碰 herdr：各道閘照舊；`dk-watch --ensure` 不起行程、印一行說明；`dk-resume` 列出每位員工的 agent id、state、待轉訊息數與「id 續傳不了就 `dk-spawn … --resume`」的做法；結案清掉 `.workers`（檢查：bats）
-- [ ] AC12 員工身分與防護：`install.sh` 冪等地裝一份 `.claude/agents/dkbo-worker.md`（`disallowedTools: Agent`、PreToolUse 接 `dk-guard`）；同名檔不是 dkbo 產生的就不動並警告；`dk-spawn` 找不到這份定義時改印 `general-purpose` 並警告少了哪兩層防護（檢查：bats）
+- [ ] AC8 `dk-spawn` 在子代理模式：角色、檔位、`--model/--effort/--tier/--resume/--handoff/--isolated/--report` 的驗證與紀錄（`spawn …`、`model …`、ruling）跟多窗格相同；寫出 `.workers/<agent>.prompt.md` 與包裝腳本，印出要領導照抄的 Agent 呼叫（subagent_type、model、effort、description、prompt、背景）；model 不是 Agent 收的別名（opus、sonnet、haiku、fable）時 exit 非 0、列出可用別名、不記 `spawn`／`model`；重派（`--resume`／`--handoff`）時舊員工綁過 id 就先印要領導照做的 `TaskStop(task_id="<舊 id>")`；環境有 `CLAUDE_CODE_EFFORT_LEVEL` 就警告它會蓋過 effort；領導派出後 `dk-spawn --bind <agent> <agent id>` 記下 id（檢查：bats 逐項比對輸出與 process.md）
+- [ ] AC9 只支援 claude：角色檔 kind、`--kind`、`DK_REVIEW_KINDS`、brief 審查欄 `kinds:` 任一解析成非 claude 時，`dk-spawn`／`dk-review`／`dk-brief-review` 擋下（exit 非 0、不記 spawned、訊息點名是哪個 kind、來自哪裡、怎麼改），`dk-brief-check` 在計畫階段就 FAIL；絕不自動換成 claude；`dk-task-new` 建子代理任務時 `DK_LEADER_KIND` 不是 claude 也擋（檢查：bats 每個來源各一條）
+- [ ] AC10 `dk-msg` 在子代理模式：員工→領導只落盤 `messages.log`、exit 0（dev `[DONE]` 的 state 檢查照舊）；本波 dev 全員 done 時記 `dev-done wave N`（同一次交付只記一次，返工再交再記）；領導→員工落盤並印出 `SendMessage(to="<id>", …)` 要領導照送，沒綁 id 就 exit 非 0 並說怎麼辦；員工→員工（含 qa 的 `[BUG]`）落盤並排進待轉清單，`dk-msg --relay` 印出要領導轉送的 SendMessage 並移出清單（收件人沒綁 id 的留在清單並說明；漏送可從 messages.log 找回）；`[BUG]` 自動記 rework 照舊；隔離規則照舊（檢查：bats）
+- [ ] AC11 `dk-wave-close`（含 `--agent`）、`dk-task-close`、`dk-resume`、`dk-watch` 在子代理模式不碰 herdr：各道閘照舊；`dk-wave-close --agent` 對 state 不是 done 且綁過 id 的員工印 `TaskStop(…)` 要領導照做；`dk-watch --ensure` 不起行程、印一行說明；`dk-resume` 列出每位員工的 agent id、state、待轉訊息數與「id 續傳不了就 `dk-spawn … --resume`」的做法；結案清掉 `.workers`（檢查：bats）
+- [ ] AC12 員工身分與防護：`install.sh` 冪等地裝一份 `.claude/agents/dkbo-worker.md`（`disallowedTools: Agent`、PreToolUse 接 `dk-guard`）；同名檔不是 dkbo 產生的就不動並警告；`dk-spawn` 找不到這份定義時改印 `general-purpose` 並警告少了哪兩層防護。沒有任何 `DK_*` 環境變數時 `dk-guard` 從自己的路徑找到 settings.env，`DK_GUARD_DENY_RE` 照擋（既有「失敗放行」的情況不變）。`install.sh` 冪等地把 `.dkbo/tasks/*/.workers/` 加進 `.gitignore`，`dk-spawn` 另在 `.workers/` 放內容為 `*` 的 `.gitignore`（檢查：bats 含 `git check-ignore`、`env -i` 跑 guard）
 - [ ] AC13 員工誤改主樹的偵測：`dk-wave-open` 記下主樹 `.dkbo/tasks`、`.dkbo/decisions.md`、`.worktrees` 以外的 git 狀態與內容摘要，`dk-wave-close` 比到變了就印檔名警告並記 `main-tree-changed N: …`，不擋（檢查：bats）
-- [ ] AC14 文件：README.md、README.en.md、.dkbo/README.md、plan／run／brain／init 篇、LEADER.md、PROTOCOL.md、CLOUD.md 寫清楚怎麼選、差別對照表、限制（守望與逾時沒有、撞額度怎麼辦、權限詢問、巢狀、續傳、/clear 後接回、實際 effort 無法由 dkbo 核對、只支援 claude、雜務／佇列／BOSS 仍要 herdr 及原因）；`changes/2026-12-27-workers.md` 照格式（檢查：25_docs_workers.bats 斷言關鍵句）
-- [ ] AC15 實測：qa 在暫存專案全新安裝這個 worktree 的 `.dkbo/`，在一個真的互動式 claude（opus/low）裡當領導，用子代理模式跑完一個小任務到 dk-task-close 合併，report 附 process.md 與實際子代理對話檔裡的 model；並實測四件事：子代理能不能再開子代理、SendMessage 續傳、/clear 後舊 agent id 能不能續傳、權限詢問（測不了就寫原因）（檢查：qa report 有證據；沒跑成要明說）
+- [ ] AC14 文件：README.md、README.en.md、.dkbo/README.md、plan／run／brain／init 篇、LEADER.md、PROTOCOL.md、CLOUD.md 寫清楚怎麼選、差別對照表、限制（守望與逾時沒有、撞額度怎麼辦、權限詢問、巢狀、續傳、/clear 後接回、實際 effort 無法由 dkbo 核對、CLAUDE_CODE_EFFORT_LEVEL 會蓋過、Agent effort 參數要 2.1.292 以上、`.claude/agents/` 剛建立時要重開 session、資料夾未信任時 hook 略過、子代理的擋下紀錄不進 guard.log、只支援 claude、雜務／佇列／BOSS 仍要 herdr 及原因）；`changes/2026-12-27-workers.md` 照格式（檢查：25_docs_workers.bats 斷言關鍵句）
+- [ ] AC15 實測：qa 在暫存專案全新安裝這個 worktree 的 `.dkbo/`，在一個真的互動式 claude（opus/low）裡當領導，用子代理模式跑完一個小任務到 dk-task-close 合併，report 附 process.md 與實際子代理對話檔裡的 model；通過的證據：process.md 有 task-close 合併行、每個子代理對話檔的 model 與 process.md 的 `model` 行一致。並實測：子代理能不能再開子代理（一般與 dkbo-worker 各一）、完成後 SendMessage 續傳、對還在跑的子代理 SendMessage、TaskStop 後能不能續傳、/clear 後 `CLAUDE_CODE_SESSION_ID` 會不會變與舊 agent id 能不能續傳、權限詢問（測不了就寫原因）（檢查：qa report 有證據；沒跑成要明說）。領導授權 qa 為此在自己的 herdr 另開一個 tab、在暫存專案（自己 scratchpad 下）起這一個互動式 claude（`--model opus --effort low --permission-mode auto`），它派的子代理也一律 opus/low；信任詢問在該 tab 按 Enter 接受；做完只關自己開的 tab。這是 PROTOCOL「不得啟動其他 agent」的唯一例外
+
+- [ ] AC16 多窗格行為不變：整套 `tests/unit/*.bats` 在起點 04a619a 的乾淨副本與本分支各跑一次，本分支沒有起點沒有的紅（檢查：波 1 結波前領導核對一次；波 2 qa report 附兩邊紅測試清單與差集）
 
 ## 檔案所有權
 | 成員 | 可改 | 只讀 | 獨佔資源 |
 |---|---|---|---|
-| backend-core | .dkbo/lib/common.sh, .dkbo/lib/workers.sh, .dkbo/lib/title.sh, .dkbo/bin/dk-task-new, .dkbo/bin/dk-leader, .dkbo/bin/dk-resume, .dkbo/bin/dk-task-close, .dkbo/bin/dk-brief-check, .dkbo/bin/dk-watch, .dkbo/bin/dk-status, .dkbo/settings.env, .dkbo/install.sh, .dkbo/templates/**, tests/helpers.bash, tests/unit/01_common.bats, tests/unit/05_task_new.bats, tests/unit/09_watch.bats, tests/unit/10_resume.bats, tests/unit/12_task_close.bats, tests/unit/13_leader.bats, tests/unit/14_install.bats, tests/unit/16_brief_check.bats, tests/unit/52_settings_local.bats, tests/unit/59_workers_core.bats | .dkbo/** | — |
-| backend-disp | .dkbo/lib/review.sh, .dkbo/lib/prompt.sh, .dkbo/lib/kinds.sh, .dkbo/bin/dk-spawn, .dkbo/bin/dk-msg, .dkbo/bin/dk-wave-open, .dkbo/bin/dk-wave-close, .dkbo/bin/dk-review, .dkbo/bin/dk-brief-review, .dkbo/bin/dk-metrics, .dkbo/hooks/dk-guard, tests/unit/06_msg.bats, tests/unit/07_spawn.bats, tests/unit/08_wave_close.bats, tests/unit/18_wave_open.bats, tests/unit/20_review.bats, tests/unit/28_brief_review.bats, tests/unit/40_guard.bats, tests/unit/60_workers_disp.bats, tests/unit/61_workers_e2e.bats | .dkbo/** | — |
+| backend-core | .dkbo/lib/common.sh, .dkbo/lib/workers.sh, .dkbo/lib/title.sh, .dkbo/bin/dk-task-new, .dkbo/bin/dk-leader, .dkbo/bin/dk-resume, .dkbo/bin/dk-task-close, .dkbo/bin/dk-brief-check, .dkbo/bin/dk-watch, .dkbo/settings.env, .dkbo/install.sh, .gitignore, .dkbo/templates/**, tests/helpers.bash, tests/unit/01_common.bats, tests/unit/05_task_new.bats, tests/unit/09_watch.bats, tests/unit/10_resume.bats, tests/unit/12_task_close.bats, tests/unit/13_leader.bats, tests/unit/14_install.bats, tests/unit/16_brief_check.bats, tests/unit/52_settings_local.bats, tests/unit/59_workers_core.bats | .dkbo/** | — |
+| backend-disp | .dkbo/lib/review.sh, .dkbo/lib/prompt.sh, .dkbo/lib/kinds.sh, .dkbo/bin/dk-spawn, .dkbo/bin/dk-msg, .dkbo/bin/dk-wave-open, .dkbo/bin/dk-wave-close, .dkbo/bin/dk-review, .dkbo/bin/dk-brief-review, .dkbo/hooks/dk-guard, tests/unit/06_msg.bats, tests/unit/07_spawn.bats, tests/unit/08_wave_close.bats, tests/unit/18_wave_open.bats, tests/unit/20_review.bats, tests/unit/28_brief_review.bats, tests/unit/40_guard.bats, tests/unit/60_workers_disp.bats, tests/unit/61_workers_e2e.bats | .dkbo/** | — |
 | backend-doc | README.md, README.en.md, .dkbo/README.md, .dkbo/LEADER.md, .dkbo/PROTOCOL.md, .dkbo/CLOUD.md, .dkbo/PROJECT.md, .dkbo/ENTRY.md, .dkbo/skills/**, changes/**, tests/unit/25_docs_workers.bats | .dkbo/** | — |
-| qa | — | .dkbo/** | — |
+| qa | — | .dkbo/** | herdr-claude |
 
 ## 共用契約
 | 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
@@ -58,7 +60,9 @@
 ## 波次表
 | 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
 |---|---|---|---|---|---|---|
-| 1 | 實作 | backend-core | 先把 lib/workers.sh 定稿並通知 backend-disp；AC1–AC4、AC6、AC7、AC11（task-close、resume、watch）、AC12 的安裝、AC9 的 dk-brief-check | L | 自己的測試與所有權內既有測試過 | 預設 |
-| 1 | 實作 | backend-disp | AC5 端到端測試、AC8、AC9（派工與審查）、AC10、AC11 的 wave-close、AC12 的 dk-spawn 部分、AC13 | L | 自己的測試與所有權內既有測試過 | |
-| 2 | 實作 | backend-doc | AC14；行為以波 1 的程式為準，實測結果等 qa 回報後補進限制段 | M | 25_docs_workers 與既有 25_docs_*、04_docs 過 | 預設 |
-| 2 | 驗收 | qa | 逐條驗 AC1–AC15，AC15 的實跑與四項實測；四項實測可先做，結果 dk-msg 給 backend-doc | L | 每條 AC 有證據 | |
+| 1 | 實作 | backend-core | 先把 lib/workers.sh 定稿並通知 backend-disp；AC1–AC4、AC6、AC7、AC11（task-close、resume、watch）、AC12 的安裝與 .gitignore、AC9 的 dk-brief-check | L | 自己的測試與所有權內既有測試過 | 預設 |
+| 1 | 實作 | backend-disp | AC8、AC9（派工與審查）、AC10、AC11 的 wave-close、AC12 的 dk-spawn 與 dk-guard、AC13（不寫 AC5 端到端，留給波 2） | L | 自己的測試與所有權內既有測試過 | |
+| 2 | 實作 | backend-disp | AC5 的 61_workers_e2e.bats；跑出的 bug 屬自己的檔就修，屬 backend-core 的檔就 dk-msg 它；另修 qa 回報的 BUG | M | e2e 過 | 預設 |
+| 2 | 待命 | backend-core | 只修 qa 或 backend-disp 回報的 BUG | M | 回報的都修完 | |
+| 2 | 實作 | backend-doc | AC14；行為以波 1 的程式為準，實測結果等 qa 回報後補進限制段 | M | 25_docs_workers 與既有 25_docs_*、04_docs 過 | |
+| 2 | 驗收 | qa | 逐條驗 AC1–AC16，AC15 的實跑與四項實測；四項實測可先做，結果 dk-msg 給 backend-doc | L | 每條 AC 有證據 | |
``````
