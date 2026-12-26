# 員工可選子代理 — 給 backend-flow 的切片（波 2）
由 dk-wave-open 產生，只讀。完整 brief 在 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/brief.md。

## 目標
領導派員工可二選一：多窗格（`panes`，預設，行為不變）或子代理（`subagents`，領導用 Claude Code 的 Agent 工具派員工與審查員）。
專案設定寫預設、開任務可臨時改、開了就凍結；子代理任務走完整 dkbo 流程且全程不需要 herdr。

## 全域約束（全文）
- 例外：本任務的成員可以修改 .dkbo/ 底下檔案所有權劃給自己的檔；PROTOCOL 停止條件「不改 .dkbo/ 下的規則檔」對這些檔不適用。
- 多窗格路徑的行為、輸出與紀錄格式一字不變：既有測試的斷言不改（只有四個例外：21_version 的 Claude Code 版號放行清單加 2.1.292、AC9 的「沒裝 herdr」、23_leader_kind 之類數設定鍵個數的斷言、38_status 任務摘要的鍵清單）。
- 不改 dk-boss、dk-queue、dk-chore、dk-chore-close、dk-ws、lib/boss-seat.sh；佇列（含 BOSS 派的）與雜務固定用多窗格。
- bash 3.2+、不加新依賴（jq、git 既有）；shellcheck 要過（tests/unit/37_shellcheck.bats）。
- 本倉公開：程式、測試、文件、commit、state、report 不放 email、session 連結、環境編號、本機帳號資訊。
- 不升版號、不改 CHANGELOG.md；只附 changes/2026-12-26-subworker.md（格式見 changes/README.md）。
- 文件只寫下面「子代理的事實」有列的能力與限制，標明查證版本；沒列的不寫成事實。
- 名詞：`panes`＝多窗格、`subagents`＝子代理模式。繁體中文文件照本倉口吻，短句。
- 切片沒帶到兩段必讀內容：動手前先讀 `$DK_TASK_DIR/brief.md` 的「子代理的事實」與「做法（給成員）」兩段，與本約束同等效力。

## 你的波次
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 2 | 修復 | backend-flow | 整枝評議：子代理跑 dk-resume <別的任務> 不得改掉領導的綁定；清單在 $DK_TASK_DIR/briefs/backend-flow.w2.md | M | 10、40、37、35、59 過 |  |

## 倉庫
/home/user/dkbo-team/.worktrees/subworker
編輯一律用上面的 worktree 路徑；$DK_ROOT 指向主樹的 .dkbo/，只拿來跑 dk-msg 等 bin，不得當編輯路徑

## 你的檔案所有權
| 成員 | 可改 | 只讀 |
|---|---|---|
| backend-flow | .dkbo/lib/common.sh, .dkbo/bin/dk-task-new, .dkbo/bin/dk-leader, .dkbo/bin/dk-resume, .dkbo/bin/dk-task-close, .dkbo/bin/dk-status, .dkbo/bin/dk-brief-check, .dkbo/install.sh, .dkbo/agents/**, .dkbo/settings.env, .dkbo/templates/task.env, .dkbo/templates/seed/**, .gitignore, tests/helpers.bash, tests/unit/01_common.bats, tests/unit/05_task_new.bats, tests/unit/10_resume.bats, tests/unit/12_task_close.bats, tests/unit/13_leader.bats, tests/unit/14_install.bats, tests/unit/16_brief_check.bats, tests/unit/23_leader_kind.bats, tests/unit/36_fixture.bats, tests/unit/38_status.bats, tests/unit/59_workers_e2e.bats, .dkbo/hooks/dk-session, tests/unit/47_session_hook.bats, .dkbo/hooks/dk-guard, tests/unit/40_guard.bats | .dkbo/**, tests/** |

## 共用契約（全文）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| 模式判斷與綁定（lib/common.sh，先定稿） | backend-flow | backend-disp, backend-docs | `dk_task_env` 先 unset 再讀 `DK_TASK_WORKERS`；`dk_subagents` 回 0＝這個任務是子代理模式；`dk_require_host`＝子代理任務不檢查 herdr，其他照 `dk_require_herdr`（找不到任務綁定也照舊）；`dk_session_key`＝`.sessions/` 的檔名 | 動它要先 ESCALATE |
| `.panes` 與 agent-id 記錄 | backend-disp | backend-flow, backend-docs | `.panes`：`<agent> subagent <epoch> <group> 0 0`；process：`agent-id <agent> <id>`，同一位以最後一條為準；`lib/workers.sh` 的 `dk_agent_id <agent>` 印 id 或空 | 動它要先 ESCALATE |
| 員工定義檔 | backend-flow | backend-disp, backend-docs | `.dkbo/agents/dkbo-worker.md`，name `dkbo-worker`；安裝到 `.claude/agents/dkbo-worker.md` | 動它要先 ESCALATE |

## 驗收標準（全文）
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

## 測試閘
交件前在 worktree 跑這一條（DK_TEST_CMD）：

    tests/run.sh --changed origin/beta

## 同波成員
qa(L) backend-flow(M) backend-docs(M)
