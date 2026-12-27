# lightroute-reviewer-b 報告（波 1，專找漏洞）

## 規格合規
由另一位核對。我順手確認到的缺口只有一條：❌ AC5「記錄檔不見」在走 PR 交付的專案擋不住（見 Important 1）。

領導問的兩處：
1. 輕量收尾：記錄檔在的時候，沒找到能繞過的路（沒審過、還有必改、測試紅、碰危險檔、審後又 commit、`--skip-tests`、`--allow-risk` 都擋）。記錄檔不見的時候有一條，見 Important 1。
2. `dk_worker_ended`／`dk-subagent-mark`：標記的寫與清沒找到錯，查不出時都偏向「還在跑」。有一個很窄的誤判空窗，見 Minor 1。

## Important
1. **記錄檔不見時，沒審過也能合併**（`.dkbo/lib/light.sh:33`、`.dkbo/bin/dk-chore-close:75-87`）
   - 原因：`dk_light_lost` 靠兩處認輕量雜務，一是雜務檔的「輕量：」行（員工可改），二是 INDEX 那一列的絕對路徑。但有設 `DK_PR_BASE` 時，任何一件雜務收尾都會跑 `dk_scrub_home`（`dk-chore-close:369`），把 INDEX 的專案根換成 `<專案根>`，第二處就比不中。家目錄底下的專案同理會換成 `~`。
   - 觸發（條件要全中）：INDEX 被換過；`.sessions/chores/<agent>` 不見（如 `git clean -x`）；員工改寫了雜務檔，留著「成員：」與 branch，沒有「輕量：」，並寫了 `status: done`。然後跑 `dk-chore-close <agent>`。
   - 後果：走舊雜務路徑，沒審、沒測就合併。已重現：印 `merged a2947d0`，檔案進了主分支。同樣步驟但 INDEX 沒換過就會擋。
   - 機會不高，但這正是第二處要防的情況，而且本倉就設了 `DK_PR_BASE`。
   - 建議：INDEX 改比不含專案根的尾段（`tasks/_chores/<日期>/<檔>`）；或舊路徑只要有 `chore/*` 分支、又查不到記錄，就只准 `--abandon`。
2. **同時派兩件同角色的輕量雜務（子代理模式）會共用一個名字，前一件的記錄被蓋掉**（`.dkbo/bin/dk-chore:77`、`:118`、`:154-156`）
   - 原因：挑編號、查撞號、寫記錄之間沒有鎖。編號邏輯是舊的，多窗格還有 herdr 擋同名；子代理模式沒有這一層。
   - 觸發：領導在同一輪平行跑兩次 `dk-chore frontend "…" --light --workers subagents …`。同時起跑 10 次，10 次都撞。
   - 後果：兩次都 exit 0，兩份 Agent 參數都叫人讀同一份 `dev.dispatch.md`，內容是後寫的那件。於是兩位在同一個 worktree 做同一件事，另一件沒人做，worktree 與分支沒有記錄可收；兩位的 `[DONE]` 同名，也分不出是誰的。
   - 建議：挑編號到寫好記錄用一把 flock 包起來，或用 `mkdir`／`set -C` 佔位，撞到就換下一號。
3. **`dk_light_set` 同時跑會把執行記錄寫壞，之後收不了尾**（`.dkbo/lib/light.sh:16-25`）
   - 原因：暫存檔固定叫 `rec`／`rec.new`，沒有鎖。一邊把 `rec` 搬走時，另一邊的 `grep … || true` 把讀不到當成空的，只寫進自己那一個鍵。
   - 觸發：平行跑 `dk-chore --agent-id X …` 與 `dk-chore --agent-id X-rv …`。`dk_light_stopped` 會一次列出兩位都沒記 id，領導很可能這樣補。收尾正在測試時跑 `--fix` 或 `--agent-id` 也會碰到。
   - 後果：同時跑 60 次有 41 次掉資料，其中多次整份只剩一行 `rid=…`。`light=1` 與 `file=` 都沒了，`--review` 說不是輕量雜務；子代理模式的 `dk-chore-close` 改要 herdr 而 exit 1，帶 `--abandon --stopped` 也一樣，只能手動清。這條是擋住、不會誤放行。
   - 建議：整支用 flock，暫存檔用 `mktemp`，`grep` 只容許 exit 1（沒有符合的行），讀檔失敗就回 1。

## Minor
（本任務沒有累積的 Minor 要判。）
1. `.dkbo/lib/workers.sh:30-40` 誤判成已結束的窄空窗：員工還在做第一件時領導送 `[TASK]`，他接著為第一件回 `[DONE]` 並停下，之後才被 `SendMessage` 叫醒。從叫醒到他第一次用工具之前，`dk-wave-close --agent` 不會叫人先停（用手寫標記模擬重現）。`SUBAGENTS.md` 只寫了「不經 `dk-msg`」那一種，建議補一句。
2. `.dkbo/lib/light.sh:132` 開頭的重疊判斷看不懂 `[[:alpha:]]`：`--files '.dkbo/bin/dk-shi[[:alpha:]]'` 能派出去（已重現），註解卻寫「不會漏」。`--review` 與收尾用真實差異再判，仍會擋。建議 `dk_light_files` 直接拒收 `[:`。
3. `.dkbo/bin/dk-chore-close:280-286` 記錄檔不見、多窗格、`--abandon` 時，查不到 `rpane`，只關做的人的 pane；審的人留在已刪掉的 worktree 裡，也沒提醒（看碼判斷；假 herdr 的紀錄裡只有一次 `pane close`）。
4. `.dkbo/lib/light.sh:441` `tests=紅…` 只有合併成功才會改掉。測試紅、修好、複看又有必改時，`--fix` 仍附上舊的測試 log，會誤導做的人。

## 測試
### 紅
不適用: 審查，沒有寫測試。
### 綠
- `tests/lib/bats-core/bin/bats tests/unit/61_light.bats tests/unit/62_subagents_gap.bats`：51 條全綠。沒跑整套，也沒跑其他測試檔。
- 重現用 mktemp 的拋棄式專案，呼叫 worktree 現在的腳本：Important 1–3、Minor 1–2 都實際跑出來。正常走完一條（做、審、收尾）可以合併。
- 停下標記用測試的假輸入與手寫標記試，我沒有另用真的 Agent 工具跑。
- worktree 沒有留檔，`git status` 前後都是 52 項。暫存留在 `/tmp/rvb.B9sp` 與一份 `/tmp/rvt.*`（worktree 的副本），另有測試專案的 `/tmp/tmp.*`；刪除指令帶萬用字元被 guard 擋下，沒有再刪。

## 疑慮
- 重點放在輕量路線與子代理判定。`tests/run.sh --parallel`、`dk-task-close`、`dk-review` 系列只讀過差異，沒有實際試；文件只看了一部分。
