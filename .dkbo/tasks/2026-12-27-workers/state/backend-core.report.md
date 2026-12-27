# workers-backend-core 報告（波 2）
## 做了什麼
待命。到目前為止沒有收到 BUG，沒有改任何檔案。收到後逐條補在這裡。
## 測試
這一波還沒有改碼，沒有跑測試；波 1 的結果在下方。
### 紅
不適用: 待命，尚無 BUG 要修
### 綠
不適用: 待命，尚無 BUG 要修
## 自我審查
worktree 裡沒有我未提交的改動（波 1 的已在 e1dffd7）。
## 疑慮
沒有新的；波 1 的疑慮見下方。

---
（以下是波 1 的報告，原文保留）

# workers-backend-core 報告（波 1）
## 做了什麼
- `lib/workers.sh`（契約）：`dk_subagents`、`dk_require_backend`、`dk_session_key`。模式一律從該任務的 `.task.env` 讀，不看環境變數；`dk_task_env` 先 unset `DK_TASK_WORKERS`。附加四個小函式：`dk_task_workers DIR`、`dk_worker_id`、`dk_relay_count`、`dk_subagent_kind_bad`。
- AC1–AC4、AC9（`DK_LEADER_KIND`）：`dk-task-new --workers`、`DK_WORKERS` 設定鍵（可寫在 `settings.local.env`）、凍結成 `DK_TASK_WORKERS`、佇列題一律 panes。
- AC6：沒有 pane id 時綁 `.sessions/cc-<id>`；`dk-resume <短名>` 重綁。
- AC7：`dk-leader <short> --run` 只切 worktree、跑依賴鉤子、綁定這個 session；重跑冪等、失敗還原。process.md 記 `materialize repos …`（沒有 tab 欄）與 `handoff run-leader subagents`。
- AC9：`dk-brief-check` 對角色檔 kind、`DK_REVIEW_KINDS`、審查欄 `kinds:` 逐一 FAIL。
- AC11：`dk-task-close` 不碰 herdr，清 `.workers` 與這個任務的所有綁定；`dk-watch` 印一行就結束；`dk-resume` 列 id、state、待轉數與重派指令。
- AC12：`install.sh` 裝 `.claude/agents/dkbo-worker.md`（靠檔內記號認得是自己寫的）、`.gitignore` 加 `.workers/`。

審查返工（waves/1.fix.md）：
- a.I1：`dk-pending` 對子代理任務（指到的或目前綁定的）不叫 herdr；答覆照樣經 `dk-msg` 落盤。
- a.I2：`23_leader_kind.bats` 的鍵數 20 改 21。
- b.1：`dk-leader --run` 半途被殺後重跑。根因：`.repos` 在切 worktree 之前就寫好，卻被當成「做完了」。現在要 `DK_WORKTREE` 與 `DK_BASE` 都在才算做完；沒做完就收掉半成品重切。分支上已有 commit、或交棒後 worktree 不見了，就不動並說明。另加一把鎖，避免跟還活著的依賴鉤子搶同一棵樹。
- b.Minor：`install.sh` 在 `DK_WORKERS=subagents` 時，herdr 沒裝或太舊都只警告。

切片以外的小決定（文件波要寫到）：
- 找不到 herdr 時 `install.sh` 照舊停下；設定是 `DK_WORKERS="subagents"` 時只警告，錯誤訊息教人先寫 `settings.local.env`。
- `--workers` 優先於設定：設定值打錯、但明寫 `--workers panes` 時照建。
- session id 不寫進 process.md（它進版控、會公開）。
- 本倉 `.gitignore` 另加 `.claude/agents/`：它跟 `.claude/skills/` 一樣是自裝產物。

