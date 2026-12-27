# reviewer-b 報告（整枝評議，專找漏洞）
行號以 worktree `21d8b1b` 為準。標「實測」的都用自己寫的 bats 在 `tests/helpers.bash` 的暫存專案做出來過，標「讀碼」的沒有跑。整套測試沒跑。波 1、波 2 報告寫過的不重複。

## 規格合規
由另一位核對。

## Important

**T1. 在 herdr 裡用子代理時，`dk-pending` 與 `dk-ship` 給領導的通知會整則消失，不留紀錄**（實測）
- 位置：`.dkbo/bin/dk-msg:106`（沒帶 `--as` 又寄給 leader → exit 2）。呼叫端是 `.dkbo/bin/dk-pending:111` 的 `notify_leader` 與 `.dkbo/bin/dk-ship:793` 的 `tell_leader`，兩支都在背景跑 `dk-msg leader "[DECISION] …"`，輸出丟進 `/dev/null`。
- 觸發：
  1. 領導在 herdr 裡（`HERDR_ENV=1`）跑子代理任務。
  2. 走 PR，`dk-ship` 的背景監看發現 CI 紅、有審查意見要分流、或等複審逾時；或有人在別處回答了待決項。
- 實際結果：
  - `dk-ship`：CI 紅與等複審逾時各做一次，`messages.log` 是空的，`process.md` 沒有 `undelivered`，也沒有桌面通知。領導照 run 篇等「監看通知」，會一直等下去。
  - `dk-pending answer`：決定本身有進 `process.md`（`pending-answer`），但通知沒送到，也沒記 `undelivered`。
  - 對照：同一情境的多窗格，訊息進 `messages.log` 並送到 pane。不在 herdr 裡的子代理任務，會記 `undelivered leader-login [DECISION]`。只有「在 herdr 裡用子代理」兩邊都沒有。
- 建議：
  - 兩個呼叫端先判任務模式，子代理就走「記 undelivered」那一支；或 `dk-msg` 在這個情況把整句寫進 `messages.log`，讓 `dk-resume` 的「未處理訊息」看得到。
  - `SUBAGENTS.md` 的限制補一句：這類通知叫不醒領導，要自己看 `dk-ship`、`dk-resume`。

**T2. 返工或複看撞上換 session，照指示重派之後那則 `[BUG]` 就不見了，沒修也能結波**（實測）
- 位置：`.dkbo/bin/dk-msg:320`（續不到就跑 `dk-resume` 照印的重派）、`.dkbo/lib/prompt.sh:37`（重派的提示只叫他讀 state 續作）、`.dkbo/SUBAGENTS.md:75` 起。
- 觸發：
  1. 波 1 的 backend 已交件（state 是 `done`），領導 `/clear`，再 `dk-resume`。
  2. 審查有 Important，領導跑 `dk-msg login-backend "[BUG] …"`：rc 0，log 記成已送，並警告可能續不到。
  3. 領導照印的跑 `dk-spawn backend --resume …`，開人、登記。
- 實際結果：
  - 新的人的提示裡沒有這則 `[BUG]`，也沒叫他看 `messages.log`，只說「從 state 檔續作，不要重做已完成的項目」，而 state 寫的是 `done`。
  - 他核對後回 `[DONE]`，快照被撤掉，`dk-wave-close` rc 0 並 commit。沒有任何地方說要把訊息再送一次。
  - 後面還有複看與 qa 可能擋到，但結波閘這一道分不出來。
- 建議（擇一，都很小）：
  - `dk-msg:320` 的警告、`dk-resume` 的重派行、`SUBAGENTS.md` 各補一句「重派並登記之後，把剛才那則再 `dk-msg` 一次」。
  - 或重派的提示多一句：先讀 `messages.log` 裡寄給自己的最後一則 `[TASK]`／`[BUG]`，那則還沒回就先做它。

**T3. 同一個 session 開第二個子代理任務，會默默把綁定換走；裁定記到別的任務，那個任務沒審也能結波**（實測）
- 位置：`.dkbo/bin/dk-task-new:295`、`.dkbo/bin/dk-resume:13`、`.dkbo/bin/dk-leader:227`，都是直接覆寫 `.sessions/<鍵>`，不看原本綁的是不是還沒結案的任務。
- 為什麼子代理模式才要緊：多窗格交棒後每個任務的執行領導各有自己的 pane。子代理是「同一個 session 接著跑」，一個 session 帶兩個任務就只有一個綁定，而文件沒有提。
- 觸發：
  1. cart 開著波、員工在跑；人又要做 login，領導在同一個 session 開 login、交棒、開波。`dk-task-new` 只印任務目錄，沒有提醒。
  2. login 的 dev 與 qa 交件，還沒派審查。
  3. cart 的審查結論回來，領導跑 `dk-process "review 1 verdict a: ok"`，沒有先 `dk-resume cart`。
