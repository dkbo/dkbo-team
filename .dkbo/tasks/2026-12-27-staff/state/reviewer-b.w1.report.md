# 波 1 審查 b：找漏洞
做法：讀差異包與現在的工作樹，再把工作樹複製到暫存區，用假 herdr 寫探測用的 bats 實跑。標「實跑」的都重現過，其餘是讀碼判斷。整套測試與 shellcheck 沒跑（由領導跑）。

## 規格合規
逐條核對由 reviewer-a 負責，這裡只寫找漏洞時碰到的：
- AC1 ✅、AC2 ✅、AC4 ✅、AC6 ✅、AC8 ✅、AC10（程式部分）✅：沒找到繞得過去的路。
- AC3 ✅ 正常流程沒有叫 herdr；例外見 Minor 4（`--gate1 --auto` 停下時）。
- AC5 ❌ `--resume` 派出去的派工單在兩種情況下是錯的（Important 1、2）。
- AC7 ❌ `dk-msg` 印的重派指示對審查員是錯的（Important 1）；重派後 `dev-done` 會記錯（Important 2）。
- AC9 ✅ 記錄與補讀正確；測試有環境相依（Minor 1）。
- AC11、AC12 不在這一波。

## Important
1. **換 session 後照 `dk-msg` 的提示重派審查員，會派錯工作。**（實跑）`.dkbo/bin/dk-msg:302`
   - 提示不分對象，一律叫人「改用 `dk-spawn … --resume` 重派」。
   - 步驟：計畫審查第 1 輪裁定 → 換 session → `dk-brief-review --recheck` 印出送給舊 agentId 的內容與這句提示 → 照做 `dk-spawn reviewer p1 --resume`。
   - 結果：派工單指向第 1 輪的切片 `briefs/reviewer-p1.md`，報告檔是第 1 輪的 `state/reviewer-p1.report.md`（`.dkbo/bin/dk-spawn:102`）。第 1 輪報告會被蓋掉，第 2 輪要的 `reviewer-p1.r2.report.md` 不會出現。模型也從 opus/medium 掉成 sonnet/high，隔離那句也沒了。
   - `dk-resume` 給的指示才對（先 `dk-wave-close --agent`，再 `dk-brief-review` 或 `dk-review` 補派），兩邊互相矛盾。
   - 建議：`dk-msg` 改成「先跑 `dk-resume`，照它印的重派」，或共用 `respawn_hint`。
2. **退回的 [BUG] 在重派後不見，這一波還能照樣結掉。**（實跑）`.dkbo/lib/prompt.sh:17`、`.dkbo/bin/dk-msg:302`
   - 步驟：dev 已交件 → 領導送 `[BUG]` → SendMessage 回 `No transcript found` → 照提示 `dk-spawn backend --resume`。
   - 結果：派工單完全沒提這個 BUG，只說「從 state 續作，不要重做已完成的項目」，而 state 是 done。新員工直接回 `[DONE]` 就會被收下，並再記一次 `dev-done wave 1`；或什麼都不做，`dk-wave-close` 也放行（探測時審查用 skipped 帶過）。
   - herdr 模式的 `--resume` 同樣不帶 BUG，但子代理模式是工具自己叫人走這條路，又沒說要再送一次。
   - 建議：`--resume` 時把 `messages.log` 裡領導最後一則給他、還沒回的 `[TASK]`／`[BUG]` 寫進派工單。至少要在提示寫明「重派並記好 id 後，把這一則再送一次」。
3. **子代理能跑只准領導或人跑的指令，派工單也沒禁止。**（`dk-pending` 那道檢查實跑過）`.dkbo/lib/prompt.sh:73`
   - `dk-pending grant`（`.dkbo/bin/dk-pending:88`）、`dk-ship`、`dk-queue`、`dk-verify` 都靠 `DK_AGENT` 認出員工再擋。子代理的 shell 沒有 `DK_AGENT`，席位又跟領導相同，所以這些檢查全部失效，guard 也沒掛。
   - 後果：子代理可以替人核准待決項，或跑 `dk-wave-close`、`dk-task-close`、`dk-resume <別的任務>`（會改掉領導的綁定）。
   - 派工單只禁 `dk-whoami` 與開子代理。那幾支腳本這次不能改，所以建議在派工單規則加一條：「`dk-*` 只准跑下面的 dk-msg，其他一律不跑」，並在 60 補一條關鍵字檢查。這只是文字約束，擋不住不照做的子代理，文件的限制要寫明。

