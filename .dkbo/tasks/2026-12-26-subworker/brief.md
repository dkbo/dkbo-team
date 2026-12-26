# 員工可選子代理
來源：人的口頭需求   需求原文：request.md
分支：dk/subworker   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）
級別：大   （中｜大｜中（人指定）｜大（人指定）；預設取高的一級）

交付：本機自動合併進工作分支 claude/subagent-workers，由雲端 session 推分支、開 PR 到 beta，CI 全綠才合併。執行領導不推送、不開 PR。

## 目標（≤3 行）
領導派員工可二選一：多窗格（`panes`，預設，行為不變）或子代理（`subagents`，領導用 Claude Code 的 Agent 工具派員工與審查員）。
專案設定寫預設、開任務可臨時改、開了就凍結；子代理任務走完整 dkbo 流程且全程不需要 herdr。

## 全域約束
- 例外：本任務的成員可以修改 .dkbo/ 底下檔案所有權劃給自己的檔；PROTOCOL 停止條件「不改 .dkbo/ 下的規則檔」對這些檔不適用。
- 多窗格路徑的行為、輸出與紀錄格式一字不變：既有測試的斷言不改（只有四個例外：21_version 的 Claude Code 版號放行清單加 2.1.292、AC9 的「沒裝 herdr」、23_leader_kind 之類數設定鍵個數的斷言、38_status 任務摘要的鍵清單）。
- 不改 dk-boss、dk-queue、dk-chore、dk-chore-close、dk-ws、lib/boss-seat.sh；佇列（含 BOSS 派的）與雜務固定用多窗格。
- bash 3.2+、不加新依賴（jq、git 既有）；shellcheck 要過（tests/unit/37_shellcheck.bats）。
- 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、本機帳號資訊。
- 不升版號、不改 CHANGELOG.md；只附 changes/2026-12-26-subworker.md（格式見 changes/README.md）。
- 文件只寫下面「子代理的事實」有列的能力與限制，標明查證版本；沒列的不寫成事實。
- 名詞：`panes`＝多窗格、`subagents`＝子代理模式。繁體中文文件照本倉口吻，短句。
- 切片沒帶到兩段必讀內容：動手前先讀 `$DK_TASK_DIR/brief.md` 的「子代理的事實」與「做法（給成員）」兩段，與本約束同等效力。

## 子代理的事實（2026-12-26 規劃領導查官方文件並用 Claude Code 2.1.358 實測）
- 官方文件：https://code.claude.com/docs/en/sub-agents 、/hooks 、/permission-modes 。
- Agent 工具參數有 subagent_type、description、prompt、model（只收別名 opus／sonnet／haiku／fable）、effort（要 2.1.292 以上）、run_in_background；**沒有 name 參數**，派出後回一個 agentId。實測 model 與 effort 都真的生效。
- 優先序：每次指定的 model 高於定義檔與 CLAUDE_CODE_SUBAGENT_MODEL；例外是 CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1（忽略指定的 model）、CLAUDE_CODE_EFFORT_LEVEL（蓋掉 effort）。
- 再開子代理：預設可到三層；定義檔 `disallowedTools: Agent` 就開不了（實測工具清單沒有它）。
- 續傳訊：領導用 SendMessage（多半要先用 ToolSearch 載入），`to` 填 agentId。做完停下的也能續，記得之前的內容（實測）；`claude --resume` 接回同一個 session 後仍能續（實測）；換成新的 session 就續不了，回 `No transcript found for agent ID`（實測）。/clear 之後官方沒寫，一律當成續不了，用 `dk-spawn … --resume` 重派。領導對話壓縮不影響子代理的紀錄。
- 子代理與領導共用同一個 session id 與環境變數，沒辦法給個別子代理設環境變數；起始目錄是領導的目錄，Bash 的 cd 不會留到下一次呼叫（實測）。
- 權限：領導是 auto／acceptEdits／bypassPermissions 時子代理跟著用；背景子代理的權限詢問會出現在領導這個 session，寫明是哪個子代理問的。
- 定義檔的 hooks（PreToolUse）：資料夾已信任才會跑；沒信任時靜靜不跑（實測兩種都試過）。hook 輸入帶 agent_id、agent_type、session_id，環境有 CLAUDE_PROJECT_DIR。
- 定義檔放 `.claude/agents/`，symlink 讀得到（實測）；檔案改了幾秒內生效。
- 同時數預設最多 64（記憶體 4 GB 以下 32）。
- 停子代理：TaskStop 的工具說明寫 task_id 可填背景 agent 的 agent ID，qa 2026-12-26 用 2.1.358 實測可停，執行中的 Bash 也一起停。
- `claude -p` 當領導：會等背景子代理全部做完才結束；沒有人答權限詢問，會直接拒絕（acceptEdits 下 bash check.sh、python3 -c 這類跑測試的指令被拒；唯讀指令沒測），無人值守用 auto（qa 2026-12-26 用 2.1.358 實測）。

