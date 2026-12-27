## 規格合規
由另一位核對。

審的是 worktree 未 commit 的現況（起點 04a619a）。下面標「實測」的都用自己寫的 bats 在 `tests/helpers.bash` 的暫存專案裡做出來過；標「讀碼」的沒有跑。整套測試沒跑。

## Important

**I1. 整波 `dk-wave-close` 清掉所有 agentId 又不提醒，還在跑的舊子代理會冒充下一波的同名成員**（實測）
- 位置：`.dkbo/bin/dk-wave-close:210`（`rm -f "$subreg/$agent"; … continue`）、`:214`（清空 .panes）；收訊端 `.dkbo/bin/dk-msg:84` 的下一行只比 agent 名。
- 觸發：
  1. 波 1 的 backend 交件，領導用 `dk-msg` 送 `[BUG]`，他又動起來，但 state 還是舊的 `status: done`。
  2. 領導跑 `dk-wave-close`：放行（rc 0），只印 `closed 3`，沒有任何「還在跑」的提醒。此後 `.sessions/` 與任務資料夾都找不到他的 agentId，不能照紀錄 TaskStop。
  3. 開波 2，重派同名的 backend（`sub:-`，根本還沒開）與 it，it 交件。
  4. 波 1 的舊 backend 這時才做完，寫 `state/backend.md`、改 `src/api/a`、送 `--as login-backend [DONE]`。
- 實際結果：rc 0；process 記了 `dev-done wave 2`；接著 `dk-wave-close` 過了「全員 done」，把舊子代理寫的檔當成波 2 的產出 commit。真正的波 2 backend 一行都沒做。
- `--force` 收掉做到一半的人也走同一條路，而且是更常見的情況（讀碼）。
- 多窗格沒有這個問題：同一步會關 pane，人就停了。`--agent` 那條路有印提醒（`:25`），整波這條漏了。
- 建議：
  - 清列之前把每位的 `<agent> <agentId>` 印出來，請領導先 TaskStop；`.blocked/<agent>.redispatch` 還在且內容等於目前 state（指派後還沒回覆）的，直接列為 `not done` 擋下。
  - `dk-msg --as` 對第二欄還是 `sub:-` 的成員至少警告「還沒登記」。要真的分得出新舊兩位，得在每次派工的提示裡放一個不同的記號。

**I2. `dk-msg` 教人用 `dk-spawn … --resume` 重派，對 reviewer 是錯的路，會蓋掉前一輪報告**（實測）
- 位置：`.dkbo/bin/dk-msg:315`、`:320`。同一件事 `dk-resume` 的 `respawn_hint` 給的是另一條路（reviewer 先 `--agent` 關掉再補派）。
- 觸發：計畫審查第 1 輪 p1 交了報告並裁定 → 領導 `/clear` 或換 session → `dk-brief-review --recheck`。`dk-msg` 回 0 並警告「失敗就 dk-spawn <角色> [別名] --resume 重派」→ 照做 `dk-spawn reviewer p1 --resume`。
- 實際結果：
  - 新的 p1 拿到第 1 輪切片 `briefs/reviewer-p1.md`，不是 `reviewer-p1.r2.md`。
  - 報告路徑是 `state/reviewer-p1.report.md`，也就是第 1 輪那份，會被蓋掉。收斂判斷會讀各輪報告，第 2 輪的報告則永遠不會出現。
  - 檔位從 L（opus/medium）掉到預設的 M（sonnet/high）。
- 對 dev 也會掉檔位：這句沒帶原本的 `--tier`／`--model`／`--effort`，L 檔的人會變 M 檔（讀碼：`tier` 預設 M）。
- 建議：兩處都改成「跑 `dk-resume <短名>`，照它印的那一行重派」，只留一份指路。

## Minor
- `.dkbo/bin/dk-msg:105`：員工忘了 `--as` 只有寄給 leader 才被擋。寄給別的員工會被當成領導送的（實測）：rc 0，log 記 `leader-login -> login-backend [BUG]`，並刪掉 backend 的交付標記與 `wave-1.devdone`。`roles/qa.md:13` 寫的正是 `dk-msg <dev> "[BUG] …"`，全靠首段提示蓋過它。契約 C4 只要求擋寄給 leader 的，所以列 Minor；建議輸出第一行寫明「這是領導專用的寫法；你是員工就改用 --as 寄給 leader」。
- `.dkbo/bin/dk-msg:99`：員工沒帶 `--as` 跑 `--ack` 會記成領導的 `[ACK]`（實測），`dk-resume` 的「未處理訊息」因此清空，領導會漏看。建議子代理模式下把這件事寫進首段提示。
- `.dkbo/bin/dk-msg:209`：dev 送 `[FIXED]` 時 state 還是 working，rc 0、沒有提示，之後補寫 done 也不會再記 `dev-done`（實測）。多窗格有守望會補上，子代理沒有。只影響耗時統計；建議比照 `[DONE]` 退回，或至少提醒。
- `.dkbo/bin/dk-leader:135`：第一次 `--run` 還在跑依賴安裝時再跑一次，會說「上一次中斷」並教人刪 worktree、分支與 `.repos`（實測，鉤子 `sleep 3`）。第一次其實活得好好的，照做就刪掉它正在用的 worktree。安裝久、領導以為卡住時會碰到。建議加鎖，或訊息先請人確認上一次真的不在跑。
- `.dkbo/bin/dk-leader:200`：先寫 `DK_WORKTREE` 再寫 `DK_BASE`，而 `:135` 只驗 `DK_WORKTREE`。剛好斷在兩者之間時，重跑會說已交棒（實測，手動清空 `DK_BASE`）；`dk-task-close` 的 `sync_eligible` 看到空的 `DK_BASE` 會跳過接主分支與重測（讀碼）。機率很低，兩行對調、或兩個鍵都驗就好。
- `.dkbo/hooks/dk-session:176`：領導在 herdr 裡用子代理、`/clear` 之後，這支 hook 仍會呼叫 herdr（讀碼；backend-task 自己也列為疑慮），與「一次都不呼叫」不符。不在波 1 所有權，至少要寫進限制。

