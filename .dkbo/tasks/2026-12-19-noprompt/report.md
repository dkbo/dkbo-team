# 消除審批停頓 結案
結果：merged 2d4b3b5   分支：dk/noprompt   波數：1（含一輪審查修復）

## 完成
- AC1–AC3、AC5（backend-guard）：新增 `.dkbo/hooks/dk-guard`，判讀 PreToolUse 的 JSON，把指令切段後比對拒絕清單（push、reset --hard／clean、刪分支、stash／checkout／restore 覆寫、`rm -rf`、萬用字元與命令替換、`pnpm deploy`／`cp`、`DK_GUARD_DENY_RE`），拒絕時 exit 2，只印一行替代做法；判讀失敗一律放行。另含授權檔、檔頭註解，以及兩份 settings 加入新鍵。審查後改用 shell 規則配對 `$( … )`，認得引號、heredoc、巢狀與註解；另會剝掉 `do/then/else/elif/while/until/!/time/nohup/exec/timeout` 這些前綴。
- AC4、AC6 的變數（backend-wire）：新增 `.dkbo/hooks/claude-employee.settings.json`；三個 kind 檔都加了 `kind_guard_args`，只有 claude 帶 `--settings`。`dk-spawn`／`dk-chore` 接上這個函式，`dk-leader` 不接。雜務記錄檔多一行 `kind=`；`install.sh` 會 chmod `dk-guard`；`kinds/claude.sh` 設 `KIND_BLOCK_GRACE_SEC=150`。
- AC6（backend-watch）：`dk-watch` 的輪詢、事件訂閱、雜務三條路，都會先等寬限秒數才送 `[BLOCKED]`；寬限內恢復就記一行 `block self-cleared <agent> <N>s`。審查後修掉了訂閱逾時誤清標記的回歸。
- AC7–AC9（backend-docs）：改寫 PROTOCOL 停止條件第二段（`acceptEdits` 出現 0 次）、run SKILL 的 `[BLOCKED]` 條（全檔 58 行），以及 `.dkbo/README.md`、兩份頂層 README 的目錄樹。CHANGELOG 的 Unreleased 節加了 feat(guard)、feat(watch)、docs(protocol) 各一條，再加一條升級提醒。
- AC10：`tests/run.sh` 861/861 全綠（比 base 多 55 條），`37_shellcheck` 與 `35_test_hygiene` 都是實跑；`dk-wave-close` 在 worktree 重跑全套也綠。
- 順帶修了 base 就紅的定時炸彈：`34_kind_down` 第 9 條寫死 2026-11-11，現在改成 2030 年。

## 未完成 / 遺留
- 沒有未經審查的波。波 1 的 L 檔審查就是整枝評議；初審 Important 3 條，修好後複看為 0。
- 審查後沒有改動（`review-covered 1`）。
- guard 與守望寬限**都還沒實跑過**：領導跑的是主樹腳本，本任務內一次都不會生效。下一個任務裡的 claude 員工才是第一次實跑，請留意 process 裡有沒有 `block self-cleared`，以及員工有沒有收到 `dkbo guard:` 開頭的訊息。
- guard 的已知缺口（已寫進 README 與 CHANGELOG）：`xargs rm`、`find -delete`、`eval`、子殼 `( … )`、`{ …; }`、`case` 分支，以及沒寫 `--` 的 `git checkout <路徑>`。
- Minor 4：輪詢與訂閱並行時，同一次自解可能記兩行 `block self-cleared`。不修，已寫進 `.dkbo/tasks/BACKLOG.md`。**注意：`dk-task-close` 不會 commit BACKLOG.md，這一行要另外 commit。**
- Minor 5：`rm` 參數在單引號裡的字面 `$(`，以及算術展開 `$((…))`，也會被擋。照現狀，屬保守誤擋。
- Minor 6：`$( … )` 裡的 `case` 分支 `a)` 仍會讓括號配對少算一個。照現狀，寫法罕見。

## 驗證
- 全套 `tests/run.sh` 861/861（backend-docs 實跑；`dk-wave-close` 在 worktree 重跑，結果 `tests ok`）。
- reviewer-a 用 jq 包 PreToolUse JSON 實測 guard 約 35 條邊界指令，複看時再補測修復例；Important 1 在 scratchpad 副本上先重現、修後由 26 號新測試鎖住。
- shellcheck 零警告；bash 4 語法 grep 無命中。
- backend-wire 的 report 記了 `claude --version` 2.1.353 與 `--settings` 說明行的原文。

## 自主裁定（待你複核）
1. 2026-12-19T22:40 `23_leader_kind.bats` 劃給 backend-guard，只把 settings.env 的 `DK_` 鍵數期望值從 11 改成 12。理由：鍵是它在 AC3 加的，計畫時漏看了這個寫死的鍵數。若錯代價：無，只是一行期望值。
2. 2026-12-19T22:50 `34_kind_down` 第 9 條寫死的 2026-11-11 已經過去，這條在 base 就是紅的。劃給 backend-guard，只把日期改成 2030 年，不動 lib：對過去的時間標 guess 是刻意的行為。若錯代價：無，只動測試資料。
3. 2026-12-19T23:11 Minor 1–3 順手修；Minor 4 擱置延後；Minor 5 照現狀。若錯代價：process 偶爾多一行重複紀錄；少數含字面 `$(` 的 rm 要升報一次。
4. 2026-12-19T23:29 Minor 6 照現狀，已列進已知缺口。若錯代價：極少數 case 寫法要 ESCALATE 一次。
5. 2026-12-19T23:35 Minor 4 不修，記進 BACKLOG。前提已實測：`.dkbo/bin`、`.dkbo/lib` 都沒有程式讀 `block self-cleared`。若錯代價：日後若有工具改讀這一行，要先加鎖。

## 重要決策
- 2026-12-19T22:29 本任務成員可修改 `.dkbo/` 底下的規則檔（PROTOCOL 停止條件的例外）。
- 2026-12-19T22:29 brief-check 的三則 WARN 照舊：工作量不均、guard 與 watch 之間沒有契約、15 個無主測試檔。第三則漏看了 `23_leader_kind` 寫死的鍵數，見自主裁定 1。
- 2026-12-19T22:33 守望寬限不判讀倒數字樣，claude 的審批一律先等 150 秒。
- 2026-12-19T22:33 計畫審查 p1 的 3 處修改全部採納；p2（codex）卡在升級提示，沒有起來。
- 2026-12-19T23:11 審查 Important 1–3 全部照修，退回原 dev 修第一輪。

## 給下次的話（≤3 行）
- brief-check 說「只多一個鍵不影響」之前，先 grep 一下寫死的計數斷言（`grep -c '^DK_'` 之類）。
- 測試裡別寫死未來的絕對日期，過了那天就會變成定時炸彈；改用相對現在的時間。
- 下一個任務是 guard 與寬限第一次實跑，先看 process 裡的 `block self-cleared` 與員工畫面。

## 時間
任務 2026-12-19-noprompt
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-19T22:25 | 2026-12-19T23:42 | 77m | — | — |
| 計畫 | 2026-12-19T22:25 | 2026-12-19T22:34 | 9m | — | — |
| 波 1 | 2026-12-19T22:34 | 2026-12-19T23:35 | 61m | 32m | 23m |
| 結案 | 2026-12-19T23:35 | 2026-12-19T23:42 | 7m | — | — |
