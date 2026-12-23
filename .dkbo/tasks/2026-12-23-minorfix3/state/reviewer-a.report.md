# minorfix3-reviewer-a 報告（波 1）
結論（複看後）：Important 1 已修好，剩 0 條 Important；AC1–AC6 合規，AC7 部分採信。沒有越界改檔：20 個檔都在 backend 的所有權內。初審內容保留在下面，複看見最後一段。

## 規格合規
- ✅ AC1：`.dkbo/bin/dk-metrics:44` 錨到 `tests failed \(`，與 `dk-wave-close:145`、`:177` 寫出的格式相符；forced 紅走第二個樣式，未動。
- ✅ AC2（複看後；初審為 ❌）：清標記的一側合格（`mv` 認領後才判斷、記行，兩個清除者只記一行，不靠 `flock`；測試用替身撐開窗口，舊碼必紅）。但「不得把通知過的標記誤記成自解」在 `marker_add` 與另一個行程的 `handle_block` 交錯時不成立，見 Important 1。雜務那條路只有單一寫者的說明，與 `chore_tick` 的程式碼相符。
- ✅ AC3：`dk_brief_finish` 取法與原本相同，兩個呼叫端的合法值判斷與訊息不變，互相提醒的註解已刪，單元測試涵蓋列出的各種情形。
- ✅ AC4：N≥2 的替補與輪內補派都帶 `--report`，與切片一致；第 1 輪與 `dk-review` 不帶。`--report` 限 `state/` 底下，不進 notes。範本那句已改，並有斷言。
- ✅ AC5：三種重派提示、render 前只查一次、查不到就不印，都符合；README 與限制說明都有。真環境前提採信 backend 報告（`shell_pid` 的 environ 有 `DK_AGENT`），我沒有重跑。
- ✅ AC6：BACKLOG 恰好刪四列，其他列未動；小檔格式符合，`+12` 與實際新增條數相符。
- ✅ AC7（部分採信）：完整 1159 條與 `37_shellcheck` 沒 skip 是 backend 報告的數字，我沒有重跑全套。我自己跑的見「## 測試」。

## Important
（複看後 0 條；下面這條已修）
1. 【已修】`.dkbo/bin/dk-watch:187-188`（配合 `:166` 的 `marker_add`）：通知過的標記可能被蓋成全新的標記。
   - 交錯：行程 A 在 `marker_add` 裡把標記 `mv` 走 → 行程 B 的 `handle_block` 看到 `[ ! -f "$m" ]` 成立 → A 補完 `notified` 再 `mv` 回來 → B 執行 `echo "$now" > "$m"`，把整份內容（含 `notified`）截掉。
   - 後果：之後解開會記 `block self-cleared`（違反 AC2，`dk-metrics` 也會多算）；若一直沒解開，等滿寬限會再通知一次。
   - 證據：抽出這幾個函式、用替身固定順序後重現，標記只剩時間戳，process 同時有 `blocked a` 與 `block self-cleared a 0s`。順序是強制的；實際窗口只有兩次 `mv` 之間，發生機率很低。這是本次改動引入的：舊碼通知時標記不會暫時消失。
   - 建議：`:188` 改成不覆寫的建立 `( set -C; echo "$now" > "$m" ) 2>/dev/null || true`（bash 3.2 可用）。同一個重現腳本套上後，`notified` 保留、不再記自解。補一條測試。
   - backend 報告疑慮第三點說「稍後被蓋回」，只涵蓋 B 先寫、A 後 `mv` 回的順序，沒涵蓋這一種。

## Minor
（切片註明本波不 triage 累積的 Minor）
1. `.dkbo/bin/dk-watch:201-206`：兩個行程都在對方記 `notified` 之前讀過標記時，會各記一行 `blocked <agent>`、各通知一次。原本就有，backend 已寫在疑慮。`marker_add` 認領後若發現那一行已存在就放回並回非零，可順手解決。可留。
2. `.dkbo/bin/dk-spawn:18`：`--report` 放最後又沒帶值時，`shift 2` 失敗，`set -e` 直接 exit 1，不印任何訊息；測試只蓋到明寫空字串。`--tier`、`--kind` 本來就這樣，`--model`、`--effort` 會先 die。唯一的呼叫端不會觸發。可留。

## 測試
在 scratchpad 的副本跑，沒有動 worktree。
- 新碼：`05 07 09 10 15 16 26 28 41` 九個測試檔，429 條全過、0 skip。
- 新測試對舊碼（`96c7adb` 的實作配新的 tests）：12 條裡 11 條紅；唯一綠的是 `--report` 路徑檢查那條，backend 已註明是防退化。backend 說沒有對舊碼重跑的 28 第 1 條，我跑了，確實因 `reviewer-p2.r2.report.md` 斷言而紅。
- `shellcheck` 改過的 7 支腳本與 2 個 lib：零警告。

## 複看
對象：2026-12-23T14:48 重打的 `waves/1.diff`，內容與工作樹一致。與初審快照相比只動三個檔：`.dkbo/bin/dk-watch`、`tests/unit/26_watch_events.bats`、`changes/2026-12-23-minorfix3.md`。
- ✅ 修復：`.dkbo/bin/dk-watch:187-190` 改成 `set -C` 不覆寫的建立。寬限 0 且畫面命中審批時照舊往下走，當場通知；標記剛好又被認領走時，下面讀首行失敗就回，下一輪再看。沒有引出新問題。
- ✅ 新測試（`26_watch_events.bats` 最後一條）：用 `BASH_ENV` 包住 `[`，在判定「不在」的當下放回標記，順序固定、不靠碰運氣。對修復前的 `dk-watch` 紅在「標記內容仍含 notified」的斷言，修復後綠。
- ✅ 我初審的重現腳本對修復後的碼：`notified` 保留，不再記 `block self-cleared`。
- ✅ 小檔測試數改成 `+13`（26_watch_events 4），與實際相符。
- 在副本上跑：`26_watch_events` 40 條、`09_watch` 98 條全過、0 skip；`shellcheck dk-watch` 零警告。
- 修復後沒有人重跑完整測試（backend 跑 09／26／37，我跑 09／26），由 wave-close 的完整測試把關。

複看結論：ok，Important 0 條，無新增 Minor。
