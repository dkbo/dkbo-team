# 員工可選子代理
來源：總管派的比較題（照流程子代理組）   需求原文：request.md
分支：dk/subworkers   worktree：（交棒時建立）
結案方式：等人   （做完不合併、不開 PR，只推自己的分支）
級別：大

## 目標（≤3 行）
任務可選員工方式：`panes`（herdr 多窗格，預設，行為一字不變）或 `subagents`（領導用 Claude Code 內建子代理當員工與審查員）。
子代理模式走完整套流程與紀錄，單一任務從開任務到結案一次都不呼叫 herdr（例外：走 PR 交付的 `dk-ship` 桌面通知，不改、寫進限制）。

## 全域約束
- 多窗格模式的行為、輸出、紀錄格式不變：既有 bats 一個字都不改就要全過；真的非改不可就 ESCALATE。既有測試有文件行數上限（run 篇 60 行、plan 篇 25 行、LEADER 30 行），放不下的細節寫進新檔 `.dkbo/SUBAGENTS.md`、篇裡只指路。
- 新測試自己清掉或設定 `CLAUDE_CODE_SESSION_ID`、`CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、`CLAUDE_CODE_EFFORT_LEVEL`、`HERDR_*`，不靠跑的人的環境。
- 純 bash 3.2 相容、不加依賴；shellcheck 乾淨（指令見 `.dkbo/PROJECT.md`）；註解與訊息用繁體中文，只寫必要的。
- 不改 `.dkbo/bin/dk-queue`、`.dkbo/bin/dk-boss`、`.dkbo/lib/boss-seat.sh`、`.dkbo/bin/dk-chore*`、`.dkbo/VERSION`、`CHANGELOG.md`、`.github/`。
- 任何會被 commit 的檔不得有 email、session id 或連結、環境編號、家目錄絕對路徑。
- 測試一律用 `tests/helpers.bash` 的暫存專案，不碰真的 repo、herdr、claude。
- 子代理能力的敘述只准照「查證結果」一節寫，不照記憶。

## 查證結果（領導查官方文件 code.claude.com/docs/en/sub-agents 與實測，2026-12-27，Claude Code 2.1.358）
- 再開子代理：文件說預設可往下三層（`CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH`，設 1 關閉）；實測本環境的 general-purpose 子代理沒有 Agent 工具。dkbo 一律禁止員工再開（PROTOCOL 既有規則）。
- 續傳訊：領導用 SendMessage 指名 agentId，做完的子代理會帶著完整歷史續跑（實測過：記得先前的暗號）。每次 Agent 呼叫都是新的一位。用名字當收件人要 Agent 工具有 `name` 參數（agent teams），不能依賴，所以一律記 agentId。
- 子代理預設在背景跑，做完領導會收到通知；子代理沒有 AskUserQuestion。
- 權限：沿用領導 session 的權限模式；背景子代理要授權時，詢問出現在領導的 session 並註明是誰問的，按 Esc 只拒絕那一次。
- 模型：Agent 呼叫的 `model` 參數優先於定義檔與 `CLAUDE_CODE_SUBAGENT_MODEL`；但設了 `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` 就全部被蓋掉。effort：呼叫時的 `effort` 參數要 2.1.292 以上，且 `CLAUDE_CODE_EFFORT_LEVEL` 環境變數優先於它。
- 環境：子代理的 Bash 沿用領導行程的環境變數（實測），沒有自己的 `DK_*`；`cd` 與 `export` 不跨 Bash 呼叫保留（文件＋實測）。
- 清上下文：逐字紀錄存在該 session 底下（`subagents/agent-<id>.jsonl`），壓縮不影響；重啟後 resume 同一個 session 可用 agentId 續。`/clear` 之後是新的 session，文件沒有保證續得到舊的子代理，所以設計成靠檔案接回：`dk-resume <短名>` 重新綁定，session 不同的成員一律 `dk-spawn --resume` 重派。

## 驗收標準
- [ ] AC1 `settings.env` 新鍵 `DK_WORKERS`（`panes`｜`subagents`；沒有這個鍵＝`panes`；其他值 `dk-task-new` 死掉並列出合法值）；`.dkbo/settings.env` 與 `templates/seed/settings.seed.env` 都有 `DK_WORKERS="panes"` 加註解；`settings.local.env` 不收這個鍵（檢查：59_workers_task.bats 逐項）
- [ ] AC2 `dk-task-new <short> "<名>" --workers panes|subagents` 蓋過專案設定；結果凍結在 `.task.env` 的 `DK_TASK_WORKERS`，process 記 `workers <值>`；之後改 settings.env、或環境變數帶同名鍵，都不影響這個任務；沒有這個鍵的舊任務當 `panes`；沒有任何指令能改已建立任務的值，`--workers` 與 `--gate1` 並用死掉（檢查：59 逐項）
- [ ] AC3 佇列任務（含 BOSS 派的）一律 `panes`：專案設定是 `subagents` 時照走窗格並在 stderr 與 process 說明原因；明寫 `--workers subagents` 死掉（檢查：59）
- [ ] AC4 只支援 Claude，擋下不代換：子代理模式下 (a) `dk-task-new` 在 `DK_LEADER_KIND` 不是 claude 時死掉；`DK_REVIEW_KINDS` 或角色檔有非 claude 時逐一 WARN；(b) `dk-brief-check`：審查欄 `kinds:` 含非 claude → FAIL；波次表成員的角色 kind 非 claude → WARN「派工時要帶 `--kind claude`」；(c) `dk-spawn` 對非 claude（角色檔或 `--kind`）死掉，訊息含角色、kind、兩條出路（改 `--kind claude`；用多窗格重開任務）；(d) `dk-review`／`dk-brief-review` 的 kind 名單含非 claude 就整次死掉、一位都不派，並提示 `--kinds claude`；(e) `dk-leader --run` 帶 `--kind`／`--model`／`--effort` 死掉並說明沿用同一個 session（檢查：59 測 a、b、e，60 測 c、d）
- [ ] AC5 不用 herdr：清掉 `HERDR_ENV`／`HERDR_PANE_ID`、PATH 上的 herdr 換成「一被呼叫就記錄並失敗」的替身，測試自設 `CLAUDE_CODE_SESSION_ID`，子代理任務跑完 task-new → brief-review → gate1 → `dk-leader --run` → wave-open → spawn → `[DONE]` → review-pack → review → wave-close → 整枝評議 → task-close（合併與 `--abandon` 各一），全部成功且替身零次被呼叫；`dk-resume`、`dk-pending add`、`dk-status --json`、`dk-metrics`、`dk-timeline` 亦同。領導人在 herdr 裡（有 `HERDR_ENV`、`HERDR_PANE_ID`）選子代理時，同一條合併流程替身也是零次。`install.sh` 找不到 herdr 只警告並繼續，版本過低照舊拒絕（檢查：61_workers_flow.bats；install 在 59）
- [ ] AC6 `dk-spawn` 在子代理模式不開 pane，產出 `briefs/<state 名>.agent.json`（C3 形狀），`model`／`effort` 等於該檔位（含 `--model`／`--effort`／`--handoff` 覆寫）解析出的值；process 照樣有 `spawn …` 與 `model …` 行、格式與多窗格相同，`dk-metrics` 讀得到（檢查：60 逐欄比對、41 不變）
- [ ] AC7 有 `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` 或 `CLAUDE_CODE_EFFORT_LEVEL` 時，`dk-spawn` 警告指定的 model／effort 會被蓋掉，並記 process `model-override …`（檢查：60）
- [ ] AC8 訊息：C4 全部成立，含 dev `[DONE]` 的 state 形狀檢查、全員交件時 process 記 `dev-done wave <N>`、領導送 `[TASK]`／`[BUG]` 時重設交付狀態、`--as` 送給 leader 以外的人 exit 2 且 messages.log 不增加、忘了 `--as` 被拒；兩波同成員時波 2 只有一位交件不記 `dev-done`，全員交了才記一次，重派後再交再記（檢查：60 逐條）
- [ ] AC9 續傳與接回：`dk-spawn --agent-id` 登記；`dk-resume` 對每位成員印「同一個 session → SendMessage 給 <agentId>」或「session 不同／未登記 → `dk-spawn … --resume`」（含原本的 tier/model/effort；reviewer 走關掉再補派）；`dk-spawn --resume` 換掉舊列、提示檔帶續作說明；標記讀不到（`-`）一律當不同；session id 只落在不進版控的 `.sessions/`：合併、`--abandon`、`--auto` 退回三條路之後 `git log --all -p` 找不到測試用的 session id，前兩條之後 `.sessions/` 沒有指向本任務的綁定（含 `/clear` 前舊 session 的）（檢查：59 測 resume、60 測登記與重派、61 測三條路）
- [ ] AC10 結波四道閘（裁定、報告、測試、所有權）在子代理模式照樣擋（檢查：60 或 61 各閘一條紅、一條綠）；`dk-wave-close --agent` 可收掉一位並提醒還在跑就先 TaskStop
- [ ] AC11 文件：README.md、README.en.md、`.dkbo/README.md`、`.dkbo/SUBAGENTS.md`（完整說明）、LEADER、PROTOCOL、ENTRY、plan/run/init 篇寫清楚：怎麼選（設定與 `--workers`）、差別表、限制（只支援 Claude、沒有守望／逾時／額度自動熔斷、沒有 dk-guard、員工不能互傳、每位做完都會叫醒領導、員工不能再開子代理、權限詢問出現在領導的 session、effort 參數要 Claude Code 2.1.292 以上否則記 `effort-unapplied`、模型與 effort 可能被環境變數蓋掉、`/clear` 接回方式、雜務／佇列／BOSS／第二領導仍需 herdr 與原因、`dk-ship` 通知例外）；run 篇寫明：領導在 dev 全員完成後才派 qa、qa 的 BUG 由領導轉並自己記 `rework <波> <成員> qa`（檢查：25_docs_workers.bats 限制逐條只在 SUBAGENTS.md 驗，其他各檔只驗指路句與自己那段的關鍵句）
- [ ] AC12 `changes/2026-12-27-subworkers.md` 符合 changes/README 格式，含 feat、升級說明與測試條數（檢查：42 既有測試＋25_docs_workers）
- [ ] AC13 用子代理模式在暫存專案實跑一個小任務到合併，結果與踩到的問題寫進 report；沒跑成就明說；由領導在波 2 結波前做（子代理開不了子代理）（檢查：report.md「驗證」段有步驟表）
- [ ] AC14 整套 `tests/run.sh` 與起點相比沒有新的紅，shellcheck 零告警（檢查：兩份輸出比對）

## 檔案所有權
（波 3 起，backend-fix 接手波 1、2 已結的檔；原所有權見 briefs/brief.r2.md。）
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-task | .dkbo/lib/common.sh, .dkbo/lib/title.sh, .dkbo/settings.env, .dkbo/templates/seed/settings.seed.env, .dkbo/install.sh, .dkbo/templates/task.env, .dkbo/bin/dk-task-close, .dkbo/bin/dk-watch, .dkbo/bin/dk-status, .dkbo/bin/dk-brief-check, tests/unit/23_leader_kind.bats | .dkbo/lib/brief.sh | — |
| backend-dispatch | .dkbo/bin/dk-spawn, .dkbo/bin/dk-wave-open, .dkbo/bin/dk-wave-close, .dkbo/bin/dk-review | .dkbo/lib/workers.sh | — |
| backend-docs | README.md, README.en.md, .dkbo/README.md, .dkbo/CLOUD.md, .dkbo/ENTRY.md, .dkbo/LEADER.md, .dkbo/PROTOCOL.md, .dkbo/PROJECT.md, .dkbo/skills/**, .dkbo/templates/report-employee.md | .dkbo/bin/** | — |
| qa | tests/unit/61_workers_flow.bats | .dkbo/** | — |
| backend-fix | .dkbo/bin/dk-pending, .dkbo/bin/dk-ship, .dkbo/bin/dk-msg, .dkbo/bin/dk-resume, .dkbo/bin/dk-task-new, .dkbo/bin/dk-leader, .dkbo/bin/dk-brief-review, .dkbo/lib/review.sh, .dkbo/lib/prompt.sh, .dkbo/lib/workers.sh, .dkbo/SUBAGENTS.md, changes/2026-12-27-subworkers.md, tests/unit/25_docs_workers.bats, tests/unit/59_workers_task.bats, tests/unit/60_workers_dispatch.bats | .dkbo/** | — |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| C1 模式判斷 | backend-task | backend-dispatch, qa@波2 | `lib/workers.sh`（由 common.sh 尾端 source，每支腳本都有）：`dk_workers_of DIR` 印 `panes`\|`subagents`，**只讀** `DIR/.task.env` 檔內的 `DK_TASK_WORKERS=`，不吃環境變數，缺＝panes；`dk_sub_mode [DIR]`（預設 `dk_task_dir`）子代理模式回 0；`dk_require_workers`：先試著找綁定任務，子代理模式直接回 0，否則等同 `dk_require_herdr`。`dk_sub_mode` 沒有綁定任務時安靜回非零；`dk_require_workers` 沒有綁定時照舊走 `dk_require_herdr`。**開工第一件事就先交** workers.sh 與 common.sh 的三處（source、`dk_task_dir` 改用 `dk_bind_key`、`dk_settings` 新鍵），dispatch 在它出現前先照簽名寫測試 | ESCALATE |
| C2 綁定鍵 | backend-task | backend-dispatch | `dk_bind_key`：有 `HERDR_PANE_ID` 用它，否則 `cc-<CLAUDE_CODE_SESSION_ID>`（只收 `[A-Za-z0-9_-]`），兩者都沒有回非零。`dk_task_dir` 與所有讀寫 `.sessions/<鍵>` 的地方改用它；`.sessions/` 不進版控。`dk_session_mark` 印目前 session 標記（`CLAUDE_CODE_SESSION_ID` 或空） | ESCALATE |
| C3 派工單 | backend-dispatch | backend-task, qa@波2, backend-docs@波2 | `briefs/<state 名>.agent.json`：`{"description","subagent_type":"general-purpose","model","effort","run_in_background":true,"prompt"}`，用 jq 產生。`dk-spawn` stdout 第一行 `<agent> sub:-`（呼叫端照舊取第一個字），stderr 告訴領導：用 Agent 工具照這份檔開、開好跑 `dk-spawn --agent-id <agent> <agentId>`；沒有 effort 參數就記 `dk-process "effort-unapplied <agent>: <原因>"`。`.panes` 列維持六欄 `<agent> sub:<agentId或-> <epoch> <group> <1；worktree:false 的角色是 0> 0`。`--agent-id` 把第二欄換成 `sub:<id>` 並寫 `.sessions/sub/<任務目錄名>/<agent>`（一行 `<agentId> <session 標記或->`；`dk-wave-close`（含 `--agent`）與重派時刪掉，結案由 dk-task-close 整個刪）；id 只收 `[A-Za-z0-9_-]+`，agent 不在 .panes 就死 | ESCALATE |
| C4 子代理訊息 | backend-dispatch | backend-task, qa@波2, backend-docs@波2 | 員工：`$DK_ROOT/bin/dk-msg --as <agent> --task <任務目錄> leader "[TYPE] …"`，只寫 messages.log（跑完 state 檢查），不送 herdr；真正叫醒領導的是子代理結束這一輪，所以提示要求最後一則回覆就是那句訊息。`--as` 的 agent 要在 .panes；目標不是 leader → exit 2，說明由領導轉。子代理模式下沒有 `--as` 又寄給 leader → exit 2。領導：`dk-msg <agent> "[TASK] …"` 做既有檢查與 redispatch、寫 log，stdout 印「用 SendMessage 送給 <agentId>：」與整句內文，回 0；沒登記 agentId → exit 1 並提示先登記或 `dk-spawn --resume`（log 記 UNDELIVERED）。本波波次表的 dev（不含待命）全員都在這一輪交付（判準同 dk-watch 的 `dev_delivered`：status: done 且內容與 `dk-spawn`／重派時的快照不同、或已有本波 latch；還沒派出的算未交）才在 process 記一次 dk-watch 同格式的 `dev-done wave <N>` 行（用 `.blocked/wave-N.devdone` 當標記，重送 [DONE] 不重複記），重派後再交再記。多窗格模式用 `--as`／`--task` → 死 | ESCALATE |
| C5 首段提示 | backend-dispatch | backend-docs@波2 | `dk_first_prompt` 在子代理模式換掉多窗格專用的句子（交接對象、等 dev 送 [DONE]），並加：角色檔、PROTOCOL、切片裡的 dk-msg 一律改用本段寫法、原本寄給 qa／dev 的改寄 leader；qa 發現上游沒交就做完前置、結束這一輪等領導續傳；你沒有自己的 DK_* 環境變數，不要跑 dk-whoami、dk-process 或其他領導指令；訊息一律用 C4 寫法（印出填好的整句）；`$DK_ROOT` 換成絕對路徑；`cd` 不保留，指令一律 `git -C`／絕對路徑或同一行 `cd … &&`，worktree 路徑寫明；不准再開子代理；要問人或要別人改檔就送 ESCALATE／QUESTION 給 leader 然後結束；沒有 dk-guard，照 PROTOCOL「停止條件」自律（reviewer 只讀） | ESCALATE |
| C6 交棒 | backend-task | qa@波2, backend-docs@波2 | 子代理模式 `dk-leader <short> --run`：切 worktree、寫 .repos、跑依賴鉤子，不開 tab、不起新領導；帶 `--kind`／`--model`／`--effort` 死掉（AC4 (e)）；記 `materialize repos …` 與 `handoff run-leader pane same-session`（行首沿用，dk-session、title.sh、dk-boss 才認得是執行階段），印「同一個 session 接著照 run 篇跑波」；重跑冪等。`dk-watch`（含 `--ensure`／`--events`）在子代理任務印 `watch: 子代理模式不用守望` 並 exit 0、不起行程。`dk-task-close`：`merge-close` 等同 `merge`（沒有 tab）；通知改成只印文字；結案清掉 `.sessions/` 裡所有指向本任務的綁定與 `.sessions/sub/<任務>`。`dk-status` 不加欄位 | ESCALATE |

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-task | C1、C2、C6；AC1–AC3、AC4(a)(b)(e)、AC5 中自己那幾支與 install.sh、dk-pending、AC9 的 dk-resume 與結案清理 | L | 59 全綠、相關既有測試全綠、shellcheck 乾淨 | 預設 |
| 1 | 實作 | backend-dispatch | C3、C4、C5；AC4(c)(d)、AC6–AC10 中派工那幾支 | L | 60 全綠、相關既有測試全綠、shellcheck 乾淨 | |
| 2 | 實作 | backend-docs | AC11、AC12 | M | 25_docs_* 與 04、42 全綠 | 預設 |
| 2 | 驗收 | qa | AC5、AC10 的全流程測試 61，並逐條驗 AC1–AC12 | M | 61 全綠、逐條驗收紀錄 | |
| 3 | 實作 | backend-fix | 整枝評議 3 條必改與選定的 Minor | M | 25、59、60、61 與相關既有測試全綠、shellcheck 乾淨 | 預設 |

## 測試閘
波 2 的 qa 找到波 1 的錯：回報領導，領導開修復波。

員工交件前跑：`tests/run.sh --changed 04a619a`（在自己的 worktree）與 PROJECT.md 的 shellcheck。整套由領導跑。
