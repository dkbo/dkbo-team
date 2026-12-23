# minorfix3-backend 報告（波 1）
## 做了什麼
- AC1：`dk-metrics` 的 `testred` 第一個樣式改成 `tests failed \(`。
- AC2：`dk-watch` 的 `task_block_clear` 先 `mv` 認領到 `<標記>.claim.$$` 再判斷、記行、刪除。`handle_block` 改用同一招（新函式 `marker_add`）補 `notified`／`delivered`，標記已被清掉就不重建；`notified` 改成**先記再通知**，通知進行中另一邊清標記不會記成自解。首行不是數字的標記不做秒數運算。
  - 雜務那條路（`chore_tick`）只有單一寫者：只有一個 `--chores` 守望（`chores.watch.lock` 保證），events 模式只讀任務的 `.panes`。未改。
- AC3：`lib/brief.sh` 新增 `dk_brief_finish`，`dk-brief-check` 與 `dk-task-new --gate1` 改用；互相提醒的註解刪掉。`dk-task-new` 多 source `brief.sh`，並補一行 `brief.md` 讀不到就 die（原本靠 `awk` 失敗被 `set -e` 擋下，改成函式後要明寫）。
- AC4：`dk-spawn --report <絕對路徑>`（限 `<任務>/state/` 底下、不得含 `..`）；`dk_review_spawn` 第 7 參數 ROUND；`dk-brief-review` 在 N≥2 傳入；複看範本那句改寫。
- AC5：`dk-resume` 在「## 在線員工」段後印還原 pane 的提示（render 前只查一次）；`tests/stub/herdr` 支援逐 pane 的 `pane process-info`；README 疑難排解加一列。
  - 前提確認（真環境唯讀，只跑一次 `herdr pane process-info --pane wC:pJ`，自己的 pane）：回 `shell_pid: 2630612`（`/bin/bash`），`/proc/2630612/environ` 有 `DK_AGENT=minorfix3-backend`。**前提成立**。
- AC6：BACKLOG 刪四列；`changes/2026-12-23-minorfix3.md`（測試 +12）。

## 測試
- 完整：`tests/run.sh` → exit 0，`1..1159`，1159 ok、0 not ok、0 skip（`37_shellcheck` 沒 skip）。
- `shellcheck` 改過的腳本與 lib：零警告。

### 紅
每一組都是先寫測試、對未改的實作跑（指令 → 失敗輸出）。

AC1 `tests/run.sh tests/unit/41_metrics.bats -f 'minorfix3 AC1'`
```
not ok 1 minorfix3 AC1 repo 名以 failed 開頭的全綠結波行不算測試紅
# 期望：1 0 ／ 實得：1 1
```
AC2 `tests/run.sh tests/unit/26_watch_events.bats -f 'minorfix3'`
```
not ok 1 … self-cleared 只記一行 —— `[ "$(grep -c ' block self-cleared login-qa ' …)" -eq 1 ]' failed
not ok 2 … 通知進行中另一邊來清標記 —— refute_grep: 不該命中卻命中了: block self-cleared
not ok 3 … 要記 notified 時標記剛被清掉 —— refute_grep: 不該命中卻命中了:  blocked login-qa$
```
AC3 `tests/run.sh tests/unit/15_brief_lib.bats -f minorfix3`
```
#   `run dk_brief_finish "$b"; [ "$status" -eq 0 ]; [ "$output" = "$v" ]' failed
BW01: `run`'s command `dk_brief_finish …` exited with code 127, indicating 'Command not found'.
```
AC4 `tests/run.sh tests/unit/28_brief_review.bats tests/unit/07_spawn.bats -f minorfix3`
```
not ok 1 … 第 1 輪首段提示照舊；--recheck 派的替補拿到 r2 報告路徑
not ok 2 … 第 2 輪的輪內補派也拿到 r2 報告路徑
not ok 3 … --report 換掉首段提示的報告路徑
ok 4 … --report 不在任務資料夾的 state/ 底下就擋
```
- 第 1 條那次紅在測試自己的寫法（`round1` helper 會清掉 stub log），改寫 p1 那段後才實作；它對舊碼必紅的部分是 `reviewer-p2.r2.report.md` 斷言，第 2 條是同一斷言的乾淨紅。改寫後的第 1 條沒有另外對舊碼重跑。
- 第 4 條是防退化：舊碼的 `unknown flag --report` 本來就讓它綠。

AC5 `tests/run.sh tests/unit/10_resume.bats -f minorfix3`
```
not ok 1 … `[ "$(grep -c '^pane process-info --pane ' "$HERDR_STUB_LOG")" -eq 3 ]' failed
not ok 2 … `grep -qxF "⚠ login-frontend…dk-spawn frontend --resume --kind codex …"' failed
not ok 3 … `[[ "$output" == *"再 dk-review --task 補派"* ]]' failed
```
（紅時 AC5 第 2 條寫成管線接 `grep -q`，實作時改成 here-string，斷言內容不變。AC2 第 2 條同樣改過一行。）

