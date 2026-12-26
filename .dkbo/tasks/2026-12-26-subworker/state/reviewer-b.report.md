# reviewer-b 報告（波 1，專找漏洞）
## 規格合規
由另一位核對。

## Important
1. **`dk-leader --run` 被中斷後，重跑會假裝成功，任務卡死** — `.dkbo/bin/dk-leader:128`（成因在 `:188`、`:197`、`:205`）
   - 觸發：`.repos` 在切 worktree 之前就寫好，`DK_WORKTREE` 要等依賴鉤子跑完才寫。中間被砍就停在一半。子代理模式的領導是用 Bash 工具前景跑這支，指令逾時就會被砍，`pnpm install` 這類鉤子很容易撞到。
   - 後果：重跑只看 `.repos` 在不在，印「已備好（worktree ）」、exit 0。接著 `dk-wave-open 1` 說尚未實體化、叫人再跑 `dk-leader --run`，兩邊互指，沒有出路。多 repo 時，還沒切的 worktree 也不會補切。
   - 已重現：`DK_SETUP_CMD="sleep 8"`，第 4 秒砍掉，重跑 exit 0，wave-open exit 1。
   - 多窗格也只看 `.repos`，這個弱點本來就有；但這條捷徑是這次新加的，而且會回報成功。
   - 建議：捷徑加驗 `DK_WORKTREE` 非空、`.repos` 每一列的 worktree 都在；不成立就收掉半成品重切，或報錯並寫明怎麼收。補一條中斷後重跑的測試。
2. **員工忘了帶環境變數，就能做只准人或領導做的事** — `.dkbo/bin/dk-msg:109` 只擋了 `dk-msg leader`；`.dkbo/bin/dk-pending:88`、`.dkbo/bin/dk-ship:42` 都把「`DK_AGENT` 是空的」當成不是員工，`.dkbo/hooks/dk-guard:426` 也不擋
   - 觸發：子代理跑 `dk-pending answer 1A` 或 `dk-ship push "…"` 時沒先貼派工檔那段 export。多窗格的 pane 一定有 `DK_AGENT`，所以這是子代理模式才有的洞。
   - 後果：員工可以替人回待決事項、授權（`grant`）；`dk-ship` 的 push、pr-merge、deliver 也不再認得出他是員工。
   - 已重現：同一條 `dk-pending answer 1A`，帶環境變數 exit 2，不帶則印「已記下 1A」、exit 0。`dk-ship push` 不帶時越過員工檢查，停在後面的「沒有 upstream」（夾具沒設，沒有真的推出去）。guard 對帶 `agent_id` 的 `dk-pending answer`、`dk-ship push`、`dk-task-new --gate1` 都 exit 0。
   - 同一個洞：不帶身分跑 `dk-msg <別的員工> "[TASK] …"` 會記在領導名下，並清掉對方的交付標記（已重現記錄那一半）。
   - 建議：在 guard 擋。hook 輸入有 `agent_id` 就確定是子代理，不靠員工自律；擋 `dk-pending answer|grant|drop`、`dk-ship`、`dk-queue`、`dk-task-new`、`dk-task-close`、`dk-wave-open|close`、`dk-spawn`、`dk-leader`。沒信任的資料夾 guard 不跑，SUBAGENTS.md 要寫明這個殘留風險。
3. **換人或重派時，舊的子代理沒停，也沒人提醒去停** — `.dkbo/bin/dk-spawn:113-124`、`:211`
   - 觸發：舊人還在跑時 `dk-spawn … --handoff` 或 `--resume`。多窗格會關掉舊 pane；子代理模式只改名單，process 卻照記 `closed old pane subagent`。`dk-wave-close --agent` 有印「要由你停掉它」，這裡沒有，SUBAGENTS.md 的重派段落也沒寫。
   - 後果：兩個人用同一個身分、同一個 state 檔、同一個 worktree 同時寫。舊人的 `[DONE]` 會算成新人交件，波可能拿半成品去審。
   - 已重現：`--handoff` 之後舊人寫 `status: done` 再送 `[DONE]`，exit 0，當場記 `dev-done wave 1 (1: backend)`；`--handoff` 的輸出沒有任何停手提示。
   - 建議：重派時若有舊的 agent-id 就印出來，要領導先停掉它再派；SUBAGENTS.md 補一句。`dk-wave-close --force` 清名單時也印同一句。

## Minor
1. `.dkbo/lib/common.sh:120`、`.dkbo/bin/dk-task-close:630`：沒有 `HERDR_PANE_ID` 也沒有 `CLAUDE_CODE_SESSION_ID` 時，大家共用 `.sessions/none`。實測連開兩個任務，後一個蓋掉前一個的綁定，前一位接下來的指令會打到別人的任務。人在普通終端機跑 `dk-resume <短名>` 也會寫它；從別的 session 結案時不會清。AC8 明定有 `none`，所以列 Minor；建議子代理任務拿不到 session id 時直接報錯，或至少結案時一起清。
2. `.dkbo/lib/workers.sh:165-198`：主樹警告不記 HEAD。開波後直接 commit 進主樹的檔不會列出（已重現：同時有未追蹤檔與新 commit，只列出前者）。backend-disp 的疑慮與 SUBAGENTS.md 都已寫明。快照多記一行 HEAD、結波時比對並警告，就能補上。
3. `.dkbo/lib/workers.sh:122-128`：已交件的 dev 若被 `dk-wave-close --agent` 移出名單，這一波不會再記 `dev-done`（照程式讀的，沒實測）。不擋結波，只影響時間表與「叫 qa」提醒。
4. `.dkbo/bin/dk-wave-open:14`：訊息寫「切 worktree、開 tab 並交棒」，子代理任務不開 tab。

## 測試
沒有跑專案的測試檔。重現用的腳本在 `/tmp/rvb`，借 `tests/helpers.bash` 在 mktemp 夾具裡跑；沒有改 worktree、主樹或它們的 git 狀態。沒有起真的子代理，也沒驗真的 Claude Code 會不會載入定義檔的 hook（波 2 的 AC12）。
