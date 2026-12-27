# reviewer-a 報告（波 1，逐條核對驗收）
行號以 worktree 現況為準。實測在暫存副本做：59＋60＋23 共 55 條全綠，shellcheck（PROJECT.md 的檔案集合，少跑 tools/ 三支）零告警。整套沒跑。

## 規格合規
- ✅ AC1：預設值 `.dkbo/lib/common.sh:183`；兩份設定檔都在第 8 行；非法值死掉 `.dkbo/bin/dk-task-new:26`；`settings.local.env` 不收。測試 `tests/unit/59_workers_task.bats:70`、`:98`
- ✅ AC2：`.dkbo/bin/dk-task-new:20`、`:288-289`，只讀檔 `.dkbo/lib/workers.sh:4`。測試 59 `:27`、`:81`、`:109`
- ✅ AC3：`.dkbo/bin/dk-task-new:27-31`、`:290`。測試 59 `:117`
- ✅ AC4：(a) `dk-task-new:35` 起，59 `:131`；(b) `dk-brief-check:132`、`:142`，59 `:145`；(c) `dk-spawn` 取得 kind 之後那段，60 `:71`；(d) `lib/review.sh:34`，由 `dk-review:33`、`dk-brief-review:16`、`:145` 呼叫，60 `:81`；(e) `dk-leader:26`，59 `:169`
- ✅ AC5（波 1 的部分）：59 `:237`、`:246`、`:253`、`:268`、`:280`、`:337`，60 各條的零次斷言與 `:255`。整條串起來的 61 是波 2，未判。我另外實測計畫階段就 `--abandon`、`--no-worktree` 開波到 `--force` 結波，herdr 也是零次。
- ✅ AC6：`dk-spawn` 的 `sub=1` 分支；60 `:38`、`:53`
- ✅ AC7：`dk-spawn:233-240`；60 `:104`
- ✅ AC8：`dk-msg:103-106`、`:160`、`:196-201`、`:209`、`:323`；60 `:148`、`:164`、`:174`、`:196`、`:201`
- ❌ AC9：登記、重派、`dk-resume` 逐位指示、session id 不進 git 都有實作也有測試（59 `:237`、`:246`、`:253`、`:310`，60 `:127`、`:140`）。缺的是「reviewer 走關掉再補派」：只有 `dk-resume` 照做，`dk-msg` 給的是相反的指示，見 Important 1
- ✅ AC10：`dk-wave-close:14`、`:23`、`:210`；60 `:230`（四道閘各紅、最後綠）、`:249`
- 不判：AC11、AC12、AC13（波 2）；AC14 整套比對由領導跑

共用契約：
- ✅ C1、C2：`lib/workers.sh`；59 `:27`、`:38`、`:52`。`.sessions/<鍵>` 剩下直接用 `HERDR_PANE_ID` 的是多窗格結案路徑與 `hooks/dk-session`（見 Minor 3）
- ✅ C3：六欄、第五欄 0／1、派工單欄位、登記檔都對
- ✅ C4：退出碼、log、`dev-done` 格式與判準都對。Important 1 的那句提示是照 C4 字面寫的，C4 與 AC9 在 reviewer 這裡互相矛盾
- ❌ C5：各句都在，但 `worktree: false` 角色的工作目錄寫錯，見 Important 2
- ✅ C6：`dk-leader:133`、`:225-233`；`dk-watch`；`dk-task-close:618`、`:642`；59 `:169`、`:194`、`:209`、`:253`

全域約束：✅ 改動都在所有權表內，禁改的檔沒動；既有 bats 只動 `23_leader_kind.bats:41` 的鍵數，依 dev 報告是領導裁定過的；沒有 email、真的 session id 或家目錄路徑。

## Important
1. `.dkbo/bin/dk-msg:320`（`:315` 同）— 對 reviewer 給錯的重派指示，照做會用錯切片並蓋掉前一輪報告。
   - 重現：計畫審查第 1 輪裁定後 `/clear`（換 session）→ `dk-resume` → `dk-brief-review --recheck`。它回 0，並提示「失敗就 `dk-spawn <角色> [別名] --resume` 重派」。
   - 照做跑 `dk-spawn reviewer p1 --resume` 的實測結果：提示指向第 1 輪切片 `briefs/reviewer-p1.md`，不是 `reviewer-p1.r2.md`；報告檔是第 1 輪的 `state/reviewer-p1.report.md`，會被覆寫；檔位掉到 M（sonnet/high），不是 `DK_REVIEW_TIER` 的 L。
   - 同一刻 `dk-resume` 說的是「先 `dk-wave-close --agent`，再 `dk-brief-review` 補派」，兩支互相矛盾，也違反 AC9。
   - dev、qa 照這句做也會掉回預設 M 檔，因為沒帶原本的 tier／model／effort。
   - 建議：兩處都改成「跑 `dk-resume` 看這一位該怎麼重派」；或 reviewer 印關掉再補派、其他人印帶全參數的指令。60 補一條 reviewer 換 session 的測試。
