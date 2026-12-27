# subworker-backend 報告（波 1）
## 做了什麼
AC1–AC14。共用函式集中在新檔 `.dkbo/lib/subagent.sh`，各支腳本用 `dk_task_is_sub` 分流。
- AC1–AC3：`DK_WORKERS`、`DK_TASK_WORKERS`、`--workers`；值不合法、與 `--gate1` 並用、佇列任務明寫 `subagents` 都在建資料夾之前拒絕。
- AC4–AC5：`dk-spawn` 照常記帳，提示寫進 `prompts/<agent>.md`，Agent 工具的五個參數印到 stderr。同一位還在 `.panes` 就拒絕重複派（要 `--resume`）。
- AC6、AC6b：`--started` 登記；`to`／`message` 印在 stderr（`dk-brief-review --recheck` 會轉出 stderr）。提醒 TaskStop 只提醒不擋。
- AC7：`--as` 認員工所在的任務，不認領導的 session 當下綁哪個任務。`dev-done` 在員工送 `[DONE]`／`[FIXED]` 的當下判定。
- AC8：六個 kind 來源在寫任何東西之前擋下。
- AC10：沒有 `HERDR_PANE_ID` 時綁定檔叫 `.sessions/cc-<session id>`；登記的 id 與 session 放 `.sessions/sub/<任務>/`，不放任務目錄（`.blocked/` 會被結案前的記憶 commit 收進去）。
- AC9、AC11–AC13：照驗收標準。
- `dk-wave-open`、`dk-whoami`、`lib/review.sh`、`lib/prompt.sh`、`lib/layout.sh` 不用改。
- 既有測試只改一個數字：`23_leader_kind.bats` 的設定鍵數 20 → 21。`tests/helpers.bash` 多清 `CLAUDE_CODE_*` 四個變數、範本多一個 `WORKERS=panes`。
## 測試
### 紅
    在 `git archive 04a619a` 解出的目錄放入新的 59_subagents.bats 與 helpers.bash：tests/run.sh tests/unit/59_subagents.bats
    not ok 1 AC1: …  `grep -q '^DK_WORKERS="panes"' "$REPO_ROOT/.dkbo/settings.env"' failed
    35 條紅 34 條。唯一綠的是「舊任務沒有 DK_TASK_WORKERS 當 panes」，守的是既有行為，本來就該綠。
    順序：測試檔先寫好，但這次取紅是實作之後才在獨立目錄跑的。
### 綠
    tests/run.sh tests/unit/59_subagents.bats
    1..35，35 條全 ok。夾具在 PATH 最前面放一支一被叫就記錄並失敗的 herdr，每條 teardown 都驗它沒被叫過（窗格模式的對照段落改用假 herdr）。

    tests/run.sh --changed 04a619a --shard I/4（動到 helpers，所以是整套；含 37 號 shellcheck）
    2014 條 ok（其中 11 條 skip），9 條 not ok。這 9 條逐條單獨重跑過：
    - 8 條在乾淨的 04a619a 也紅：09_watch 兩條（[LIMIT] 訊息 ≤200 字）、12_task_close「沒有 flock」、26_watch_events「兩條都收」、39_procs 三條（收 listen 行程）、45_ship「pushurl 另一種寫法」（本機的 git 代理擋掉）。
    - 1 條是我用 nohup 起整套造成的：09_watch「HUP 只寫 signal 行」，不用 nohup 單獨跑在新舊版本都綠。
    整套開跑後又改了 lib/subagent.sh 一處（bash 3.2 的引號寫法，行為不變），改完重跑 59、37、24、35、21 號全綠，沒有再跑整套。
## 自我審查
- shellcheck 0.12.0 對 37 號測試列的檔案集合零警告。
- 端到端那條（AC9）的 PATH 裡沒有 herdr、沒有任何 `HERDR_*`，走完手動結案、`--auto`、`--abandon` 三種，並在所有 commit 裡 grep 不到 session id。
- 任務切片說乾淨版本只有 `11_chore` 兩條會紅，實測不符：紅的是上面 8 條，`11_chore` 沒有紅。
## 疑慮
- 沒有用真的 Agent 工具、SendMessage、TaskStop 跑過，測試裡員工的產出是代寫的；真跑是 AC18。
- `dk-task-close --abandon` 在子代理模式不要求先結波：照「只提醒、不擋」，提醒完就刪 worktree。員工若還在跑，會寫進已刪的路徑。窗格模式照舊要先結波。
- 沒在 bash 3.2 實跑，只避開已知的寫法。

# 波 1 審查退回後的修正
## 做了什麼
1. 停手提醒漏掉上一波的 done：`dk_sub_idle` 也比對 `.blocked/<agent>.spawn`。根因是 state 檔跨波共用，原本只排除重新指派留下的那一份。
2. 領導的 `[DECISION]` 無聲消失：沒帶 `--as` 送 leader 仍然 exit 2，但 `[DECISION]` 先記進 `messages.log`，`dk-resume` 的未讀看得到。
3. 路徑含 `&`：改用迴圈切接（`dk_sub_replace`），不用 `${x//a/b}`。
4. `--as` 短名：只有一個任務符合就用它，好幾個任務符合就 exit 2、要求全名、不記 log。
5. 沒登記 id 就換人或收掉：印「沒登記 agent id，先確認沒有派出去的還在跑」；已交件的不印。
6. `PROTOCOL.md`：改成只有送 `leader` 會拒絕，送別人會被當成領導送的。
- reviewer-a 的 Minor 2、3 也修了：已結案的任務再 `dk-leader --run` 會拒絕；`dk-wave-open`、`dk-brief-review`、`lib/review.sh` 的錯誤訊息在子代理模式不再提 tab 與 herdr（窗格模式的字不變）。
- `--abandon` 不擋開著的波：照指示不修。
- `changes/` 的測試行改成 +52（59 號 41 條、25_docs_subworker 11 條）。
## 測試
### 紅
    修之前先加 6 條新測試：tests/run.sh tests/unit/59_subagents.bats
    41 條，35 ok、6 not ok，紅的正是新的 6 條（停手提醒、沒登記、路徑含 &、短名歧義、[DECISION]、已結案再 --run）
### 綠
    tests/run.sh tests/unit/59_subagents.bats
    41 條全 ok
    指定的檔：25_docs_subworker、23、24、35、37、42、21、11、14（另加 28）：263/263
    dk-pending／dk-ship 相關：10、43、44、25_docs_{autoq,cloudchief,prflow,shipci,wsrepo}、45、46、50、56（另加 08、20）：464 條 463 ok、1 not ok
    03、04、05、06、07、29（共用底座的回歸）：252/252
    紅的是 45_ship「pushurl 另一種寫法」：本機的 git 代理擋掉，乾淨的 04a619a 也紅
    shellcheck（37 號的檔案集合）零警告
## 疑慮
- 路徑含 `&` 只在本機的 bash 跑過，bash 3.2 沒有實跑；寫法只用 3.2 就有的展開。
- 這次沒有重跑整套 `--changed`。
