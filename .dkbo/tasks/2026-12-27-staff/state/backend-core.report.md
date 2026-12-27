# backend-core 報告（波 1）
## 做了什麼
- `lib/staff.sh`（common.sh 會 source）：契約列的 `dk_staff_sub`、`dk_seat`、`dk_require_host`、`dk_task_staff`、`dk_staff_kind_check`、`dk_staff_dev_done`；另有 `dk_seat_bind <任務資料夾名>`、`dk_seat_drop <任務資料夾名>`。
- AC1／AC2 `dk-task-new`：`--staff` 蓋過 `DK_STAFF`，凍結成 `DK_TASK_STAFF`、記 `staff <值>`（herdr 任務也記）；非法值不留資料夾；`--gate1` 不收 `--staff`；佇列任務一律 herdr，明給 subagent 擋下。
- AC4 席位：`.sessions/cc-<session id>`。沒綁定時訊息指向 `dk-resume <任務>`；`--gate1`、`--run`、`dk-resume` 看指名的任務並綁上目前席位；結案時清掉綁著這個任務的所有 session 席位。
- AC8 `dk-leader --run`：只切 worktree、跑鉤子、寫紀錄，記 `materialize repos …` 與 `handoff run-leader subagent`。失敗還原；收到 TERM（Bash 工具逾時）也還原；被強制停在半路時說明怎麼收。
- AC10：子代理任務不起守望，開任務與恢復包都講明。`dk-resume` 的在線員工看 state 檔，並印換 session 後的重派指令。
- AC3 `dk-task-close`：子代理任務不叫 herdr（通知、關 tab、改名都跳過）。
- AC6 `dk-brief-check`：審查欄 kinds 含非 claude 是 FAIL；預設名單與角色 kind 只 WARN。
- `tests/helpers.bash`：清掉 `CLAUDECODE`、`CLAUDE_CODE_*`，夾具的 `DK_STAFF` 固定 herdr，`FIXTURE_STAFF=subagent` 可開子代理任務。
## 測試
### 紅
指令（基準 HEAD 解到暫存目錄，放進新的 59 與 helpers.bash）：tests/run.sh tests/unit/59_staff.bats
輸出：23 條裡 22 條紅，例 not ok 1 … `[ "$(staff_of one)" = herdr ]' failed；第 15 條（herdr 任務不查 kind）本來就該綠
### 綠
指令：tests/run.sh tests/unit/59_staff.bats
輸出：1..23，全部 ok。第 22 條用「一叫就記檔並 exit 97」的假 herdr 跑完整條流程到自動合併，記檔是空的
### 其他
- 01 05 10 12 13 16 30 33 35 36 37 46 52：只有 12 的「沒有 flock」一條紅，領導的基準紀錄裡同一條也紅。
- 另跑 00 02 03 04 14 15 21 24 25（docs 的 policy、shipci、titlerc、wsrepo）32 38 40 44 47 49 50 55 58：全綠。
- 23：領導同意後把鍵數 20 改成 21，重跑全綠。
- shellcheck（CI 的檔案集合）過。整套沒跑，由領導跑。
## 自我審查
- 01 05 10 12 13 16 30 33 36 46 52 那一輪跑完之後沒有再改 `.dkbo/` 裡我的檔；59 之後改的只有測試本身，已重跑。
- herdr 模式的差別：process.md 多一行 `staff herdr`（AC1 要求）；在 Claude Code 裡但不在 herdr 時，錯誤訊息後面多一句怎麼走子代理。
## 疑慮
1. 已決定：`tests/unit/23_leader_kind.bats:41` 的鍵數 20 改 21、註解補 `DK_STAFF`（領導同意）。
2. `DK_STAFF` 不在 `settings.local.env` 可設的鍵裡（brief 只寫 settings.env）；要按主機分開設就得另加。
3. `dk-pending`、`dk-ship` 沒改，還是會試著叫 herdr 發通知；沒有 herdr 時失敗不影響流程。
## 波 1 審查退回的修正
### 做了什麼
- `tests/helpers.bash` 也清 `CLAUDE_CONFIG_DIR`。
- `hooks/dk-session` 認得 `handoff run-leader subagent`，交棒後是執行領導、讀 run 篇。
- `dk-leader --run`（子代理任務）：收到 TERM 還原時印一行說明；帶 `--kind`、`--model`、`--effort` 時明講沒有作用；已結案的任務擋下。
- 順手修的 Minor：`--gate1` 不把席位綁到已結案的任務；結案只清綁著這個任務的席位；`dk-resume` 把這一輪已交件的人標成不用重派；59 的 TERM 測試不再靠 `$PPID`；補 `--auto` 被退回不叫 herdr 的測試。
- 沒動：`--gate1 --auto` 停下時經 `dk-pending` 試叫 herdr（檔不在範圍，審查建議文件提一句）。
### 紅
指令：tests/run.sh tests/unit/59_staff.bats（先寫測試、還沒改碼）
輸出：7 條紅（18 19 20 21 23 24 29），例 not ok 21 dk-session：在 herdr 裡交棒過的子代理任務是執行領導；`--auto` 那條只是補測試，本來就綠
### 綠
指令：tests/run.sh tests/unit/59_staff.bats
輸出：1..29，全部 ok
另跑 05 10 13 23 30 35 37 47 全綠；12 只有「沒有 flock」一條紅，基準也紅；shellcheck 過。整套沒跑。
## 整套測試回歸的修正
### 做了什麼
- 根因：common.sh 用 `$DK_ROOT/lib/` 載入 staff.sh，而 `DK_ROOT` 可以指到只有 `tasks/` 的資料夾。改成照檔案自己的位置載入；staff.sh 再載入 frontmatter、brief 也一樣。
- `dk-resume`：還有沒回的訊息（`dk_staff_pending`）就不標「已交件」，照樣印重派指令。
### 紅
指令：tests/run.sh tests/unit/41_metrics.bats → 42 條 not ok
指令：tests/run.sh -f 在線員工看 tests/unit/59_staff.bats → not ok 1（加了 [BUG] 之後仍印已交件）
### 綠
同樣的指令：41 的 43 條全部 ok，59 的 29 條全部 ok
另跑 07 10 11 13 23 40 47 48 49 51 52 60 全綠；shellcheck 過。整套沒重跑。
