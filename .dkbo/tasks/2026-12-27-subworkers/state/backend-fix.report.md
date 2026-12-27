# backend-fix 報告（波 3）
## 做了什麼
根因與修法：
- **T1**：`dk-pending` 的 `notify_leader`、`dk-ship` 的 `tell_leader` 在背景跑不帶 `--as` 的 `dk-msg leader`，子代理任務會在寫 log 之前就 exit 2，輸出又丟掉了。改成先判任務模式，子代理就走 `lib/workers.sh` 的 `dk_sub_tell_leader`：
  - `messages.log` 記 `leader-<短名> -> leader-<短名> [UNDELIVERED] [DECISION] <整句>`，格式同 `dk-msg` 送不到時那一行；process 記 `undelivered leader-<短名> [DECISION]`。
  - `dk-pending` 多印一句「子代理任務的領導收不到，請到領導的 session 說一聲（任務 <短名>）」；`dk-ship` 另發既有的桌面通知 `dkbo: PR #<N>`。
  - herdr 內外同一條路。`dk-msg` 沒動。
- **T2**：重派的提示只叫人讀 state 續作，而 state 還是上一輪的 `done`。`--resume` 與 `--handoff` 都加上：先看 `messages.log`（絕對路徑）裡 `-> <自己的 agent 名>` 的最後一則 `[TASK]`／`[BUG]`，還沒回過就先做它。
- **T3**：三處覆寫綁定前都不看原本綁的是誰。加 `dk_bind_note`，舊任務還沒結案（有 `.panes`）、而且新舊任一是子代理任務時，stderr 印那一行。
- **Minor**：
  - `dk-resume` 沒登記的成員不再漏 `No such file`。
  - `dk-leader` 先寫 `DK_BASE`、最後才寫 `DK_WORKTREE`；「上次沒做完」的訊息改成先確認真的沒在跑再刪。
  - 一位審查員都沒派成時，子代理模式改指向上面 `dk-spawn` 的訊息；多窗格那句一字不變。
  - `dk-task-new` 沒有 `CLAUDE_CODE_SESSION_ID` 時印 WARN。
  - 60 補多 repo 派工一條。
- **SUBAGENTS.md**：改「已交件」判準、「等於停住」、`dk-ship` 桌面通知；清對話節補 T2；限制補三條（一個 session 一個任務、叫不醒領導的通知、送不到雜務員工）。走一遍第 4 步與「怎麼選」跟著程式改了一句。
- `changes/` 測試行改成 +83。

## 測試
### 紅
先寫測試、程式還沒改時跑 `tests/run.sh tests/unit/59_workers_task.bats tests/unit/60_workers_dispatch.bats tests/unit/25_docs_workers.bats`，新的 13 條有 11 條紅：
- T1 `not ok 待決的答覆…`：輸出只有「已記下 1A」
- T1 `not ok dk-ship 的 CI 紅…`：`[ "$(told "PR #7 的 CI 紅了…")" -eq 1 ]' failed`。第一次紅是我的夾具少推任務分支，補好後單獨重跑，才紅在這個斷言
- T2 `not ok 重派的提示先看 messages.log…`：提示裡沒有 messages.log
- T3 `not ok rebinding the session away…`、`not ok rebinding between panes tasks…`：都停在 `swapped`，stderr 沒有那一行
- `not ok dk-resume prints nothing odd…`：`line 65: …/login-it: No such file or directory`
- `not ok dk-leader --run writes DK_BASE before DK_WORKTREE…`：順序是 `k=DK_WORKTREE k=DK_BASE`
- `not ok dk-task-new warns…`、`not ok 一位審查員都沒派成…`（訊息還是 check herdr）、25 的兩條文件斷言

另外 2 條一開始就是綠的：
- 多窗格的待決答覆：守住行為不變用的。
- 多 repo 派工：程式本來就對。在暫存副本把 `dk-spawn` 選 repo 的那行改壞後會紅，確認它抓得到。