## 驗收標準
- [ ] AC1 選擇與凍結：settings.env 新鍵 `DK_WORKERS`（沒有＝`panes`）；`dk-task-new <短名> "<名>" --workers panes|subagents` 蓋過它；結果凍結成 .task.env 的 `DK_TASK_WORKERS`，並記 process `workers <值>`；之後改 settings.env 不影響該任務，舊任務沒有這個鍵＝panes 且不吃環境繼承值；值不合法（設定或旗標）→ exit 1、不留任務資料夾（檢查：05_task_new.bats、01_common.bats）
- [ ] AC2 佇列任務（含 BOSS 派的）：專案預設是 subagents 時仍用 panes，印一行說明；明寫 `--workers subagents` 則 exit 1（檢查：05_task_new.bats 建假佇列目錄）
- [ ] AC3 只支援 Claude：子代理模式下 (a) 不是在 Claude Code 裡跑（`CLAUDECODE` 不是 1）或 `claude --version` 低於 2.1.292 或 `.claude/agents/dkbo-worker.md` 不在 → `dk-task-new` exit 1 並說怎麼補；(b) 角色檔 kind 不是 claude 又沒帶 `--kind claude` → `dk-spawn` exit 1，訊息點名角色與 kind、給兩條出路（明寫 `--kind claude`，或另開 `--workers panes` 的任務）；明寫 `--kind codex` 也 exit 1；(c) `dk-review`／`dk-brief-review` 的 kind 名單（設定、brief 審查欄、`--kinds`）含非 claude → exit 1、一位都不派、說明用 `--kinds claude`；(d) `dk-brief-check` 對波次表裡這種成員與審查欄印 WARN（檢查：07_spawn、20_review、28_brief_review、16_brief_check 各至少一條，斷言沒有寫 `.panes`、沒有 spawned 行）
- [ ] AC4 派工：`dk-spawn` 在子代理模式不叫 herdr，寫好派工檔 `briefs/<state 名>.dispatch.md`、`.panes` 加一列（格式同既有六欄，pane 欄寫 `subagent`、tab 欄 0）、記 `spawn` 與 `model` 行（格式同多窗格）、存 `.spawn` 快照；stdout 同既有契約「<agent> subagent」；stderr 印一段可照抄的 Agent 工具參數（subagent_type `dkbo-worker`、description、model、effort、run_in_background true、prompt「讀 <派工檔絕對路徑> 並照做」）與派出後要記的 `dk-process "agent-id <agent> <id>"`。`--tier/--kind/--model/--effort/--isolated/--resume/--handoff/--report` 照樣有效；`CLAUDE_CODE_SUBAGENT_MODEL_FORCE` 或 `CLAUDE_CODE_EFFORT_LEVEL` 有設就警告並記 process `model-override <變數名>`（檢查：07_spawn.bats，含「herdr 不在 PATH、HERDR_* 全 unset」一條）
- [ ] AC5 派工檔自足：身分、要讀的檔、工作目錄（說明每次 Bash 先 cd、檔案一律用 worktree 絕對路徑、不得改主樹的業務檔）、每次跑 `dk-*` 前要帶的整段環境變數（DK_ROOT、DK_TASK_DIR、DK_ROLE、DK_AGENT、DK_LEADER、DK_ISOLATED）、不得再開子代理、身分以派工檔為準（不帶環境變數跑 dk-whoami 會得到 leader，不算數）、伙伴訊息一律經領導、同波有 dev 時 qa「前置做完、上游還沒交就寫 state 後結束，等領導續傳訊」（不寫「送來 [DONE]」、不輪詢）、做完或要升報時先寫 state／report 再 dk-msg 再結束並回一句結果；其餘內容（TDD、等上游、續作／接手、多 repo）與多窗格首段提示同一份來源（檢查：07_spawn.bats 斷言 qa 派工檔有這句而沒有「送來 [DONE]」，並照派工檔裡的環境變數實際跑 dk-whoami 與 dk-msg）
- [ ] AC6 通訊：子代理模式的 `dk-msg` 不叫 herdr。員工→leader：格式、長度、dev 的 state 檢查照舊，寫 messages.log 即 exit 0；全波 dev（待命除外）這一波都交了就記 `dev-done wave N (…)`（格式與 dk-watch 相同，dk-timeline、dk-metrics 讀得到）；`dev-done` 要上鎖，同時交件也只記一次，返工重新指派後可再記（各一條測試）；記下時若同波有在等上游的 qa，在 log 與 dk-msg 輸出提醒領導「續傳訊叫 qa 開始」（06_msg 斷言；派工檔叫 dev 把這句放進最後的一句結果）；員工→別的員工 exit 2 並叫他寫給 leader 轉。領導→員工：照樣寫 log、重新指派（清 latch、快照、計時），並印出要貼進 SendMessage 的 `to`（最後一條 `agent-id` 記錄；沒有就寫明用 dk-spawn --resume）與內文；送 `[BUG]` 給 dev 的 rework 提醒照舊。沒帶身分的 `dk-msg leader`（DK_AGENT 空、非 DECISION）exit 2 並提示要帶派工檔那段環境變數（檢查：06_msg.bats）
- [ ] AC7 波與審查：不裝 herdr 時 dk-wave-open、dk-spawn、dk-review-pack、dk-review（含等級、分工、補派）、dk-brief-review（含 `--recheck` 兩種：在名單上印續傳訊、不在就派替補）、dk-wave-close（四道閘照舊；`--agent` 只移除名單）、整枝評議都走得完，process 行格式與多窗格相同；`dk-watch` 在子代理任務一律印「子代理模式不用守望」、exit 0、不起背景行程；`dk-wave-open` 在子代理任務判「上一波還有人沒關」時看 pane 欄 `subagent`（不因 tab 欄 0 略過；角色檔 `worktree: false` 的顧問如 pm 照舊略過，18_wave_open 各一條）；並在 worktree 與主樹不同時記下主樹的 `git status --porcelain --untracked-files=all`（多 repo 時每個 repo 各記一份）與那些檔的 cksum，`dk-wave-close` 列出之後多出來或內容變了的路徑並警告，`.dkbo/tasks/`、`.dkbo/.sessions/` 不算（08_wave_close 測改檔、新增檔、開波前就髒的檔三種）（檢查：18、20、28、08、09 各檔）
- [ ] AC8 任務頭尾不需要 herdr：session 綁定的鍵改由一支共用函式決定（`HERDR_PANE_ID` 有就用它，否則 `cc-$CLAUDE_CODE_SESSION_ID`，再否則 none）；子代理任務的 `dk-task-new`（含 --gate1）、`dk-leader <短名> --run`（切 worktree、寫 .repos、跑依賴鉤子、失敗還原，但不開 tab、不起第二個領導，把任務綁到目前 session 的鍵，印「同一個 session 接著照 run 篇跑」，重跑冪等）、`dk-resume`（`dk-resume <短名>` 把任務重綁到目前 session 的鍵；在線員工改印 state 與 agent-id，提醒換過 session 要用 --resume 重派）、`dk-task-close`（含 --auto、--abandon、merge-close 當成 merge）在沒有 herdr 時都走得完；結案時清掉這個任務的所有 `cc-*` 綁定；`dk-status --json` 任務摘要多 `workers`，值 `panes`｜`subagents`，舊任務＝`panes`（檢查：38_status；13、10 各用兩個不同的 CLAUDE_CODE_SESSION_ID：A 開題到 gate1，B 跑 --run 或 dk-resume <短名> 後 dk-wave-open 1 成功；05、13、10、12 各檔，加一條從 dk-task-new 走到 dk-task-close 的端到端 bats，herdr 不在 PATH）；`--run` 中途被砍後重跑要真的備好、不得回報假成功（13）；dk-session 在子代理任務交棒後要認成執行領導（47）；子代理（DK_AGENT 非空、自己的任務是子代理模式）跑 `dk-resume <短名>` 只看不改綁定（10），guard 也只准不帶名字的 dk-resume（40）
- [ ] AC9 安裝：`install.sh` 把 `.dkbo/agents/dkbo-worker.md` 連到 `.claude/agents/dkbo-worker.md`（同 skills 的規則：已有非 symlink 就不動、重跑冪等），並把這條路徑補進專案的 `.gitignore`（已有就不重複；新 clone 要重跑 install.sh，AC3(a) 的訊息要講）；沒裝 herdr 時改成警告（多窗格、佇列、BOSS、雜務用不了，只能用子代理模式）後照裝，版本太舊照舊擋（檢查：14_install.bats；48_ws.bats 斷言不改照樣全過）
- [ ] AC10 guard：`dkbo-worker` 定義檔掛 dk-guard（PreToolUse Bash）、`disallowedTools` 含 Agent、Workflow、SendMessage、EnterWorktree、ExitWorktree；環境沒有 DK_ROOT／DK_TASK_DIR 時，dk-guard 從 CLAUDE_PROJECT_DIR 找到專案設定，任務綁定用與 `dk_session_key` 相同的順序找（有 HERDR_PANE_ID 用它，否則 `cc-<輸入的 session_id>`），guard.log 記得到是哪位員工（查 agent-id 行，查不到記 agent_id）；多窗格路徑判定不變；任何一步找不到照舊失敗放行（檢查：40_guard.bats 兩種鍵各一條，都斷言 guard.log 有員工名）；輸入有 agent_id（子代理）時，不論帶不帶環境變數都擋 dk-pending answer／grant／drop、dk-ship、dk-queue、dk-task-new、dk-task-close、dk-wave-open、dk-wave-close、dk-spawn、dk-leader、dk-review、dk-brief-review、dk-boss（status、pending 除外）、dk-ws（list、check 除外）、dk-verify、dk-chore 三支、dk-kind up／down、dk-title set／auto，dk-msg 沒給 DK_AGENT 也擋（40）；bin/ 每一支 dk-* 都要分類為擋、看子指令或放行，有測試守住（40）
- [ ] AC11 文件：README.md、README.en.md、.dkbo/README.md 有一節寫怎麼選（設定、旗標、範例指令）、兩種模式的差別對照表、限制（只支援 Claude 與最低版本、資料夾要信任 guard 才會跑、沒有守望所以沒有逾時／卡審批／額度的自動通知與自動熔斷、員工之間不能直接傳訊、換 session 要重派、每位做完都會叫醒領導、佇列／BOSS／雜務固定多窗格、模型紀錄記的是指定值且會被 CLAUDE_CODE_SUBAGENT_MODEL_FORCE／CLAUDE_CODE_EFFORT_LEVEL 蓋掉、沒有 herdr 時沒有「/clear 後自動補進度」與對話太長提醒、換 session 或 /clear 後先 `dk-resume <短名>` 再用 --resume 重派、不會自動換 kind）；LEADER、PROTOCOL、plan／run／brain／init 篇各補子代理模式該怎麼做，run 篇第 0 步在子代理任務改成「跑 dk-leader --run 後同一個 session 接著跑」；CLOUD.md 寫雲端可不裝 herdr；ENTRY.md 補一句「被派工檔叫起來的子代理以派工檔的身分為準」；status-schema 補 workers；細節集中寫新檔 `.dkbo/SUBAGENTS.md`，skill 篇與 LEADER 的行數上限不改，只在既有行內加短句指路；run 篇要有「dev-done 後續傳訊叫 qa」這一步；changes 小檔照格式（檢查：新檔 tests/unit/25_docs_subworker.bats）
- [ ] AC12 真跑：在 `$HOME/.dkbo-verify/project` 全新裝這個分支的 dkbo，HERDR_* 全 unset、herdr 不在 PATH，用 `claude -p` 當領導開一個 `--workers subagents` 的小任務，從開任務、計畫審查、派工、波審查跑到 dk-task-close 合併；事後核對 process.md、report.md、模型行、程式真的合進去、子代理紀錄裡實際用的 model 與指定的相同；另開一個故意派 codex 角色的情形看到擋下（檢查：qa report 貼指令、版本、process.md 全文與結果；report 明寫「跑成」或「沒跑成」；沒跑成就寫卡在哪，這條標 `【未達成】`，PR 內文也要寫）。先用小例子確認 `claude -p` 會不會等背景子代理做完、權限詢問怎麼處理，再跑整個流程；另讓員工試一條會被擋的無害指令，核對 guard.log

