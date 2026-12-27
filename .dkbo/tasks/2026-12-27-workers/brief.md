# 派員工方式二選一：多窗格或子代理
來源：人的口頭需求   需求原文：request.md
分支：dk/workers   worktree：（/dkbo-run 交棒時建立）
結案方式：等人   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）
級別：大   （中｜大｜中（人指定）｜大（人指定）；預設取高的一級）
## 測試閘
結波的 `DK_TEST_CMD` 這次在本機關掉（這台容器起點就有紅測試），由領導手動核對。員工交件前跑自己新增的測試檔與所有權內的既有測試檔：`tests/run.sh tests/unit/<檔>.bats`。遇到紅先到起點 04a619a 的乾淨副本（`git archive 04a619a | tar -x -C <自己的 scratchpad 子目錄>`）跑同一檔，起點就紅的寫進 report、不修；起點綠現在紅的一定修。第一次跑 tests/run.sh 會 clone bats-core（可以）。

## 目標（≤3 行）
派員工這層可選 `panes`（herdr 多窗格，預設，行為一字不變）或 `subagents`（領導用 Claude Code 的 Agent 工具派員工與審查員）。
子代理模式的單一任務從 `dk-task-new` 到 `dk-task-close` 都不需要 herdr，流程、閘、紀錄與檔位照舊。
BOSS、佇列、雜務（dk-chore）照舊用 herdr，不改。

## 全域約束
- 純 bash（同現有寫法），過 shellcheck；不新增依賴；程式註解與訊息用繁體中文、簡短。
- 多窗格模式：任務沒有 `DK_TASK_WORKERS` 或值是 `panes` 時，輸出、process.md、herdr 呼叫次序都與現在相同；既有測試不得改斷言來遷就（只有 settings／task.env 範本多一鍵造成的逐字比對可以改）。
- 子代理模式一律不呼叫 herdr：PATH 裡沒有 herdr、沒有任何 `HERDR_*` 變數也要能跑完。
- 公開 repo：不寫 email、session 連結、環境編號、本機帳號路徑。
- 不 push、不 commit（結波由 dk-wave-close 提交）、不看遠端分支或 PR；參考只看這個 worktree 與需求原文。
- 不改：dk-boss、dk-queue、dk-verify、dk-chore、dk-chore-close、dk-ship、dk-ws、VERSION、CHANGELOG.md、.github/。
- 文件寫的子代理能力只能來自 request.md 的「官方文件事實」段或本任務實測，沒實測的寫「未驗證」。