## 複看
看的是修完後的 worktree 現況。重現步驟與下面的情境都在暫存專案實測；另外單跑 60 一檔，全綠。整套沒跑。

**結論：原本 3 條都修到了裁定的範圍；新的閘還有一條繞得過去，Important 1 條。**

### 原本 3 條
- I1（整波結波）：✅ 照原步驟做，`[BUG]` 之後 `dk-wave-close` 改成 rc 1，指名 `login-backend`「最後一次指派之後還沒再交件」。`--force` 放行，且先印出三位的 agentId。舊子代理在波 2 冒充 `[DONE]` 後結波，因新的那位沒登記而被擋。
- I2（重派指示）：✅ `dk-msg:315`、`:320` 都改指 `dk-resume <短名>`，不再出現 `--resume`。
- a 的 Important 2（`worktree: false` 的工作目錄）：✅ 有 worktree 的任務派 pm，提示寫的是主樹。

### Important
**R1. 剛派或剛重派、還沒做完的人，會因為 state 檔留著舊的 `done` 而過閘**（實測兩種）
- 位置：`.dkbo/bin/dk-wave-close` 的 gate 0 只比 `.blocked/<agent>.redispatch`。那是 `dk-msg` 的 `[TASK]`／`[BUG]` 才寫的；`dk-spawn` 寫的是 `.blocked/<agent>.spawn`，沒有比。
- 情境一（換人接手）：
  1. 波 1 全員交件，`review 1 verdict a: important 1` 已記。
  2. `dk-spawn backend --handoff 修不好`，登記好 agentId，新的人開始改檔、還沒交件。
  3. `dk-wave-close` 回 rc 0，把改到一半的檔 commit 成 `wave 1`。裁定行早就有了，所以裁定閘也擋不住。`--resume` 走同一段程式（讀碼）。
- 情境二（跨波同名）：波 2 剛派出 backend、it、qa 並登記，一個字都沒寫，state 還是波 1 的 `done`。裁定記了 skipped 之後 `dk-wave-close` 回 rc 0，三位全被當成做完。
- 後果與 I1 相同：半成品進 commit，人還在跑。領導裁定要擋的「指派後沒再交件」，派工與重派也是指派。多窗格的 gate 0 本來就有同樣的盲點，但它會關 pane，人就停了。
- 建議：同一個判斷把 `.spawn` 也比進去（內容等於目前 state 就算還沒交）。`round_answered` 收到 `[DONE]`／`[FIXED]` 時本來就兩個檔一起撤，所以「核對後沒有要改」的人不會被誤擋。60 補這兩個情境。

### 其他試過的情況
- 多窗格：手動放一份相同內容的 `.redispatch`，照舊 rc 0，不印清單。沒有影響。
- 只有審查員、沒開波：不帶 `--force` 照舊被「no wave open」擋；`--force` 印清單後收掉。
- 審查員收到 `[TASK] 複看` 還沒回就結波：擋下。他回 `[DONE]`、state 一字沒改：放行。

### Minor
- 沒登記的審查員與 pm 不擋（只擋本波波次表的成員），清單只印「沒登記 agentId」。審查員別名每波都從 a 重來，上一波還在跑的 `reviewer-a` 仍可能蓋掉下一波同名的報告。領導看得到清單，不列 Important。
- 新的同名成員登記之後，舊子代理送的 `[DONE]` 仍會算在新的人頭上。這是裁定「不做每次派工不同記號」留下的已知風險，建議寫進 SUBAGENTS.md 的限制。

## 複看 2
只看 R1（`.dkbo/bin/dk-wave-close:52` 現在 `.redispatch` 與 `.spawn` 兩份快照都比）。都在暫存專案實測。

**結論：R1 已修好，Important 0 條，沒有新的 Minor。**

- 情境一（換人接手）：✅ `dk-spawn backend --handoff` 登記後改到一半就結波，rc 1，指名 `login-backend` 還沒交件，沒有 commit。改用 `--resume` 重派 backend、qa 也一樣擋下。
- 情境二（跨波同名）：✅ 波 2 剛派出 backend、it、qa，state 還是波 1 的 `done`，rc 1，三位都列出來。
- 重派後核對沒東西要改、state 一字不動直接 `[DONE]`：✅ 不誤擋。dev（重派、跨波各一次）與 qa（重派後、跨波各一次）都試過，全員回覆後結波 rc 0。
- 只有 `.spawn`、沒有 `.redispatch` 時比對照樣成立（上面兩個情境就是）。
- 多窗格：派出時 state 就是 `done` 的情況照舊 rc 0，沒有受影響。

整套沒跑。