## 檔案所有權
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-flow | .dkbo/lib/common.sh, .dkbo/bin/dk-task-new, .dkbo/bin/dk-leader, .dkbo/bin/dk-resume, .dkbo/bin/dk-task-close, .dkbo/bin/dk-status, .dkbo/bin/dk-brief-check, .dkbo/install.sh, .dkbo/agents/**, .dkbo/settings.env, .dkbo/templates/task.env, .dkbo/templates/seed/**, .gitignore, tests/helpers.bash, tests/unit/01_common.bats, tests/unit/05_task_new.bats, tests/unit/10_resume.bats, tests/unit/12_task_close.bats, tests/unit/13_leader.bats, tests/unit/14_install.bats, tests/unit/16_brief_check.bats, tests/unit/23_leader_kind.bats, tests/unit/36_fixture.bats, tests/unit/38_status.bats, tests/unit/59_workers_e2e.bats, .dkbo/hooks/dk-session, tests/unit/47_session_hook.bats, .dkbo/hooks/dk-guard, tests/unit/40_guard.bats | .dkbo/**, tests/** |  |
| backend-disp | .dkbo/lib/workers.sh, .dkbo/lib/prompt.sh, .dkbo/lib/review.sh, .dkbo/lib/layout.sh, .dkbo/bin/dk-spawn, .dkbo/bin/dk-msg, .dkbo/bin/dk-watch, .dkbo/bin/dk-wave-open, .dkbo/bin/dk-wave-close, .dkbo/bin/dk-review, .dkbo/bin/dk-brief-review, .dkbo/hooks/dk-guard, tests/unit/06_msg.bats, tests/unit/07_spawn.bats, tests/unit/08_wave_close.bats, tests/unit/09_watch.bats, tests/unit/18_wave_open.bats, tests/unit/20_review.bats, tests/unit/28_brief_review.bats, tests/unit/40_guard.bats | .dkbo/**, tests/** |  |
| backend-docs | README.md, README.en.md, .dkbo/README.md, .dkbo/SUBAGENTS.md, .dkbo/ENTRY.md, .dkbo/CLOUD.md, .dkbo/LEADER.md, .dkbo/PROTOCOL.md, .dkbo/status-schema.md, .dkbo/skills/**, changes/2026-12-26-subworker.md, tests/unit/25_docs_subworker.bats, tests/unit/21_version.bats | .dkbo/**, tests/** |  |
| qa | — | .dkbo/**, tests/** | $HOME/.dkbo-verify |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| 模式判斷與綁定（lib/common.sh，先定稿） | backend-flow | backend-disp, backend-docs | `dk_task_env` 先 unset 再讀 `DK_TASK_WORKERS`；`dk_subagents` 回 0＝這個任務是子代理模式；`dk_require_host`＝子代理任務不檢查 herdr，其他照 `dk_require_herdr`（找不到任務綁定也照舊）；`dk_session_key`＝`.sessions/` 的檔名 | 動它要先 ESCALATE |
| `.panes` 與 agent-id 記錄 | backend-disp | backend-flow, backend-docs | `.panes`：`<agent> subagent <epoch> <group> 0 0`；process：`agent-id <agent> <id>`，同一位以最後一條為準；`lib/workers.sh` 的 `dk_agent_id <agent>` 印 id 或空 | 動它要先 ESCALATE |
| 員工定義檔 | backend-flow | backend-disp, backend-docs | `.dkbo/agents/dkbo-worker.md`，name `dkbo-worker`；安裝到 `.claude/agents/dkbo-worker.md` | 動它要先 ESCALATE |

## 做法（給成員）
- 腳本叫不動 Agent 工具，所以「派工」是：dk-spawn 備妥一切並印參數，領導（Claude）照抄去叫 Agent 工具。dk-review／dk-brief-review 用命令替換吃 dk-spawn 的 stdout，參數段因此走 stderr，一次派多位時每位各印一段。
- `dk_require_herdr` 在腳本最前面、還沒讀任務；換成 dk_require_host 時注意 dk-task-new（新任務的模式由旗標與設定決定）與 dk-msg 的雜務路徑（照舊要 herdr）。
- 佇列判斷沿用 `dk_queue_dir`／`DK_QUEUED`。
- 沒有 herdr 時，既有「失敗就吞掉」的 herdr 呼叫（桌面通知、改名、關 pane／tab、均分）在子代理任務直接不叫，不留 `herdr-degraded`。
- 先寫共用契約那幾支函式並通知夥伴，再做各自的部分。整合測試 59_workers_e2e.bats 等 backend-disp 交件後再定稿；抓到 backend-disp 的錯由領導轉 [BUG]。
- 38_status.bats 會核對每個 JSON 鍵都寫在 status-schema.md：backend-docs 先補 `workers` 那行。
- backend-docs 交件前對照兩位 backend 最終的旗標、訊息與輸出。
- 波 1 兩位 L 前後相接，可能超過整波逾時；逾時通知先看 state 有沒有在動，再決定要不要介入。

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-flow | AC1、AC2、AC3(a)(d)、AC8、AC9、AC10 的定義檔、端到端 bats | L | 相關測試檔與 shellcheck 過 | 預設 |
| 1 | 實作 | backend-disp | AC3(b)(c)、AC4–AC7、AC10 的 guard | L | 相關測試檔與 shellcheck 過 |  |
| 1 | 實作 | backend-docs | AC11 | M | 25_docs_*.bats 過 |  |
| 2 | 驗收 | qa | AC12 真跑，並抽驗 AC1–AC11；動手前先讀 $DK_TASK_DIR/briefs/qa.run.md | L | report 逐條附證據 | 預設 |
| 2 | 修復 | backend-flow | 整枝評議：子代理跑 dk-resume <別的任務> 不得改掉領導的綁定；清單在 $DK_TASK_DIR/briefs/backend-flow.w2.md | M | 10、40、37、35、59 過 | |
| 2 | 待命 | backend-docs | qa 交件後照實測結果改 SUBAGENTS.md 與 changes 小檔的「端到端尚未驗證」、TaskStop 的依據、測試條數 | M | 25_docs_*、04_docs、21、35 過 |  |