### 綠
`tests/run.sh tests/unit/{07_spawn,10_resume,15_brief_lib,26_watch_events,28_brief_review,41_metrics}.bats -f minorfix3`
```
1..12
ok 1 … ok 12（AC1 1、AC2 3、AC3 1、AC4 4、AC5 3 全過）
```
之後完整 `tests/run.sh`：1159/1159。

### 修復 1（review Important 1）
根因：`handle_block` 是「`[ ! -f ]` 判定不在 → `echo >` 建立」兩步，另一個行程的 `marker_add` 在兩步之間把通知過的標記 `mv` 回來，`>` 把它截成只剩時間戳（之後解開記 `block self-cleared`，或寬限滿了再通知一次）。這是本任務引入的。
修法：建立改成 `( set -C; echo "$now" > "$m" ) 2>/dev/null || true`。
測試用 `BASH_ENV` 包住 `[`，在判定「不在」的當下放回標記，順序固定。

紅 `tests/run.sh tests/unit/26_watch_events.bats -f '看到標記不在'`
```
not ok 1 minorfix3 AC2: 看到標記不在、建立之前另一邊把通知過的標記放回來：不覆寫、之後不記 self-cleared
#   `[ "$(cat "$m")" = "$since"$'\n'notified ]' failed
```
綠 `tests/run.sh tests/unit/09_watch.bats tests/unit/26_watch_events.bats tests/unit/37_shellcheck.bats`
```
1..143 —— 143 ok、0 not ok、0 skip
ok 138 minorfix3 AC2: 看到標記不在、建立之前另一邊把通知過的標記放回來：不覆寫、之後不記 self-cleared
```
依切片只跑這三個檔，完整測試由 wave-close 跑。`changes/` 小檔測試條數改為 +13。Minor 1、2 未修。

## 自我審查
- 既有測試沒有刪改或放寬；只新增。
- process.md、messages.log 行格式沒動；`--report` 不寫進 notes。
- 沒動 `CHANGELOG.md`、`.dkbo/VERSION`；沒 commit（留給 wave-close）。
- `.claim.<pid>` 暫存檔只在行程於認領中被殺時殘留，不影響任何讀標記的地方（沒有人 glob `.blocked/*`）。

## 疑慮
- AC5 限制：靠 `.panes` 記的 pane id，還原後 id 若變了就查不到、不會印；沒有 `/proc` 的系統（macOS）一律不印。
- 輪詢與訂閱若同時走進 `handle_block` 且都在對方記 `notified` 之前讀過標記，仍可能各通知一次（`blocked <agent>` 兩行）。這是原本就有的行為，本任務只處理自解那一行，沒有擴大範圍。
- `marker_add` 認領的那一瞬間（`mv`→補行→`mv` 回）另一邊會看不到標記：清除端下一輪再清。`handle_block` 端若已判定不在，建立時不覆寫（`set -C`）——放回來的標記保留；若它在放回之前就寫好了，`mv` 回會蓋掉它那份只有時間戳的標記。（原本這一點寫「稍後被蓋回」漏了第一種順序，即 review Important 1，見下面「修復 1」。）
