# backend-task 報告（波 1）
## 做了什麼
- C1、C2：新增 `lib/workers.sh`（dk_workers_of、dk_sub_mode、dk_require_workers、dk_bind_key、dk_session_mark），common.sh 尾端 source；`dk_task_dir` 改用綁定鍵；`dk_settings` 加 `DK_WORKERS`（預設 panes，不吃環境變數）。
- AC1–AC3、AC4(a)：`dk-task-new --workers`；凍結進 `DK_TASK_WORKERS`，process 記 `workers <值>`；佇列任務改走 panes 時另記一行 `workers-queue: <原因>`。
- AC4(b)：`dk-brief-check` 對非 claude 的 `kinds:` FAIL、對非 claude 角色 WARN。
- C6、AC4(e)：`dk-leader --run` 同一個 session 交棒、重跑冪等；切到一半被中斷（有 .repos、DK_WORKTREE 空）會停下說怎麼收拾。`dk-watch` 直接結束；`dk-task-close` 通知只印 stderr、清掉所有指向本任務的綁定與 `.sessions/sub/<任務>`。
- AC5：`dk-pending` 在子代理任務改印文字；`install.sh` 沒有 herdr 只警告；`dk_title_sync` 對子代理任務不做事。
- AC9：`dk-resume` 逐位印 SendMessage 或重派指令；多窗格任務在 herdr 外照舊拒絕接手。
- `dk-status` 不用改。
- 照領導 DECISION，23_leader_kind.bats 第 41 行鍵數 20 改 21、說明補 DK_WORKERS。
## 測試
### 紅
第一批（C1、C2、AC1，實作前）：`tests/run.sh tests/unit/59_workers_task.bats`
→ 1..4，4 條全紅，例：`not ok 1 dk_workers_of reads only the frozen value in .task.env`／`dk_workers_of: command not found`
第二批（其餘，實作前）：同一條指令
→ 1..22，17 條紅，例：`not ok 5 dk-task-new freezes the workers value…`／`grep -qx 'DK_TASK_WORKERS="panes"' "$d/.task.env"' failed`。第 19 條（多窗格在 herdr 外照舊拒絕）本來就綠，是防退化用的。
### 綠
`tests/run.sh tests/unit/{59,60,23,37,35}*.bats`
→ 1..68，沒有 not ok（59 共 22 條）
shellcheck（PROJECT.md 的檔案集合）：exit 0、零輸出。
測試閘 `tests/run.sh --changed 04a619a`，分 `--shard 1/2`、`2/2` 同時跑：1..960＋1..959，共 9 條紅。
- 1 條是 23 的鍵數（跑閘時還沒收到 DECISION），改完單檔重跑 12 條全綠；閘沒有整份重跑。
- 其餘 8 條拿 `git archive 04a619a` 解到暫存目錄單跑，同樣紅：09_watch 兩條（AC18 中文截斷、AC5 三個上限）、45_ship pushurl（代理擋 github，403）、26_watch_events「兩條都收」、12_task_close「沒有 flock」、39_procs 三條（reap）。
閘開跑時 backend-dispatch 的檔已在工作樹裡，但我沒有核對它交件前後是否又改過；整套請以領導跑的為準。
## 自我審查
- 子代理路徑用「被叫就記錄並失敗」的 herdr 替身驗過零次呼叫：合併、--abandon、--auto 退回與合併，以及領導人在 herdr 裡的合併。wave-open、spawn、review 不在 59 內，由 60、61 驗。
- 既有 bats 除 23 那一行外都沒動。
- 多窗格的差異：process 多一行 `workers panes`（AC2 要求）；參數錯誤時檢查順序變了，在 herdr 外打錯短名會先看到短名錯誤而不是 herdr 錯誤。
## 疑慮
- `hooks/dk-session` 在 herdr 裡 `/clear` 後會呼叫 herdr；不在我的所有權，AC5 清單也沒列。
- 子代理模式的多 repo 任務沒有專門測試，走的是與多窗格共用的切 worktree 程式。