- 實際結果：這一行寫進 login 的 `process.md`。接著 `dk-wave-close` 對 login 放行（rc 0）並 commit，login 一次都沒審過。`dk-process` 沒有印出寫到哪個任務。
- 建議：
  - 三處覆寫綁定前，若原本綁的是別的、還沒結案的任務，就在 stderr 印一行「這個 session 原本在跑 <A>，現在換成 <B>；回去先 `dk-resume <A>`」。只在子代理任務印，多窗格輸出不變。
  - `SUBAGENTS.md` 補一條：一個 session 一次只帶一個任務，要切換先 `dk-resume <短名>`。

## Minor
累積的 Minor 逐條判（合併前必修 1 條，其餘可留）：
- dk-resume 沒登記的成員 stderr 漏 No such file：可留。結果正確，只是難看（`.dkbo/bin/dk-resume:65`）。修 T2、T3 時會動到這支，順手改一行最好。
- 沒派成時訊息仍叫人 check herdr：可留。只是指錯方向，不會放過東西。
- hooks/dk-session 在 herdr 內仍呼叫 herdr：可留。已寫進 `SUBAGENTS.md` 的限制。
- 員工忘了 `--as` 寄給別的員工會被當成領導送的：可留。它會重設對方的交付狀態，後果是結波被擋，不是放行。
- 員工忘了 `--as` 跑 `--ack` 會記成領導的 ACK：可留。首段提示只教一種寫法，領導另外會收到子代理結束的通知。
- dev 送 `[FIXED]` 時 state 還是 working 沒提示：可留。結波閘會擋 state 不是 done 的人，只漏耗時統計。
- dk-leader --run 安裝中再跑一次會誤報：可留。`SUBAGENTS.md` 第 4 步已寫明不要再跑。
- dk-leader 先寫 DK_WORKTREE 後寫 DK_BASE：可留。要剛好斷在兩行之間；兩行對調就好，記 BACKLOG。
- 沒登記的審查員不擋結波：可留。已寫進 `SUBAGENTS.md` 的「結波」，清單也會標出來。
- `SUBAGENTS.md`「已交件」判準認不出剛指派還沒動手的人：**必修**。清對話後的領導只能靠這句決定要不要接回，跟 T2 是同一段、同一個情境，一起改成「最後一次派出或指派之後有他的 `[DONE]` 或 `[FIXED]`」。
- `SUBAGENTS.md`「等於停住」說重了：可留。意思偏保守，不會害人做錯。

新的 Minor：
1. `.dkbo/bin/dk-msg:314` — 子代理任務的領導在 herdr 裡開雜務之後，沒辦法用 `dk-msg` 送話給雜務員工（實測）。`dk-chore` 開得起來、員工的 `[DONE]` 也送得到領導，但 `dk-msg chore-it-1 "[TASK] …"` rc 1，說「不在 .panes（沒派過或已收掉）」，並在任務記一行 `undelivered`；綁多窗格任務時同一句送得到。run 篇的故障段正是教人這樣叫雜務 commit。會明白報錯，不列 Important。建議對 `chore-*` 走原本送 pane 的路，或寫進限制。

## 試過、沒有問題的
- 多 repo 子代理：開波、派工（工作目錄是成員自己那個 repo）、結波逐 repo commit、合併，走完一次；綁定與登記檔都清掉。
- 多 repo 交棒切到第二個 repo 時被殺：重跑會擋下並說明，不會當成已交棒；直接 `--abandon` 收得乾淨，兩個 repo 的分支與 worktree 都不留，還沒切的第三個也不報錯。
- 結波後換 session：沒接回之前 `dk-wave-open` 被擋；`dk-resume` 之後接得上。
- 佇列不會收編已存在的子代理任務：`dk-queue add` 遇到同短名的任務就拒絕（讀碼）。
- 多窗格與子代理兩種任務並存：模式只讀各自的 `.task.env`，結案只清指向自己的綁定（讀碼）。

## 波 3

結論：可以結波。Important 0 條，Minor 4 條。看的是 worktree 現況（還沒 commit 的波 3 改動），在自己新建的副本上實測；整套測試沒跑。

### 原本三條各重做一次
- **T1 已修好**（實測，herdr 內的子代理任務）
  - `dk-pending answer 1A`：整句進 `messages.log`，`process.md` 有 `undelivered`，`dk-resume` 的「未處理訊息」看得到；畫面多印一行請人到領導的 session 說一聲。
  - `dk-ship` 背景監看：CI 紅、等複審逾時各一次，都有整句、`undelivered` 與一則桌面通知。「有審查意見要分流」走同一個函式，只讀碼。
  - 多窗格對照：CI 紅照舊送到 pane，沒有多出別的輸出。
- **T2 已修好，但文字還有縫**（實測到提示與閘；沒有開真的子代理）：重派的提示會叫他去看 `messages.log` 的最後一則 `[TASK]`／`[BUG]`。`[BUG]` 之後、重派並登記之後還沒回話，`dk-wave-close` 都擋。縫見 Minor 1。
- **T3 照裁定修好**（實測）：`dk-task-new`、`dk-resume`、`dk-leader --run` 換綁時都會印「原本在跑 X，現在換成 Y」。它只提醒、不擋，看到提醒仍然不切回去的話，裁定還是會記錯任務；這是裁定接受的範圍。

