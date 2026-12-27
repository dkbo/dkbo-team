# reviewer-a 報告（波 2，文件與測試 25、61）
審的是 `waves/2.diff` 與 worktree 現況。標「實測」的都在暫存副本用 `tests/helpers.bash` 的假專案做過。25、61、42、04 在副本全綠；整套沒跑（領導在跑）。

## 規格合規
只逐條判本波負責的。AC1–AC4、AC6–AC9 是波 1 判過的程式，這裡只核對文件寫的跟它們一致。
- ✅ AC5：`tests/unit/61_workers_flow.bats` 走完合併、`--abandon`、`--auto` 退回、人在 herdr 裡、PATH 沒有 herdr 五條，替身零次；`dk-resume`、`dk-pending add`、`dk-status --json`、`dk-metrics`、`dk-timeline` 都在流程裡
- ✅ AC9（三條路的外洩與綁定檢查）：61 第 1–3 條，含 `/clear` 之前那個 session 的綁定
- ✅ AC10：61 兩波都過閘並 commit；四道閘各紅各綠在 60（波 1 已判）
- ❌ AC11：檔案、指路句、差別表、限制清單逐項都在，指令、旗標、紀錄字樣跟程式對得上；缺的是 `/clear` 接回方式會讓人白做工，見 Important 1
- ✅ AC12：小檔格式對；條數 22＋27＋9＋11＝69，與四個檔的 `@test` 數相符
- 不判：AC13（領導做）、AC14（領導跑整套）

全域約束：✅ 改動都在所有權內；LEADER、plan、run 行數沒超過；新檔沒有 email、session id、環境編號、家目錄路徑；沒查過的事（`/clear` 後續傳、雲端從頭跑到合併）都標了沒實測。

## Important
1. `.dkbo/SUBAGENTS.md:76`、`:80`（`.dkbo/LEADER.md:30` 的「照它逐位印的接回員工」同）— 照文件清對話，會把已經交件的人全部重派一次。
   - `:80` 教人等這一輪收完再 `/clear`。但只要還沒結波，`dk-resume` 對每一位都印「session 不同 → 重派」，不看他是不是已經交件；`:73` 說照印的做，`:76` 說照它印的重派，沒有例外。
   - 實測：波 1 的 dev、qa、兩位 reviewer 都交件、裁定也記了 → 換 session → `dk-resume`。
     - 什麼都不重派，直接 `dk-wave-close`：rc 0，正常 commit。
     - 照印的那幾行做：dev 重派後被判「還沒交件」，reviewer 補派成新別名 c，結波 rc 1，還要求裁定多交代一位 c。等於整波重做、重審一次。
   - 建議補一句：已經交件（state 是 `done`、`messages.log` 有他的 `[DONE]`）的人不用重派，照常審查、裁定、結波；只有工作做到一半、或還要再送訊息給他（返工、複看）的人才重派。LEADER 那句可以不動，指到這裡就好。25 的「清對話」那條加一個對應的關鍵句。
   - 程式照契約印，本波不必改；要不要讓 `dk-resume` 對已交件的人改印別的字，可記 BACKLOG。

## Minor
1. `.dkbo/SUBAGENTS.md:52` — 沒寫整枝評議完要逐位 `dk-wave-close --agent <agent>` 收掉 reviewer。實測：不收就 `dk-task-close`，rc 1，訊息叫人「run dk-wave-close first」；照跑又被擋（no wave open），只剩 `--force`。`--force` 收完後結案（含 `--auto`）正常，所以不列 Important。run 篇本來也沒寫，但這篇第 2 步對計畫審查有寫，這裡補一句即可。
2. `.dkbo/SUBAGENTS.md:73` — 「跑別的 `dk-*` 會看到 `not running inside herdr`」只對一部分。實測換 session 後：`dk-msg` 是這句，`dk-spawn`、`dk-wave-close`、`dk-task-close` 用同一個檢查；`dk-wave-open`、`dk-review-pack`、`dk-brief-review`、`dk-process`、`dk-tier`、不帶短名的 `dk-resume` 印的是 `no task bound to this pane`。兩句都寫上。
3. `.dkbo/SUBAGENTS.md:85` — 叫人額度用完就 `dk-kind down claude`，沒寫後果與怎麼解除。這個模式只有 claude，實測標了之後 `dk-review` 一位都派不出，`dk-spawn --kind claude` 被拒；而 `dk-resume` 印的重派行正好都帶 `--kind claude`。沒給 `--until` 就猜 5 小時。補一句「恢復後 `dk-kind up claude`」。
4. `.dkbo/SUBAGENTS.md:14`、`:17` — 「缺一項 `dk-task-new` 就停下」對第二項不全對：在 herdr 的 pane 裡沒有 `CLAUDE_CODE_SESSION_ID` 也會放行，綁在 pane 上（讀 `lib/workers.sh` 的 `dk_bind_key`）。
5. `.dkbo/SUBAGENTS.md:49` — 續傳只舉 `[TASK]`、`[BUG]`、`[DECISION]`，沒提回答員工 `[QUESTION]` 用的 `[ANSWER]`，它一樣走這條路。
6. `tests/unit/25_docs_workers.bats:41` 起 — 這一檔驗的是字在不在，意思改反多半照綠。實測五種改法只有「`--force` 之後才 TaskStop」變紅；下面四種 11 條全綠：
   - qa、審查「不必等 dev 全員完成」
   - `settings.local.env`「也算數」
   - `dev-done`「不用等它」
   - `dk-wave-close --agent` 改成不存在的 `--member`
   最值得補的是旗標：已經驗了每支 `dk-*` 存在，可以再把文件裡 `dk-xxx --flag` 的旗標拿去對該支腳本。其餘把關鍵句連著否定詞一起比就好。
