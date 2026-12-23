# reviewer-a 報告（波 1，單波＝整枝評議）
審的是 `waves/1.diff`（sums 與審查結束時的 worktree 一致）。Important 0、Minor 2。

## 規格合規
- ✅ AC1 `testred()`（`.dkbo/bin/dk-metrics:44`）由波審查「測試紅」欄（:81）與待歸屬條件 (b)（:209）共用；形狀對過 `.dkbo/bin/dk-wave-close:142-181,215` 四種寫法（單 repo、多 repo、`skipped (no change)`、`skipped (no <key>)`）。brief 要的測試情境都有（`tests/unit/41_metrics.bats:610`）。例外見 Minor 1。
- ✅ AC2 總數與逐樣式表都用 `NF >= 3`（`.dkbo/bin/dk-metrics:125-126`）；`.dkbo/README.md` 定義已同步；測試含空行與 2 欄壞行（`tests/unit/41_metrics.bats:232`）。
- ✅ AC3 成功只收 stdout、不寫暫存檔；失敗照舊印第一行（`.dkbo/bin/dk-metrics:324`，呼叫端 :385、:431）。兩條測試都有（`tests/unit/41_metrics.bats:645`、`:655`）。
- ✅ AC4 補了「逾時熔斷 0」「大類：額度 0」；`||` 退路拿掉並改 `grep -qxF` 整行比對；Important 寫死 1，與 `tests/fixtures/README.md:25` 相符。只有收緊，沒有放寬。
- ✅ AC5 `pm`、`pm-*` 不印，其他 dev 照印一次（`.dkbo/bin/dk-msg` 返工提醒段；`tests/unit/06_msg.bats:677`）。
- ✅ AC6 訊息帶 sha 與來源（`.dkbo/bin/dk-task-close:263`、`:405`）；exit 1、不合併、保留 worktree 與分支不變；其他失敗路徑沒有輸出，訊息照舊。結波 sha 與 `DK_BASE` 兩種來源都測了（`tests/unit/12_task_close.bats:958`）。
- ✅ AC7 兩處各補半句，`.dkbo/skills/run/SKILL.md` 仍是 58 行。
- ✅ AC8 兩份 README 補齊兩個檔，一致性測試涵蓋兩份並去掉行尾註解（`tests/unit/37_shellcheck.bats`）。
- ✅ AC9 BACKLOG 恰好刪六列、沒有新增或改動其他列；`changes/2026-12-23-minorfix.md` 格式合規，`+7` 與實際新增條數（4＋1＋1＋1）相符。
- ✅ AC10 紅綠證據齊全，四個相關檔我重跑過全綠、無 skip。完整 1147 條我沒有重跑，採 backend 報告的數字；backend 在那次之後改過 SKILL 一個標點，只補跑了文件測試，結波的測試閘會再跑一次全套。
- ✅ 全域約束：13 個檔都在所有權內；沒有新增依賴、bin、設定鍵、環境變數；差異裡沒有 bash 4 語法、`| grep -q`、`! cmd` 斷言；行格式、總表欄位、`CHANGELOG.md`、`VERSION` 未動。

## Important
無。

## Minor
先前各波累積的 Minor：無（單波），沒有要 triage 的。以下兩條都可以留著，不必在 merge 前修。
1. `.dkbo/bin/dk-metrics:44` 第一個條件 `tests failed` 後面沒有錨到 ` (`：多 repo 第一個 repo 的名字以 `failed` 開頭時（`failed_jobs` 合乎 `lib/repos.sh:12` 的命名規則），全綠也判成紅。實測 `wave-close 1 tests failed_jobs ok (./t.sh) web ok (./t.sh) 2 agents closed` 在 mawk、gawk --posix、busybox awk 都回 1。「測試紅」欄舊碼就這樣；待歸屬那邊舊碼比對整個第 4 欄，是這次才會誤判。改成 `tests failed \(` 即可。實際上幾乎不會有這種 repo 名。
2. `.dkbo/bin/dk-metrics:324` 失敗時把 `dk-timeline` 跑兩次；`--all`（:431）不用錯誤訊息，也多付一次。只在失敗時發生，唯讀，不影響結果。

## 測試
都在 scratchpad 的獨立副本跑，沒有動共用 worktree。
- 改後的碼：`41_metrics` 33/33、`06_msg` 69/69、`12_task_close`＋`37_shellcheck` 118/118，not ok 0、skip 0。41 那 33 條來自一次四檔合跑，跑完 41 後我停掉它，其餘三檔另分兩份重跑完。
- 舊碼（`git archive HEAD`）配新測試：AC1、AC2、AC3（成功但有 stderr）、AC5、AC6、AC8 六條 not ok；AC3 失敗路徑與 AC4 在舊碼就綠，與 backend 的說明一致。
- `shellcheck`（README 新指令的整份清單）：rc=0、零輸出。
- `testred` 另用 9 行樣本在 mawk、gawk --posix、busybox awk 各跑一次，三者結果相同。BSD awk 與 bash 3.2 本機沒有，未驗。