### Important
無。

### Minor
1. `.dkbo/lib/prompt.sh:39` — 重派提示只叫他看「最後一則」，而且用「那則之後你還沒回過 leader」判斷，照字面做會漏掉兩種情況。
   - 連續兩則 `[BUG]`（例如兩位審查員的意見分開轉），之後才發現續不到人而重派：提示只指到第二則。他修完第二則回 `[FIXED]`，`dk-wave-close` rc 0，第一則沒人做（紀錄與閘實測）。
   - `[BUG]` 之後他先問過 `[QUESTION]`，再換 session 重派：照字面他「已經回過」，可以直接回 `[DONE]`，`dk-wave-close` 也是 rc 0（同上）。
   - 不列 Important：真的員工會不會照字面漏做，我沒有實測；`messages.log` 裡幾則就在一起；返工後還有複看這一道。
   - 建議改這一句，成本很低，最好這波順手改：「你最後一次 [DONE] 或 [FIXED] 之後，寄給你的每一則 [TASK]、[BUG] 都還沒做完，先做」。`SUBAGENTS.md`「清對話」節的同一句一起改。
2. `.dkbo/bin/dk-pending:65`（`add` 的通知）— PR 變成可以合併時，子代理任務沒有桌面通知（實測）。
   - `dk-ship` 監看的結論是 `ready` 時會建待決項。子代理任務的 `add` 只把「待決 1 — …」印到 stderr，在背景監看裡就是寫進 `ship.log`，沒有人會看到。多窗格同一情境有桌面通知；子代理的 CI 紅、逾時也有。
   - 待決項本身有建，`dk-pending` 與 `dk-resume` 看得到，所以不列 Important。這是波 1 就有的行為，不是波 3 帶進來的，但跟 T1 同一類。
   - `SUBAGENTS.md` 寫 PR 的結果「仍走 herdr」發桌面通知，跟這一種結果不符。
   - 建議：`pr_conclude` 的 `ready` 在子代理任務補一次 `notify`；或在 `SUBAGENTS.md` 寫明這一種只進 `dk-pending`。
3. `.dkbo/bin/dk-leader:254` — 在子代理任務的領導 pane 裡替另一個多窗格任務跑 `--run`，會刪掉這個 pane 的綁定，而且不提醒（實測）。
   - 重現：pane 綁著 login（子代理），跑 `dk-leader pan --run`。之後 `dk-process` rc 1「no task bound to this pane」。
   - 會明白報錯，`dk-resume login` 就接回來，不會記錯任務。原本就有的行為，backend-fix 也寫在疑慮裡。
   - 建議：只在綁定內容就是這次交棒的任務時才刪。
4. `.dkbo/bin/dk-leader:135` — `--no-worktree` 的任務，`.repos` 列的「worktree」就是專案主樹，訊息卻叫人「刪掉它列的 worktree」（實測：手動清空 `DK_WORKTREE` 造出中斷狀態，再跑一次看到訊息）。
   - 要剛好斷在寫完 `.repos`、還沒寫 `DK_WORKTREE` 之間，機會很小；波 3 只改了這句的前半，刪除的指示原本就有。
   - 建議加半句「（列的是專案主樹就不要刪，只刪 .repos）」。

### 試著繞過、沒有問題的
- 並行（實測）：15 個 `dk-pending answer` 與 15 個員工的 `dk-msg` 同時寫，`messages.log` 剛好 30 行、沒有斷行或混行，`undelivered` 15 行。`dk_sub_tell_leader` 不加鎖，但一次只 append 一短行。
- 領導收到的紀錄（實測）：跑 `dk-msg --ack` 之後就從「未處理訊息」消失。ack 之前 `dk-msg` 只提醒，照樣能送。`dk-metrics` 的「送不到」會多算 1，符合字面。
- 任務已結案：`dk-pending` 與 `dk-ship` 寫入前都先看 `.panes`，結案的不寫（讀碼）。看完到寫入之間剛好結案的空檔，多窗格原本也有。
- `dk-pending` 多印的那行不會被當成資料：會讀 `answer` 輸出的只有 `dk-boss`，它原樣加前綴印給人看（讀碼）。
- 綁定提醒誤報：重跑同一個任務的 `--run`、舊任務已刪掉，都不出聲（實測）；兩邊都是多窗格不出聲（讀碼）。
- 換綁後把新任務結案：綁定清掉，`dk-process` 會明白報錯，不會記到舊任務（實測）。
- `DK_BASE` 改成先寫：斷在 `DK_WORKTREE` 之前，重跑會擋下並說明（實測，用清空 `DK_WORKTREE` 模擬）。多窗格交棒正常（實測）。
