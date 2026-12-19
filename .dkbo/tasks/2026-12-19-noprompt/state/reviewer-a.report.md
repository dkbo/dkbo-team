# noprompt-reviewer-a 報告（波 1）
## 複看結論（2026-12-19T23:27 差異包）
**Important 0 條。** 初審的 Important 1–3 與 Minor 1–3 都已修好，我逐條核實如下。Minor 4、5 照舊留著，等領導 triage。
- I1 ✅ `dk-watch` 的 `events_arm`：清標記前多了 `agent_status … != blocked` 這個條件。原本在副本重現的那個情況，現在由 26 號的新測試鎖住。
- I2 ✅ `dk-guard` 的 `_paren_end`：配對改照 shell 規則走，認單雙引號、反斜線、巢狀 `$( … )`、反引號、註解與 heredoc 內文。重跑初審兩個誤擋例 → 放行；`(` 多於 `)` 接 `&& git push` → 拒絕；`$(echo ")") && git push` → 拒絕。
- I3 ✅ `judge_seg` 多剝 `if then else elif do while until ! nohup time exec timeout`。實測 `for … do rm -rf`、`then git push`、`! git push`、`time -p git push`、`timeout -k 5 9s rm -rf x`、`exec git push` 全部拒絕。`while true; do git status; done`、`time make test`、`timeout 9 ls`、`if [ -f x ]; then rm x; fi`、`do_thing git push`（不是保留字）都放行，AC2 清單內的例子仍符合預期。
- Minor 1 ✅ `CHANGELOG.md:12` 的描述改成「34 把過期日期改成 2030」。Minor 2 ✅ `.dkbo/README.md:91` 的失敗放行分成兩種寫。Minor 3 ✅ `dk-guard:4` 改成 `--permission-mode auto`。
- 新的 Minor 6（不擋 merge）：`_paren_end` 遇到 `$( … )` 裡的 `case` 分支 `a)` 仍會把括號數少一個（`dk-guard` 的 `_paren_end` 的 `')')` 分支），寫法罕見，backend-guard 的 report 已經把 `case` 分支列成已知缺口。
- 複看時跑的檢查：`shellcheck .dkbo/hooks/dk-guard .dkbo/bin/dk-watch` 零警告；bash 4 語法 grep 無命中；`^@test` 加總 861，等於 CHANGELOG 寫的值；在 scratchpad 副本跑 `tests/run.sh tests/unit/40_guard.bats tests/unit/26_watch_events.bats tests/unit/09_watch.bats tests/unit/25_docs_policy.bats tests/unit/37_shellcheck.bats` → `1..184`，沒有 `not ok`，rc=0。全套 861/861 引用 dev 的 report，我沒有重跑。

（以下是初審內容，保留原文，供對照）
## 做了什麼
讀了 `waves/1.diff`（29 檔，+944/−28）、完整 brief、四位 dev 的 report 與 process 的 ruling。用 jq 包 PreToolUse JSON 直接餵 `.dkbo/hooks/dk-guard` 實測了約 35 條邊界指令（只讀，guard 不寫檔）。守望的疑點在 scratchpad 的副本（`tar` 匯出 worktree 後 `git init`）加了一條 bats 重現，沒有動共用 worktree。

