# reviewer-b 報告（波 1，專找漏洞）
## 規格合規
由另一位核對。

## Important
1. **state 還留著上一波的 done 時，換人／收尾不提醒停掉還在跑的子代理** — `.dkbo/lib/subagent.sh:35-39`（`dk_sub_idle`），用在 `.dkbo/lib/subagent.sh:42`
   - 觸發：state 檔跨波共用。同一位成員第 2 波再派（`dk-spawn` → `--started`），他改寫 state 之前檔裡仍是第 1 波的 `status: done`。這時領導跑 `dk-spawn … --resume`、`dk-wave-close`（含 `--agent`、`--force`）或 `dk-task-close --abandon`。
   - 原因：`dk_sub_idle` 只排除 `.blocked/<agent>.redispatch` 那份舊 done，沒看派工當下的快照 `.blocked/<agent>.spawn`。同檔 `dk_sub_delivered`（:93）有看，兩個判準不一致。
   - 後果：一行提醒都沒有，登記檔也刪了（id 從此查不到）。舊的子代理繼續跑，與新派的同時改一個 worktree，或在結波 commit、刪 worktree 之後繼續寫。窗格模式這時會真的關掉 pane，沒有這個洞。
   - 實測（複本加臨時 bats）：預先放 `status: done` → spawn → `--started` 後，`--resume`、`--agent`、`--abandon`、不帶旗標的 `dk-wave-close` 四種都沒有印提醒；對照組 state 是 `working` 時 `--resume` 有印「先用 TaskStop 停掉 id1」。
   - 照 AC6b 字面（state 不是 done 才提醒）不算違反，但 AC6b 要防的正是這件事，`dk_sub_idle` 自己的註解也寫「這一輪已交」。
   - 建議：`dk_sub_idle` 同樣比對 `.spawn`（`[DONE]`／`[FIXED]` 時 `round_answered` 會撤掉相同的快照，所以不會對已交的人誤報），並補一條 bats。

2. **在 herdr 裡跑的子代理任務，`dk-pending`、`dk-ship` 給領導的訊息會無聲消失** — `.dkbo/bin/dk-msg:87-89`
   - 觸發：任務是 `subagents`，而 `HERDR_ENV=1`（AC10 明文支援有 `HERDR_PANE_ID` 的情況）。人回答待決項，或 PR 的 CI 紅了／有審查意見。`dk-pending:107-118`、`dk-ship:793-798` 在背景跑 `dk-msg leader "[DECISION] …"`，不帶 `--as`，輸出丟 /dev/null。
   - 後果：`dk-msg` 在寫 log 之前就 exit 2。`messages.log` 沒有、process.md 也沒有 `undelivered`，`dk-resume` 的未讀訊息看不到。待決項還有一行 `pending-answer` 在 process.md 可查；`dk-ship` 的 CI 紅與審查意見在任務紀錄裡完全沒有痕跡，領導不會知道要修。沒有 herdr 時這兩支會自己記 `undelivered`，反而有痕跡。
   - 實測：子代理任務 `dk-pending answer 1A` 後 `messages.log` 是空的；同一個任務改成 `panes` 後同樣操作，log 有 `leader-login -> leader-login [DECISION] 待決 2A 已回答`。直接用 `dk-ship` 的呼叫方式送「PR #7 的 CI 紅了」：exit 2、log 空。
   - 要領導裁定：AC7 寫「沒帶 `--as` 卻送給 leader 的一律拒絕」，brief 又不准改那兩支，所以現況合乎 AC7 字面。建議仍然拒絕（exit 非零），但 `[DECISION]` 拒絕前先記進 `messages.log` 或 process.md（員工不會對 leader 送 `[DECISION]`）；不修就要寫進 README 的限制，現在那句「不影響流程」只對桌面通知成立。

## Minor
（沒有累積的 Minor 要判）
- `.dkbo/lib/subagent.sh:115,119`：取代的字沒加引號，bash 5.2 會把其中的 `&` 當成「比中的原文」。專案路徑含 `&` 時，提示裡的 `dk-msg` 路徑與 `$DK_ROOT` 會壞掉（實測路徑 `a&b` 得到 `…/a$DK_ROOTb/methods/…`）。加引號在 bash 3.2 又會留下引號，可改用迴圈切接，或開頭 `shopt -u patsub_replacement 2>/dev/null || true`。
- `.dkbo/bin/dk-msg:12`：`--as` 帶短名（`--as backend`）時 `dk_sub_task_of` 找不到，退回領導當下綁的任務；那個任務剛好也有 backend，就會記到別的任務去（實測兩個任務並存時記錯邊）。首段提示給的是全名，照抄不會發生；可在有歧義時要求全名。
- `.dkbo/lib/subagent.sh:40-42`：派出後還沒 `--started` 就 `--resume`／`--agent`，不會有任何提醒。沒有 id 可停是事實，但可以印一句「沒登記 id，先確認沒有派出去的還在跑」。
- `.dkbo/bin/dk-task-close:612-615`：波還開著也能 `--abandon`，worktree 連同沒 commit 的改動直接刪。brief 定為只提醒、不擋，記一筆即可。
- `.dkbo/bin/dk-msg:88`：qa 忘了 `--as` 直接送 dev `[BUG]`，會被當成領導送訊（exit 0、重設 dev 的指派、寄件人記成 leader）。分不出是誰是已知限制，PROTOCOL 寫「不加腳本分不出是誰，會拒絕」只對送 leader 成立，文字可改準。

## 看過、沒找到問題的
佇列與 `--workers`、關卡①並用；`--run` 的 rollback 與重跑；`.panes` 改寫的鎖；兩位 dev 同時交件的 `dev-done`；混合 kind 名單在寫入前擋下；session id 只在 `.sessions/`；子代理模式各路徑是否叫到 herdr；窗格模式的分支。以上是讀碼判斷，沒有逐項實跑，也沒跑整套測試。