## 驗收標準
- [ ] AC1 `settings.env` 與 seed 範本有 `DK_WORKERS="panes"`（附一行說明）；沒有這個鍵當 `panes`；值不是 panes／subagents 時 `dk-task-new` exit 非 0 並印出值，不建任務。`settings.local.env` 可以設它（檢查：bats）
- [ ] AC2 `dk-task-new <short> "<名>" [--workers panes|subagents]`：沒給用設定；結果凍結在 `.task.env` 的 `DK_TASK_WORKERS`，並記一行 `workers <值>`（只在 subagents 時記，panes 的 process.md 不變）（檢查：bats）
- [ ] AC3 不混用：建任務後改 `settings.env`／`settings.local.env` 的 `DK_WORKERS`、或環境裡有 `DK_WORKERS`／`DK_TASK_WORKERS`，都不影響既有任務；`dk-task-new` 對既有任務（含 `--gate1`）給 `--workers` 會被拒（檢查：bats）
- [ ] AC4 佇列與 BOSS 派的題（該短名有佇列目錄）一律 panes：設定是 subagents 時照建成 panes，stderr 與 process 各一行說明；明寫 `--workers subagents` 則拒絕（檢查：bats）
- [ ] AC5 沒有 herdr（PATH 找不到、無 `HERDR_*`）時，子代理任務可依序完成：dk-task-new → dk-brief-check → dk-brief-review → verdict → `dk-wave-close --agent` → `--gate1` → `dk-leader <short> --run` → dk-wave-open → dk-spawn → dk-msg → dk-review-pack → dk-review → dk-wave-close → `dk-review --task` → dk-task-close 合併成功（檢查：一條端到端 bats，由測試扮演員工寫 state／report）
- [ ] AC6 領導的綁定：沒有 `HERDR_PANE_ID` 時用 `CLAUDE_CODE_SESSION_ID`（`.sessions/cc-<id>`）；兩者都沒有就說明原因並 exit 非 0。`/clear` 換了 session id 之後 `dk-resume <短名>` 重新綁定（檢查：bats 換 id 後 dk-resume 帶短名成功、之後不帶也成功）
- [ ] AC7 `dk-leader <short> --run` 在子代理模式只切 worktree、寫 `.repos`、`.task.env`、跑依賴鉤子；不開 tab、不起執行領導，印「這個 session 就是執行領導，繼續照 run 篇做」；重跑冪等；失敗還原（檢查：bats）
- [ ] AC8 `dk-spawn` 在子代理模式：角色、檔位、`--model/--effort/--tier/--resume/--handoff/--isolated/--report` 的驗證與紀錄（`spawn …`、`model …`、ruling）跟多窗格相同；寫出 `.workers/<agent>.prompt.md` 與包裝腳本，印出要領導照抄的 Agent 呼叫（subagent_type、model、effort、description、prompt、背景）；model 不是 Agent 收的別名（opus、sonnet、haiku、fable）時 exit 非 0、列出可用別名、不記 `spawn`／`model`；重派（`--resume`／`--handoff`）時舊員工綁過 id 就先印要領導照做的 `TaskStop(task_id="<舊 id>")`；環境有 `CLAUDE_CODE_EFFORT_LEVEL` 就警告它會蓋過 effort；領導派出後 `dk-spawn --bind <agent> <agent id>` 記下 id（檢查：bats 逐項比對輸出與 process.md）
- [ ] AC9 只支援 claude：角色檔 kind、`--kind`、`DK_REVIEW_KINDS`、brief 審查欄 `kinds:` 任一解析成非 claude 時，`dk-spawn`／`dk-review`／`dk-brief-review` 擋下（exit 非 0、不記 spawned、訊息點名是哪個 kind、來自哪裡、怎麼改），`dk-brief-check` 在計畫階段就 FAIL；絕不自動換成 claude；`dk-task-new` 建子代理任務時 `DK_LEADER_KIND` 不是 claude 也擋（檢查：bats 每個來源各一條）
- [ ] AC10 `dk-msg` 在子代理模式：員工→領導只落盤 `messages.log`、exit 0（dev `[DONE]` 的 state 檢查照舊）；本波 dev 全員 done 時記 `dev-done wave N`（同一次交付只記一次，返工再交再記）；領導→員工落盤並印出 `SendMessage(to="<id>", …)` 要領導照送，沒綁 id 就 exit 非 0 並說怎麼辦；員工→員工（含 qa 的 `[BUG]`）落盤並排進待轉清單，`dk-msg --relay` 印出要領導轉送的 SendMessage 並移出清單（收件人沒綁 id 的留在清單並說明；漏送可從 messages.log 找回）；`[BUG]` 自動記 rework 照舊；隔離規則照舊（檢查：bats）
- [ ] AC11 `dk-wave-close`（含 `--agent`）、`dk-task-close`、`dk-resume`、`dk-watch` 在子代理模式不碰 herdr：各道閘照舊；`dk-wave-close --agent` 對綁過 id 的員工一律印 `TaskStop(…)` 要領導照做；`dk-watch --ensure` 不起行程、印一行說明；`dk-resume` 列出每位員工的 agent id、state、待轉訊息數與「id 續傳不了就 `dk-spawn … --resume`」的做法；結案清掉 `.workers`（檢查：bats）
- [ ] AC12 員工身分與防護：`install.sh` 冪等地裝一份 `.claude/agents/dkbo-worker.md`（`disallowedTools: Agent`、PreToolUse 接 `dk-guard`）；同名檔不是 dkbo 產生的就不動並警告；`dk-spawn` 找不到這份定義時改印 `general-purpose` 並警告少了哪兩層防護。沒有任何 `DK_*` 環境變數時 `dk-guard` 從自己的路徑找到 settings.env，`DK_GUARD_DENY_RE` 照擋（既有「失敗放行」的情況不變）。`install.sh` 冪等地把 `.dkbo/tasks/*/.workers/` 加進 `.gitignore`，`dk-spawn` 另在 `.workers/` 放內容為 `*` 的 `.gitignore`（檢查：bats 含 `git check-ignore`、`env -i` 跑 guard）
- [ ] AC13 員工誤改主樹的偵測：`dk-wave-open` 記下主樹 `.dkbo/tasks`、`.dkbo/decisions.md`、`.worktrees` 以外的 git 狀態與內容摘要，`dk-wave-close` 比到變了就印檔名警告並記 `main-tree-changed N: …`，不擋（檢查：bats）
- [ ] AC14 文件：README.md、README.en.md、.dkbo/README.md、plan／run／brain／init 篇、LEADER.md、PROTOCOL.md、CLOUD.md 寫清楚怎麼選、差別對照表、限制（守望與逾時沒有、撞額度怎麼辦、權限詢問、巢狀、續傳、/clear 後接回、實際 effort 無法由 dkbo 核對、CLAUDE_CODE_EFFORT_LEVEL 會蓋過、Agent effort 參數要 2.1.292 以上、`.claude/agents/` 剛建立時要重開 session、資料夾未信任時 hook 略過、子代理的擋下紀錄不進 guard.log、只支援 claude、雜務／佇列／BOSS 仍要 herdr 及原因）；`changes/2026-12-27-workers.md` 照格式（檢查：25_docs_workers.bats 斷言關鍵句）
- [ ] AC15 實測：qa 在暫存專案全新安裝這個 worktree 的 `.dkbo/`，在一個真的互動式 claude（opus/low）裡當領導，用子代理模式跑完一個小任務到 dk-task-close 合併，report 附 process.md 與實際子代理對話檔裡的 model；通過的證據：process.md 有 task-close 合併行、每個子代理對話檔的 model 與 process.md 的 `model` 行同一系列（別名對得上即可）。並實測：子代理能不能再開子代理（一般與 dkbo-worker 各一）、完成後 SendMessage 續傳、對還在跑的子代理 SendMessage、用 agent id 能不能 TaskStop、停了之後能不能續傳、/clear 後 `CLAUDE_CODE_SESSION_ID` 會不會變與舊 agent id 能不能續傳、權限詢問（測不了就寫原因）（檢查：qa report 有證據；沒跑成要明說）。領導授權 qa 為此在自己的 herdr 另開一個 tab、在暫存專案（自己 scratchpad 下）起這一個互動式 claude（`--model opus --effort low --permission-mode auto`），它派的子代理也一律 opus/low；信任詢問在該 tab 按 Enter 接受；做完只關自己開的 tab。這是 PROTOCOL「不得啟動其他 agent」的唯一例外
- [ ] AC16 多窗格行為不變：整套 `tests/unit/*.bats` 在起點 04a619a 的乾淨副本與本分支各跑一次，本分支沒有起點沒有的紅（檢查：波 1 結波前領導核對一次；波 2 qa report 附兩邊紅測試清單與差集）