2. `.dkbo/bin/dk-spawn:107`＋`:143`（用在 `.dkbo/lib/prompt.sh:35`）— `worktree: false` 的角色在交棒後被告知錯的工作目錄。
   - 多窗格對這種角色用 `--cwd "$DK_PROJECT_ROOT"`（主樹）；子代理版一律傳 `mcwd`，交棒後就是任務 worktree。
   - 實測：交棒前派 pm，提示寫主樹；`dk-leader --run` 之後再派，提示變成 `.worktrees/login`，還要求「一律 `git -C` 那裡」。
   - 後果：內建的 pm 讀到的是任務分支而不是主樹；專案自己加、要在主樹改檔的 `worktree: false` 角色會改到 worktree，結波時被所有權閘擋下。
   - 60 `:66` 只驗了 `.panes` 第五欄，沒驗提示裡的目錄。
   - 建議：子代理分支遇到 `worktree: false` 改傳 `$DK_PROJECT_ROOT`，並補斷言。

## Minor
1. `.dkbo/bin/dk-resume:65` — 還沒登記 agentId 的成員，每位都在 stderr 漏一行 `No such file or directory`（`< 檔` 排在 `2>/dev/null` 前面，開檔失敗時還沒導掉）。實測重現；結果正確但看起來像壞了。先判斷檔在不在，或包成 `{ read …; } 2>/dev/null`。
2. `.dkbo/bin/dk-wave-close:210` — `--force` 結波時還沒交件的子代理可能仍在跑，腳本接著就 commit，卻沒有提醒 TaskStop（多窗格這時會真的關掉 pane）。AC10 只要求 `--agent` 提醒，所以不列 Important；建議對 state 不是 done 的成員印同一句。
3. `.dkbo/hooks/dk-session:176-178`、`:213` — 領導若掛著這個 hook（只有 `dk-leader` 開的領導會帶）又做子代理任務，`/clear` 與對話太長時仍會呼叫 herdr，跟目標「除 `dk-ship` 外一次都不呼叫」不符。檔案不在本波所有權，AC5 也沒列；請領導裁定要改，還是寫進 SUBAGENTS.md 的限制。
4. `.dkbo/lib/review.sh:91`、`.dkbo/bin/dk-brief-review:152` — 子代理模式一位都沒派成時，訊息仍叫人 `check herdr`，指錯方向。

## 複看
範圍只有三條必改的修正。行號以複看當下的 worktree 為準。在暫存副本跑了 06、07、08、18、59、60：253 條全綠；改到的 bin 與 lib shellcheck 零告警。整套沒跑。

逐條：
- ✅ 我的 Important 1（`dk-msg` 對 reviewer 給錯的重派指示）：修好。「沒登記」與「換了 session」兩句都改成跑 `dk-resume <短名>`，照它印的那一行重派。
  - 實測照新指示走完：換 session → `--recheck` → `dk-resume` → `dk-wave-close --agent` → `dk-brief-review`。補派的 p2 拿到第 2 輪切片，報告寫到 `reviewer-p2.r2.report.md`，檔位是 L（opus/medium），第 1 輪報告不會被指定覆寫。
  - 60 有對應的新測試與斷言。AC9 改判 ✅。
- ✅ 我的 Important 2（`worktree: false` 拿到錯的工作目錄）：修好。`dk-spawn` 的 `first_prompt` 在子代理模式改傳主樹並清掉 repo 前綴；60 補了「worktree 已存在時 pm 仍指主樹」的斷言。C5 改判 ✅。
- ✅ reviewer-b 的 Important 1（整波結波沒列 agentId、沒擋指派後沒再交件的人）：修好。
  - 指派後 state 內容沒變、也沒回覆的人列為 `not done`。判準與 `dk-watch` 的 `round_done` 相同；員工回 [DONE]／[FIXED] 會撤掉快照，所以「沒東西要改」的人不會被誤擋。
  - 本波成員沒登記 agentId 會擋下，`--force` 可略過。
  - 清掉紀錄之前先印每位的 agentId 並提醒 TaskStop，`--force` 也照印；這同時解掉我的 Minor 2。
  - 60 補了擋下、放行、`--force` 三種情況的測試。

多窗格行為：不變。新的擋下條件與清單都要 `sub=1` 才走到（`sub:-` 也只有子代理會寫），多窗格的 `first_prompt` 參數照舊；60 另有一條測試守多窗格不看 redispatch、不印清單。既有 bats 除先前的 23 那一行外沒有再動。

### Important
無。

### Minor
- `.dkbo/bin/dk-wave-close` 印清單之後同一次執行就接著 commit，領導看到提醒時 commit 已經做完；`--force` 收掉還在跑的人時，他半路的檔仍可能進這個 commit。領導已裁定這個殘餘風險寫進限制，波 2 的 SUBAGENTS.md 記得寫明「`--force` 之前先 TaskStop」。