7. `tests/unit/61_workers_flow.bats` 守得住。我另外改壞九處，七處轉紅：交件不記 `dev-done`、指派不重設、`dk-resume` 一律當同一個 session、它印錯旗標、結案不清登記檔、`dk-pending` 與 `dk-brief-review` 偷叫 herdr。沒轉紅的兩處（提示少了 `--task`、重派不清交付標記）由 60 第 8、14 條守住，不用補。

## 複看
只看修復輪的改動：`.dkbo/SUBAGENTS.md`、`.dkbo/CLOUD.md`、`.dkbo/README.md` 疑難排解那行、25、`changes/`。行號以複看當下的 worktree 為準。暫存副本跑 25、42、04 共 45 條全綠；整套沒跑。

**結論：原本各條都改對了，Important 0 條，新 Minor 2 條。**

- ✅ Important 1：`SUBAGENTS.md`「清對話」寫明已交件的人不用重派、`dk-resume` 照樣會印重派但那一行不要照做，並列出哪些人才要接回。跟我上次實測的行為一致。25 第 8 條守住，把那句改反會紅。AC11 改判 ✅。
- ✅ Minor 1：第 13 步補了整枝評議的指令與逐位 `dk-wave-close --agent`，25 驗順序。
- ✅ Minor 2（與 qa 的 BUG 1）：兩句錯誤訊息都寫了，`.dkbo/README.md` 同步，25 也對 `lib/common.sh` 比對字樣。
- ✅ Minor 3：`dk-kind down claude` 的後果、`--until`、`dk-kind up claude` 都寫了。
- ✅ Minor 4、5：herdr 裡綁 pane、不在 herdr 才需要 session id；`[ANSWER]` 補上。
- ✅ Minor 6：新增旗標比對。我把 `--agent` 改成 `--member`（全部改、只改一處各試一次）、`dk-review --task` 改成 `--whole`，都轉紅。
- ✅ `CLOUD.md:150` 起：「已驗證」那句與實跑留下的紀錄相符（一波、從計畫審查到本機合併；那台裝了 herdr，複看當下也沒有 server 在跑）。接回、push、PR 仍標未驗證。
- ✅ `changes/`：22＋27＋9＋12＝70，與四個檔的 `@test` 數相符。

### Important
無。

### Minor
1. `.dkbo/SUBAGENTS.md` 的「清對話」一節 —「已經交件」的判準（state 是 `done`，`messages.log` 有他的 `[DONE]`）認不出兩種人：剛收到 `[BUG]` 還沒動手的，與跨波同名、剛派出還沒寫 state 的。這時 state 與 `[DONE]` 都是舊的，照判準會當成不用重派。結波閘會擋下（還沒交件），不會放過半成品，只是領導會白等，所以列 Minor。改成「最後一次派出或指派之後有他的 `[DONE]` 或 `[FIXED]`」就準了。
2. `.dkbo/SUBAGENTS.md` 的「沒有守望」一條 —「這種任務等於停住」說重了一點：上次實測，不帶 `--kind` 的 `dk-spawn` 只警告、照派。前半句「reviewer 一位都派不出去、`--kind claude` 被拒」是對的。可以不改。