## 測試
### 紅
第一批（契約，還沒有 workers.sh）：`tests/run.sh tests/unit/59_workers_core.bats` → 4 條全紅，例：
```
not ok 1 dk_session_key: pane id first, then the Claude Code session, neither is an error
# line 18: dk_session_key: command not found
```
第二批（AC1–AC4）同一條指令：第 5–10、12–14 條紅（第 11 條因為「不認得 --workers」本來就會拒絕，先天是綠的）。
第三批（AC6、AC7、AC9、AC11、AC12）同一條指令：第 15–25、27–30 條紅，例：
```
not ok 15 AC7: --run materializes the worktree without herdr and leaves the session as the run leader
#   `[ "$status" -eq 0 ]' failed
```
審查返工：`tests/run.sh tests/unit/59_workers_core.bats -f 'half|disappeared|dk-pending|outdated'`
```
not ok 1 AC7: a --run killed half way is redone from scratch, not reported as finished
#   `[ "$status" -ne 0 ]; [[ "$output" == *"還在跑"* ]]' failed
not ok 2 AC7: a half-finished --run whose branch already has commits is left alone and explained
#   `[ "$status" -ne 0 ]; [[ "$output" == *"dk/aa"* ]]' failed
not ok 3 AC7: a finished --run whose worktree has since disappeared does not claim success
#   `[ "$status" -ne 0 ]; [[ "$output" == *"$PROJECT/.worktrees/aa"* ]]' failed
not ok 4 dk-pending makes no herdr call for a subagent task, named or bound, and still does for panes
#   `[ ! -s "$HERDR_STUB_LOG" ]' failed
not ok 5 install with an outdated herdr warns instead of stopping when this machine is set to subagents
#   `[ "$status" -eq 0 ]; [[ "$output" == *herdr* ]]; [ -f .claude/agents/dkbo-worker.md ]' failed
```
「鉤子留下常駐行程」那條是實作後才想到、跟修正同時加的，沒有單獨取紅。
### 綠
`tests/run.sh tests/unit/59_workers_core.bats` → 36 條全過。返工改完後逐檔重跑：

| 檔 | 過 | 紅 |
|---|---|---|
| 01 | 30 | 0 |
| 05 | 78 | 0 |
| 09 | 114 | 2 |
| 10 | 23 | 0 |
| 12 | 114 | 1 |
| 13 | 40 | 0 |
| 14 | 25 | 0 |
| 16 | 68 | 0 |
| 23 | 12 | 0 |
| 43 | 16 | 0 |
| 52 | 6 | 0 |
| 59 | 36 | 0 |

剩下的紅都在起點 04a619a 的乾淨副本跑過同一條，起點也紅，沒有修：
- 09：「AC18: 中文命中行…」「AC5: 三個上限…」（字元數斷言）
- 12：「queue AC3: 沒有 flock…」（結束碼 127）
- 26：「dk-task-close 兩條都收…」（返工前跑到的，不在我的所有權）

所有權外的測試檔（更正：先前寫「其餘 18 檔沒有別的紅」是錯的，當時那批還沒跑完，實際是 48 檔）：
- 48 第 1 條紅是我造成的回歸，已修，見文末。
- 39 的 3 條（收 listen 行程）與 45 的 1 條（pushurl）起點也紅，沒有修。
- 其他檔沒有紅；backend-disp 的檔由他跑。

shellcheck 0.12.0，檔案清單照 `37_shellcheck.bats`：零警告（exit 0）。
## 自我審查
- 多窗格路徑：`dk_require_herdr` 的位置不變；`dk-task-new` 只多了建任務前先讀一次設定。`.task.env` 多一個鍵。

## 疑慮
- 多窗格的 `dk-leader --run` 也是先寫 `.repos` 再切 worktree，半途被殺很可能有同樣的問題（只讀過碼，沒重現）。多窗格行為要求不變，沒有動，建議記進 BACKLOG。
- 定義檔的 hook 指令與 frontmatter 只驗了內容，沒有在真的 Claude Code 裡跑過，等波 2 的 AC15 實測。
- AC5 端到端是波 2 的事，這一波沒有把我和 backend-disp 的腳本串起來跑。

## 返工後重跑（10:06，已含 backend-disp 的返工）
59 檔 36 條、43 與 23 檔共 28 條全過；shellcheck 零警告。（之後又修了下面的回歸，waves/1.diff 要重打。）

## 回歸：dk-ws init 把員工定義收進產品的第一個 commit
- 根因：`install.sh` 新產生 `.claude/agents/dkbo-worker.md`，但 `dk-ws init` 只忽略 `.claude/skills/` 與 `.agents/`。
- 修法：`install.sh` 在多 repo 產品、或本來就忽略 `.claude/skills/` 的專案，把這個檔加進 `.gitignore`。一般單 repo 專案不忽略（skills 也不忽略）。
- 紅：`tests/run.sh tests/unit/59_workers_core.bats -f 'generated worker'` → `not ok 1 …`，`git check-ignore -q .claude/agents/dkbo-worker.md' failed`；起點副本的 48 第 1 條是綠的。
- 綠：59 的 AC12／install 6 條、14 檔 25 條、48 整檔 56 條全過；install.sh shellcheck 零警告。

## 第二輪返工（waves/1.fix2.md N1）
- 根因：`dk-pending` 除了題目所屬的任務，還多看目前的綁定，所以在子代理任務裡替多窗格任務加題目時，通知也被吞掉。
- 修法：拿掉 `&& ! dk_subagents`，只看題目所屬的任務；沒寫 `--task` 時，題目的任務本來就取自綁定。`--task -` 照常通知。59 原本的 `--task -` 斷言跟著改。
- 紅：`tests/run.sh tests/unit/59_workers_core.bats -f 'dk-pending'` → `not ok 1 dk-pending: the question's own task decides…`，`grep -c 'notification show' … -eq 1' failed`
- 綠：59 整檔 37 條、43 整檔 16 條全過；dk-pending shellcheck 零警告。