## 檔案所有權
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-core | .dkbo/bin/dk-pending, tests/unit/43_pending.bats, tests/unit/23_leader_kind.bats, .dkbo/lib/common.sh, .dkbo/lib/workers.sh, .dkbo/lib/title.sh, .dkbo/bin/dk-task-new, .dkbo/bin/dk-leader, .dkbo/bin/dk-resume, .dkbo/bin/dk-task-close, .dkbo/bin/dk-brief-check, .dkbo/bin/dk-watch, .dkbo/settings.env, .dkbo/install.sh, .gitignore, .dkbo/templates/**, tests/helpers.bash, tests/unit/01_common.bats, tests/unit/05_task_new.bats, tests/unit/09_watch.bats, tests/unit/10_resume.bats, tests/unit/12_task_close.bats, tests/unit/13_leader.bats, tests/unit/14_install.bats, tests/unit/16_brief_check.bats, tests/unit/52_settings_local.bats, tests/unit/59_workers_core.bats | .dkbo/** | — |
| backend-disp | .dkbo/README.md, changes/**, .dkbo/lib/review.sh, .dkbo/lib/prompt.sh, .dkbo/lib/kinds.sh, .dkbo/bin/dk-spawn, .dkbo/bin/dk-msg, .dkbo/bin/dk-wave-open, .dkbo/bin/dk-wave-close, .dkbo/bin/dk-review, .dkbo/bin/dk-brief-review, .dkbo/hooks/dk-guard, tests/unit/06_msg.bats, tests/unit/07_spawn.bats, tests/unit/08_wave_close.bats, tests/unit/18_wave_open.bats, tests/unit/20_review.bats, tests/unit/28_brief_review.bats, tests/unit/40_guard.bats, tests/unit/60_workers_disp.bats, tests/unit/61_workers_e2e.bats | .dkbo/** | — |
| backend-doc | tests/unit/21_version.bats, README.md, README.en.md, .dkbo/LEADER.md, .dkbo/PROTOCOL.md, .dkbo/CLOUD.md, .dkbo/PROJECT.md, .dkbo/ENTRY.md, .dkbo/skills/**, tests/unit/25_docs_workers.bats | .dkbo/** | — |
| qa | — | .dkbo/** | herdr-claude |

## 共用契約
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| 模式判斷 | backend-core | backend-disp | `lib/workers.sh`，由 `lib/common.sh` 在檔尾 source：`dk_subagents`＝目前任務是子代理模式時回 0（只看該任務 `.task.env` 的 `DK_TASK_WORKERS`，`dk_task_env` source 前先 unset 它；`dk_task_env` 之前呼叫也要能自己從任務目錄判斷、判不出回 1）；`dk_require_backend`＝子代理模式回 0，否則等同 `dk_require_herdr`；取代各任務腳本的 `dk_require_herdr` | 動它要先 ESCALATE |
| 綁定鍵 | backend-core | backend-disp | `dk_session_key`：有 `HERDR_PANE_ID` 印它，否則 `cc-$CLAUDE_CODE_SESSION_ID`，都沒有回 1；檔案在 `.sessions/<鍵>` | 動它要先 ESCALATE |
| 執行檔案 | backend-core | backend-disp | 目錄 `$dir/.workers/`（結案由 dk-task-close 刪；不進版控）：`<agent>.prompt.md` 首段提示全文、`<agent>.id` 一行 agent id、`<agent>.sh` 包裝腳本（`<agent>.sh dk-msg …`＝帶好 `DK_ROOT DK_TASK_DIR DK_ROLE DK_AGENT DK_LEADER DK_ISOLATED` 執行 `$DK_ROOT/bin/dk-msg …`）、`relay` 待轉清單（一行一則 `<收件 agent>\t<全文>`）、`main.sums` 主樹摘要。產生者是 backend-disp，backend-core 只讀與刪 | 動它要先 ESCALATE |
| .panes 列 | backend-disp | backend-core | 子代理模式照樣一位一列六欄：`<agent> subagent <epoch> <group> 1 0`（計畫審查的 reviewer 也是） | 動它要先 ESCALATE |
| 員工定義 | backend-core | backend-disp, qa@波2 | `.claude/agents/dkbo-worker.md`，subagent_type 名 `dkbo-worker`；範本在 `.dkbo/templates/agent-worker.md`；hook 指令 `"$CLAUDE_PROJECT_DIR"/.dkbo/hooks/dk-guard` | 動它要先 ESCALATE |
| Agent 呼叫的輸出 | backend-disp@波1 | backend-doc@波2, qa@波2 | dk-spawn：stdout 第一行仍是 `<agent> subagent`；stderr 印 `Agent(subagent_type="dkbo-worker", model="<別名>", effort="<檔>", description="<agent>", run_in_background=true, prompt="讀 <絕對路徑>.prompt.md，照它做。")` 與下一步 `dk-spawn --bind <agent> <agent id>`。提示全文必含：每次 Bash 先 `cd <worktree>`、編輯用 worktree 絕對路徑、DK_ROOT 的實際路徑、dk-msg 一律用包裝腳本、不得再開子代理、最後一則回覆只寫一兩句結論（細節在 report）；要等人或有待轉訊息時結束並說明 | 動它要先 ESCALATE |

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-core | 先把 lib/workers.sh 定稿並通知 backend-disp；AC1–AC4、AC6、AC7、AC11（task-close、resume、watch）、AC12 的安裝與 .gitignore、AC9 的 dk-brief-check | L | 自己的測試與所有權內既有測試過 | 預設 |
| 1 | 實作 | backend-disp | AC8、AC9（派工與審查）、AC10、AC11 的 wave-close、AC12 的 dk-spawn 與 dk-guard、AC13（不寫 AC5 端到端，留給波 2） | L | 自己的測試與所有權內既有測試過 | |
| 2 | 實作 | backend-disp | AC5 的 61_workers_e2e.bats；跑出的 bug 屬自己的檔就修，屬 backend-core 的檔就 dk-msg 它；另修 qa 回報的 BUG | M | e2e 過 | 預設 |
| 2 | 待命 | backend-core | 只修 qa 或 backend-disp 回報的 BUG | M | 回報的都修完 | |
| 2 | 實作 | backend-doc | AC14；行為以波 1 的程式為準，實測結果等 qa 回報後補進限制段 | M | 25_docs_workers 與既有 25_docs_*、04_docs 過 | |
| 2 | 驗收 | qa | 逐條驗 AC1–AC16，AC15 的實跑與 AC15 列的各項實測；實測可先做，結果 dk-msg 給 backend-doc | L | 每條 AC 有證據 | |
| 3 | 實作 | backend-disp | 修復整枝評議 I1（沒有 herdr 時 dk_kinds_available 要能偵測到 claude）、M1（文件補多 repo 只看主 repo）、M2（多 repo 加子代理模式補一條測試）；見 waves/3.fix.md | M | 自己的測試與 60、61、25_docs_workers 過 | 預設 |
