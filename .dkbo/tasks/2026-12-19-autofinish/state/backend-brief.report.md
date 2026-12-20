# backend-brief 報告（波 1）
## 做了什麼
- `.dkbo/templates/brief.md`：標頭第 4 行加 `結案方式：等人   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）`。
- `.dkbo/bin/dk-brief-check`：讀標頭（第一個 `## ` 之前）的 `結案方式：` 行，值取到三個連續空白或行尾、去頭尾空白；三個合法值之外 → `FAIL 結案方式: 值須為 等人、自動合併、自動合併並關 tab 三者之一`；沒有這一行不 FAIL、不 WARN。
- `.dkbo/bin/dk-task-new --gate1`：三道閘之後用同一個取法讀 brief，值不合法 `dk_die`（在 `gate1 approved` 之前，所以不記）；合法或沒有這一行 → `dk_env_set DK_FINISH wait|merge|merge-close`，記 `gate1 approved`（該行一個字不變），緊接著記 `finish <值>`。註解寫了凍結的理由（執行領導會改 brief，之後 `--auto` 只認 `DK_FINISH`）。
- 測試：`16_brief_check` 加 1 條（三值各過含有無尾註、非法值與空值 FAIL 且列出三個合法值、沒有這一行 → 輸出恰為 OK）；`05_task_new` 加 4 條（三值各自的 `DK_FINISH` 與 `finish` 行、`gate1 approved` 整行相等且只一條且 `finish` 緊接其後；非法值擋下、無 `gate1 approved`、無 `DK_FINISH`、INDEX 仍 planning；沒有這一行得 `wait`；凍結後改 brief 不影響）；`13_leader` 加 1 條（`--gate1` 寫 `merge` 後 `dk-leader --run`，`DK_FINISH` 仍是 `merge`）。
- `15_brief_lib`、`28_brief_review` 沒改（brief 切段函式不受影響）；`dk-leader --run` 只改寫 DK_TASK_TAB 等五鍵，不會洗掉 `DK_FINISH`，所以 AC2 的 ESCALATE 條件沒有觸發。
## 測試
### 紅
實作之前只加了測試、腳本與範本都還是舊的，在共用 worktree 直接跑（沒有 stash、沒有還原任何檔）：
`tests/run.sh tests/unit/16_brief_check.bats tests/unit/05_task_new.bats tests/unit/13_leader.bats`
```
1..115
not ok 41 結案方式: 三個合法值各過（有無尾註皆可）、非法值 FAIL 並列出三個合法值、沒有這一行照過   (16_brief_check.bats:345)
not ok 73 gate1 結案方式：三個合法值各自凍結成 DK_FINISH 並記 finish 行，gate1 approved 行仍整行相等   (05_task_new.bats:256, grep DK_FINISH 失敗)
not ok 74 gate1 結案方式：值不合法就擋下，沒有 gate1 approved、沒有 DK_FINISH   (gate1_with "全自動" 回 0 而不是 1)
not ok 75 gate1 結案方式：brief 沒有這一行（舊 brief）得 wait
not ok 76 gate1 結案方式：凍結後改 brief 不影響 DK_FINISH，也不會被改寫
not ok 115 --run 不洗掉 --gate1 凍結的 DK_FINISH   (13_leader.bats:394)
```
六條新測試全紅、其餘既有測試全綠；原始輸出存在 scratchpad 的 red.txt。
### 綠
實作後同一組指令加上 15、28、35、37：
`tests/run.sh tests/unit/05_task_new.bats tests/unit/13_leader.bats tests/unit/15_brief_lib.bats tests/unit/16_brief_check.bats tests/unit/28_brief_review.bats tests/unit/35_test_hygiene.bats tests/unit/37_shellcheck.bats`
```
ok 32-35 gate1 結案方式：…（四條）
ok 74 --run 不洗掉 --gate1 凍結的 DK_FINISH
ok 130 結案方式: 三個合法值各過…
```
- `shellcheck -x .dkbo/bin/dk-task-new .dkbo/bin/dk-brief-check` 零警告。中途 `fin_val=wait` 被 SC2209 抓到，改成加引號的 `fin_val="wait"`。
- 完整測試（送 DONE 前跑一次，同波夥伴的檔案還在寫）：`tests/run.sh` → 913 條、911 ok、1 條 not ok：`#485 AC6: 真合併中途失敗（exit 4）不關 tab、不發已自動合併`（`12_task_close.bats:602`，backend-close 的檔與腳本，不是我改的）。05／13／15／16／28／35 全綠。`37_shellcheck` 在我只跑 7 個檔那次紅，原因是 `dk-task-close` 的 SC2013／SC2016（backend-close 的檔、當時還在改），完整測試那次已不在紅清單。
## 自我審查
- 取值規則複製在 `dk-brief-check` 與 `dk-task-new` 兩處（`lib/brief.sh` 不在我的可改欄），兩處註解互相指向；之後要改取法得兩邊一起改。
- 只看標頭是刻意的：內文有以 `結案方式：` 開頭的行不影響判定。
- `--gate1` 先 `dk_env_set` 再記 `gate1 approved`：若 `dk_process` 之後失敗會留下 `DK_FINISH` 但沒有閘紀錄，下次 `--gate1` 會重寫同一個值，無害。
- 「凍結」靠的是 `DK_FINISH` 只在 `--gate1` 寫一次、之後 brief 不再被讀；測試 #76 斷言改 brief 後鍵值不變，但它證明的是「沒人回頭讀」，不是對 `.task.env` 的寫保護。
- 本任務領導跑的是主樹腳本，這些新行為在本任務內沒有生效，report 不宣稱已用到。
## 疑慮
- 完整測試的 #485 不屬於我，backend-close 要自己看；`dk-task-close` 的 shellcheck 警告也是。
- `templates/brief.md` 的標頭多了一行，其他測試若寫死標頭行數會受影響，完整測試沒有因此變紅。