### 綠
- `tests/run.sh tests/unit/59_workers_task.bats`：27 條全過
- `tests/run.sh tests/unit/60_workers_dispatch.bats`：33 條全過
- `tests/run.sh tests/unit/25_docs_workers.bats tests/unit/42_changelog_release.bats tests/unit/61_workers_flow.bats`：47 條全過
- 受影響的既有測試檔（`--changed 21d8b1b` 列出的，加 07、08、20、36、37、38、41），扣掉上面那幾檔共 1453 條，紅 5 條：
  - 1 條是我造成的：35 抓到 60 新測試裡的 `! kill`。改掉後重跑 60、35、25_docs_workers、42，76 條全過。
  - 4 條在 21d8b1b 的副本單獨跑也一樣紅，不是這次造成的：09 兩條（`[LIMIT]` 訊息 ≤200 字）、26 一條（訂閱器沒被收掉）、45 一條（pushurl 那條會真的連 GitHub，被這裡的代理擋下）。
- PROJECT.md 那組 shellcheck：零告警
- 整套沒跑，由領導跑

## 自我審查
- 既有 bats 只動了本任務新增的 25_docs_workers、59、60。61 一字未改。
- T2 只驗到提示的內容，沒有用真的子代理驗它會照做。

## 疑慮
- **重派只補 `[TASK]`／`[BUG]`**：`[DECISION]`、`[ANSWER]` 送出後才發現續不到、改用重派，那一則仍要領導再送一次。已寫進 SUBAGENTS.md。
- **`dk-leader --run` 交棒多窗格任務時，會刪掉呼叫者自己 pane 的綁定**，就算那裡綁的是別的子代理任務（只讀碼，沒實測）。它不會記錯任務，之後的 `dk-*` 會直接說沒有綁定，跑 `dk-resume <短名>` 就好，所以沒動。
- **動到共用暫存區**：我把 21d8b1b 解到 scratchpad 的 `base/`，才發現那是先前留下的起點副本。已照它自己的 commit `6461f7b` 還原，`git status` 乾淨。被 gitignore 的 `.dkbo/tasks/*/waves/` 沒還原，內容可能是 21d8b1b 的版本。要再拿它比對的話，建議重建一份。

## 波 3 審查後的修改（Minor 1、2、4）
- **Minor 1**：根因是提示只指「最後一則」，又用「還沒回過 leader」判斷，連續兩則 `[BUG]`、或中間問過 `[QUESTION]` 都會漏做。`lib/prompt.sh` 改成：最後一次 `[DONE]` 或 `[FIXED]` 之後，寄給你的每一則 `[TASK]`、`[BUG]` 都還沒做完，先逐則做完，只問過 `[QUESTION]` 不算回過。SUBAGENTS.md 清對話節同一句一起改。上面 T2 那段寫的是舊文字，以這裡為準。
- **Minor 2**：SUBAGENTS.md 的 `dk-ship` 桌面通知那條補上例外：PR 可以合併時子代理任務沒有桌面通知，只進 `dk-pending` 的待決項。程式沒改。
- **Minor 4**：`dk-leader` 上次沒做完的訊息補半句：`.repos` 列的若是專案主樹（`--no-worktree`），主樹不要刪，只刪 `.repos`。
- Minor 3 照指示不修。條數沒變，`changes/` 不用改。

紅：先改斷言、文字還沒改時跑 `tests/run.sh -f '…'`，4 條全紅：59 的 `writes DK_BASE…`、60 的 `重派的提示先看 messages.log…`、25 的兩條（缺「PR 可以合併」、缺「最後一次 `[DONE]` 或 `[FIXED]` 之後」）。60 那條的斷言一開始字串順序寫反，文字改完還是紅，調順序後才綠。

綠：59 27 條、60 33 條、25_docs_workers＋42＋61 共 47 條、13_leader＋35 共 45 條，全過；shellcheck 零告警。整套沒跑。