## Minor
累積的 Minor：無，不用判。以下是這次新看到的，都不擋 merge；建議 1、2 順手修。
1. `tests/unit/60_staff_dispatch.bats:22`：假紀錄檔寫在 `$HOME/.claude`，但程式先看 `CLAUDE_CONFIG_DIR`（`.dkbo/lib/prompt.sh:132`）。外面設了這個變數，AC9 那條就紅（實跑）。`tests/helpers.bash` 一併清掉即可。
2. `.dkbo/bin/dk-leader:135`：收到 TERM 會還原，但一個字都不印（實跑，輸出是空的）。依賴安裝超過 Bash 工具的時限時，領導只看到失敗，重跑又會再超時。建議印「被中斷，已還原；改在背景跑或加長時限」。
3. `.dkbo/bin/dk-leader:134`：對已結案的任務跑 `--run`，會把席位改綁到它，還說「已交棒」並印出已刪掉的 worktree（實跑）。`.dkbo/bin/dk-task-new:138` 的 `--gate1` 也是先綁再驗（讀碼）。`dk-resume` 有用 `.panes` 判斷已結案，這兩處沒有。
4. `.dkbo/bin/dk-task-new:101`：子代理任務跑 `--gate1 --auto` 會停下，經 `dk-pending` 叫一次 herdr 發通知（實跑）。失敗被吞掉、不影響結果，但 59 沒測到這條路；文件提一句即可。
5. `.dkbo/bin/dk-task-close:629`：不看內容就刪目前席位。席位綁著任務二時，用 `DK_TASK_DIR=<任務一>` 結案，任務二的綁定會不見（實跑），要再 `dk-resume`。herdr 模式本來就這樣；子代理模式只留 `dk_seat_drop` 再補上 herdr 席位的內容比對就能避免。
6. `.dkbo/bin/dk-resume:60`：換 session 的提示把 `.panes` 裡每個人都列成「要重派」，已經 done 的也算。照做會白花額度，建議 done 的標「已交件，不用重派」。
7. `.dkbo/lib/prompt.sh:48`：路徑含 `&` 時，bash 5.2 會把它換成比對到的字（單獨試過這個寫法），接手派工單裡的路徑就壞了。替換值加雙引號即可，但要顧 bash 3.2 會留下引號。
8. `tests/unit/59_staff.bats:223`：靠 `$PPID` 剛好是 `dk-leader`。較舊的 bash 可能多一層子 shell，TERM 會打到別人而讓測試紅（讀碼推測，沒在舊版試）。

## 找過、沒發現問題的
- 並行與鎖：`--started`、`redispatch`、`dk-wave-close`、`dev-done` 都拿同一把鎖；鎖內出錯會停下，不會寫出半份 `.panes`。
- `--as`：不在 `.panes`、冒充領導、herdr 任務都擋得住。冒用另一位在場員工的名字擋不了，這是設計上的限制。
- `DK_TASK_STAFF` 不吃繼承的環境變數；中途改 `DK_STAFF` 沒有影響。
- 結案只刪綁著這個任務的 `cc-*` 席位，例外是 Minor 5。
- 新測試的主要斷言沒看到假綠；59 的整條流程確實檢查了 herdr 記檔是空的。

## 第 2 輪
做法：複製工作樹到暫存區，重跑上一輪的重現，另寫幾條探測。60 全過（22 條），herdr 的 `08_wave_close.bats` 全過（47 條）。整套測試沒跑。

### 上一輪的 Important
1. ✅ 重派審查員：`dk-msg` 改叫人先跑 `dk-resume`。照它印的走一次計畫審查第 2 輪，新審查員拿到第 2 輪的切片與 `r2` 報告檔，模型是 opus/medium。（實跑）
2. ✅ BUG 不見：重派的派工單有「還沒處理的訊息」並列出那則 BUG，也要求先把 state 改回 working；什麼都沒做時 `dk-wave-close` 會擋。（實跑）
3. ✅ 派工單已寫明 `dk-*` 只准跑 dk-msg，60 有檢查。仍是文字約束，限制要在波 2 的文件寫出來。

### Important
無。

- `dk-wave-close` 沒有誤擋正常交件：dev 沒改 state 只回 `[FIXED]`、審查員複看後寫回一模一樣的 state 再回 `[DONE]`，都結得掉。（實跑）
- 新的擋人條件只在子代理任務成立，herdr 任務走原本的判斷。

### Minor
都要換過 session 才會碰到，不擋結波，建議修第 1 條。
1. `.dkbo/bin/dk-resume:57`、`.dkbo/bin/dk-msg:302`：dev 交件後，領導送 `[DECISION]` 或 `[ANSWER]` 而續傳失敗時，兩邊的話互相矛盾。`dk-msg` 說「不用再送，派工單會帶上」，`dk-resume` 卻說「已交件，不用重派」，波也結得掉，那則決定就沒人做（`[DECISION]` 實跑）。`[TASK]`、`[BUG]` 沒有這個問題。`sub_delivered` 多查一次 `dk_staff_pending` 是空的才算已交件即可。
2. `.dkbo/lib/prompt.sh:44`：連送兩則 `[BUG]`，dev 只回一則 `[FIXED]`，兩則都算回過；之後重派，派工單不會帶第二則（實跑）。訊息沒有編號，分不出來；在 run 篇寫「一次退回寫成一則」就夠。
3. `.dkbo/bin/dk-msg:302`：「重派的派工單會帶上」對審查員不成立，他們是換新的人、拿整份切片，`[TASK] 複看` 的內容不會帶過去（讀碼）。會整份重看，不會漏審。