## 規格合規
- AC1 ✅ 八類拒絕都實測過（含 `git -c x=1 -C . push`、`git --no-pager push`、`sudo -E git push`、`env -i git push`、`git branch -vd x`、`git restore -SW a`、`rm -rf -- x`），訊息只有一行、格式照契約、exit 2；放行時沒有輸出。
- AC2 ✅（照字面）brief 列出的必須放行與必須拒絕各例，`40_guard` 都有測試而且是綠的；失敗放行（非 JSON、沒有 jq、`DK_ROOT` 指向不存在的目錄）有測試；檔頭註解寫了「不是安全邊界」。但 AC 清單以外有誤擋與漏擋，見 Important 2、3。
- AC3 ✅ 兩份 settings 都有這個鍵和註解；有效／空字串／壞 ERE／繼承的環境變數不算，四種情況都有測試。
- AC4 ✅ JSON 形狀正確；三個 kind 都有 `kind_guard_args`，`kind_args` 沒變（03 有斷言）；`dk-spawn`、`dk-chore` 都接上了，`dk-leader` 沒接；`kind=` 行有寫；install 有 chmod；wire 的 report 記了 `claude --version` 2.1.353 和 `--settings` 那一行說明的原文。`23_leader_kind` 的鍵數 11→12，有 ruling。
- AC5 ✅ 授權檔和 request.md 末段逐字相同（diff 只差 request.md 收尾的 ``` 圍欄）；檔頭註解寫了來源、MIT 授權、著作權人，也說明了改了什麼。
- AC6 ✅（複看）事件訂閱清標記前已加條件：herdr 不是 `blocked` 才清，三條路一致；26 號測試多了兩條（herdr 仍回 blocked 時不清標記，加一條對照）。初審時判 ❌，見上方「複看結論」。
- AC7 ✅ 76 行；`grep -c acceptEdits` = 0；第一段沒動；正面指示、`dkbo guard:`、scratchpad、`rm -r <一個寫明的路徑>`、不帶 -f／萬用字元／`$(…)` 都有寫。
- AC8 ✅ 58 行，沒加行；寬限、`block self-cleared`、guard 不產生 `[BLOCKED]` 都寫到了，既有斷言仍在。
- AC9 ✅ `.dkbo/README.md` 的目錄表與新節、兩份頂層 README 的目錄樹、CHANGELOG 三條加升級提醒（六點都在）都有。文字小錯見 Minor 1、2。
- AC10 ✅ 依 backend-docs report：`tests/run.sh` 856/856 ok，37_shellcheck 實跑、35 綠；我自己核對 `^@test` 總數也是 856。四位 dev 的 report 都有紅／綠兩段。

## Important
1. **事件訂閱逾時會把輪詢那條路的審批標記當成「自解」清掉，claude 員工卡在 herdr 認得、畫面字樣沒命中的審批時，永遠不會收到 `[BLOCKED]`**：`.dkbo/bin/dk-watch:471-479`（`events_arm` 的 `if ! herdr pane wait-output …` 分支）。
   - 機制：輪詢的 `tick` 在 herdr 回 `blocked`、畫面沒命中時走 `handle_block "$agent" 0`（`dk-watch:372`），記下標記，要等 max(DK_BLOCK_SEC, 150) 秒才通知。同一時間訂閱器（`ensure_events` 讓它和輪詢並行）的 `wait-output` 30 秒逾時；畫面讀得到、也沒命中 block 字樣，就呼叫 `task_block_clear`，但不檢查 herdr 是否仍回 `blocked`。標記被刪掉，process 還多一行假的 `block self-cleared`。下一輪 tick 用新的時間重建標記。寬限計時每 ≤30 秒就歸零，永遠到不了 150 秒，process 也每輪多一行假紀錄。
   - 這是回歸：改動前，訂閱逾時不碰標記，60 秒後照常通知。`kinds/claude.sh` 自己的註解寫著「claude 的審批 herdr 認得（會回 blocked），這兩行是第二道訊號，不是唯一依據」，所以 herdr 回 blocked 而字樣沒命中，正是設計預期會發生的情況。
   - 重現（scratchpad 副本，在 26 號測試的夾具上把 login-qa 設成 `blocked`、畫面是 `thinking...`、標記設在 100 秒前，跑 `HERDR_STUB_FAIL="pane wait-output" dk-watch --events --once`）：標記被刪，process 出現 `block self-cleared login-qa 100s`。
   - 建議：`events_arm` 清標記前加一個條件：`agent_status "$agent" "$(dk_h_soft agent list)"` 不是 `blocked`（`tick` 的 `task_block_clear` 已經有這個前提）。另外補一條 26 號測試鎖住這個情況。
2. **commit 訊息裡有不成對的 `)` 再加奇數個 `"` 時會誤擋，而檔頭註解和 guard 的 report 都宣稱「不會誤擋」**：`.dkbo/hooks/dk-guard:42-55`（`_paren_end` 只數括號、不看引號，也不跳過 heredoc 內文）。
   - Claude Code 預設的 commit 寫法就是 `git commit -m "$(cat <<'EOF' … EOF )"`。內文出現 `1) …`、`a) …` 這種清單時，`_paren_end` 提早結束；之後內文裡的 `"` 讓外層的雙引號狀態翻轉，下一行就被當成新的一段指令判。
   - 實測 rc=2：內文 `fix: a) b` ／ `- 引號 " 單個` ／ `rm -rf x 會擋`，拒絕成 `rm -rf`。內文 `fix: 1) guard` ／ `別用 "git` ／ `git push 之後`，拒絕成 `git push`。
   - 誤擋的代價：訊息叫員工「不要換寫法繞過、ESCALATE」，正常的 commit 就變成一次升報。反方向是內文 `(` 多於 `)` 時，`$(…)` 會吞到字串尾，`… )" && git push` 就漏擋。
   - 建議：讓 `_paren_end` 認得引號，並跳過 `<<[-]['"]?WORD` 的 heredoc 內文，然後把上面兩例加進 40 號測試。修好之前，至少要更正 `dk-guard:42` 的註解和 report 疑慮段「不會誤擋」的說法。
3. **shell 保留字與常見包裝指令後面的指令沒有被認出來，也沒列進已知缺口**：`.dkbo/hooks/dk-guard:71-87`（`judge_seg` 只剝 `VAR=`、`sudo`、`command`、`env`）。
   - 實測放行（rc=0）：`for f in a b; do rm -rf $f; done`、`if true; then git push; fi`、`! git push`、`time git push`、`nohup git push`、`timeout 9 git push`、`exec git push`。
   - 在這些寫法裡，`do`／`then`／`else` 這一段的指令字是保留字本身。迴圈裡帶 `rm -rf` 是員工常見的寫法，而 Claude Code 照樣會跳審批，目標第一行要省掉的停頓在這裡省不掉。
   - 這不違反 AC2 的字面（AC2 只要求剝那三種前綴），但 brief 要求不處理的寫法要寫進「## 疑慮」當已知缺口，而 backend-guard 的疑慮段沒列這一類。
   - 建議：把 `do then else elif ! time nohup exec`（`timeout` 要多跳一個時長參數）當成前綴剝掉，成本是 judge_seg 的 case 多兩三行。如果領導判不修，至少要補進 report 疑慮、`.dkbo/README.md:91` 的已知缺口和 CHANGELOG。

## Minor
累積 Minor 的 triage：切片寫明「逐波審查不 triage 累積的 Minor；整枝評議才做」，本段沒有要判的累積條目。注意本任務只有一波，照 run SKILL，這次波審查就等於整枝評議，下面這幾條由領導在結案時 triage。
1. `CHANGELOG.md:12` 寫「`23_leader_kind`、`34_kind_down` 的 settings 鍵數隨 `DK_GUARD_DENY_RE` 改期望值」。34 改的其實是過期的寫死日期：2026-11-11 改成 2030，見 process 的 ruling 22:50。描述跟 diff 對不上。
2. `.dkbo/README.md:91` 把「stdin 不是 JSON、沒有 `jq`」和「讀不到 settings.env」寫在同一句，都歸成「只略過專案自訂那一條」。實際上前兩種是整條放行（exit 0），內建清單也不判，跟 AC2 與 `dk-guard:16-17` 的註解矛盾。CHANGELOG 那句有分開寫，是對的。
3. `.dkbo/hooks/dk-guard:4` 檔頭寫「員工跑在 acceptEdits 模式」，但 claude 員工實際用的是 `--permission-mode auto`（`kinds/claude.sh` 的 `kind_args`）。這正是 AC7 要從 PROTOCOL 拿掉的過期說法，現在又寫回 guard 的註解裡。
4. 審批在寬限內自解時，輪詢和訂閱並行，可能各記一行 `block self-cleared`（`dk-watch:161-167` 的「檢查標記存在 → 記錄 → 刪除」三步之間沒有鎖）。只影響紀錄的行數。
5. `dk-guard` 的 `rm` 判定用 `${AR[j]}` 原文找 `$(`，所以單引號裡的字面 `'$(x)'` 也會被擋；`$((1+2))` 算術展開也會被當成命令替換。guard 的 report 已經列了前者，屬可接受的保守誤擋，記著就好。

## 測試
### 紅
不適用：reviewer 只讀，不寫測試。但我重現了 Important 1：
- 指令：`tests/run.sh tests/unit/26_watch_events.bats`（在 scratchpad 副本，加一條 REPRO 測試）
- 結果：`not ok 35 REPRO: herdr 說 blocked、畫面沒命中字樣時，訂閱逾時把輪詢的標記當自解清掉`，process 記下 `block self-cleared login-qa 100s`
### 綠
不適用：reviewer 只讀，不修碼。另外跑過：
- `shellcheck .dkbo/hooks/dk-guard .dkbo/bin/dk-watch .dkbo/bin/dk-spawn .dkbo/bin/dk-chore .dkbo/kinds/*.sh .dkbo/install.sh` → 零警告
- `grep -nE 'declare -A|mapfile|readarray|\^\^|date -[dr]' .dkbo/hooks/dk-guard` → 無命中
- `grep -c '^@test' tests/unit/*.bats` 加總 → 856（等於 CHANGELOG 寫的值）
- guard 的實測指令與結果見 Important 2、3；AC1／AC2 清單內的例子全部符合預期。

## 自我審查
- 只讀：共用 worktree 沒有任何寫入。重現用的副本和腳本都在 `/tmp/claude-1000/s/322630359417/scratchpad/`。
- 全套測試沒有重跑，AC10 引用 backend-docs 的實跑紀錄。

## 疑慮
- Important 1 要輪詢與訂閱同時在跑，而且 herdr 回 blocked 的同時畫面字樣沒命中才會觸發。觸發頻率我沒有實跑數據，判它是 Important 的依據是 claude.sh 註解明寫字樣只是第二道訊號，加上它是相對改動前的行為回歸。
