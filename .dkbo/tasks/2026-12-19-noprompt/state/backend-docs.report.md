# backend-docs 報告（波 1）
## 做了什麼
- `.dkbo/PROTOCOL.md` 停止條件第二段（原第 40 行，仍是一行）：刪掉 acceptEdits 與「等人按」的說法，改成正面指示——claude 員工的危險指令被 guard 當場拒絕（訊息以 `dkbo guard:` 開頭），照替代做法、做不到 ESCALATE、不換寫法繞過；scratchpad 不用清；worktree 內刪檔用 `rm -r <一個寫明的路徑>`，不帶 `-f`、不用萬用字元、不用 `$(…)`。第一段未動。全檔仍 76 行，`grep -c acceptEdits` = 0。
- `.dkbo/skills/run/SKILL.md`：員工 `[BLOCKED]` 那一條改寫（仍是一行，全檔 58 行）：claude 的審批守望先等 `KIND_BLOCK_GRACE_SEC` 秒，推來的 `[BLOCKED]` 代表沒自解；`block self-cleared` 不用處理；被 guard 擋下的指令不產生 `[BLOCKED]`；重派流程照舊。
- `.dkbo/README.md`：目錄表 `kinds/` 列補 `kind_guard_args` 與 `KIND_BLOCK_GRACE_SEC`、新增 `hooks/` 列；疑難排解「員工卡住不動」改寫成寬限後才通知；新增「## 員工 guard」一節（擋什麼、只對 claude 員工、失敗放行、`DK_GUARD_DENY_RE`、來源與授權檔位置、rsync 升級要確認執行權限）。`.dkbo/README.md` 沒有獨立的 settings 鍵列表，`DK_GUARD_DENY_RE` 放在新一節。
- `README.md`／`README.en.md`：目錄樹的 settings.env 鍵列補 `DK_GUARD_DENY_RE`，加一行 `hooks/`。兩份都沒有授權資訊段，授權不動。
- `CHANGELOG.md` Unreleased：feat(guard)、feat(watch)、docs(protocol)、test 各一條，另加「升級（hooks 與寬限）」一條，含 AC9 列的六點提醒。「測試：N bats（+M）」見下，待全套實跑後填。
- `tests/unit/25_docs_policy.bats`：新增三條（AC7、AC8、AC9）。`04_docs`、`21_version` 沒改：`21_version` 檢查的是第一個 `## <版號>` 節（0.21.0），Unreleased 不在其內，本來就綠。
- 動手前依約定 `grep -l` 過引用檔：PROTOCOL.md、run SKILL、README 相關測試只有 04／21／25，都在我的可改欄。
## 測試
### 紅
指令：`tests/run.sh tests/unit/25_docs_policy.bats`（新增三條後、改文件前）
```
not ok 19 noprompt AC7: PROTOCOL 停止條件改成正面指示，不再說 acceptEdits 與等人按
# refute_grep: 不該命中卻命中了: acceptEdits /tmp/tmp.JG72DwE856/.dkbo/PROTOCOL.md
not ok 20 noprompt AC8: run SKILL 的 [BLOCKED] 條講寬限、自解與 guard
#   `grep -qF 'block self-cleared' "$f"' failed
not ok 21 noprompt AC9: .dkbo/README.md 有員工 guard 一節與新的鍵、變數、函式；CHANGELOG Unreleased 有三條與升級提醒
# .dkbo/README.md 缺 員工 guard
```
### 綠
指令：`tests/run.sh tests/unit/25_docs_policy.bats tests/unit/04_docs.bats tests/unit/21_version.bats`（改完文件後）
```
1..37
ok 19 noprompt AC7: …
ok 20 noprompt AC8: …
ok 21 noprompt AC9: …
（37 條全部 ok，無 not ok）
```
### 全套
三位 dev 的 `[DONE]` 到齊後在 worktree 跑 `tests/run.sh`：rc=0、`1..856`、856 條全 ok、無 `not ok`；`37_shellcheck`（ok 809）是實跑不是 skip，`35_test_hygiene` 綠。條數 806 → 856（+50）：`40_guard` 23、`09_watch` 12、`26_watch_events` 5、`03_kinds` 4、`25_docs_policy` 3、`07_spawn` 1、`11_chore` 1、`14_install` 1（`23_leader_kind`、`34_kind_down`、`37_shellcheck` 只改期望值或檔案集合）。CHANGELOG 的「測試：856 bats（+50…）」是這個實跑值。
全套之後我又只改了 `.dkbo/README.md` 與 `CHANGELOG.md` 的文字（對齊 `dk-guard` 實作：切段含 `&`、背景 `&` 不再列為缺口、非法 ERE 只略過自訂樣式），再跑 `04_docs`、`21_version`、`25_docs_policy`、`35_test_hygiene` 共 42 條全 ok；沒有增減任何測試。
watch 回報的 `34_kind_down` 紅，我實跑時已綠（guard 依 DECISION 改了鍵數期望值），沒有另外驗證「基準版也紅」那句。
## 自我審查
- 三處改寫都沒加行數：PROTOCOL 76 ≤120、run SKILL 58 ≤60。
- 名稱與行格式逐字照共用契約：`dkbo guard:`、`block self-cleared <agent> <N>s`、`KIND_BLOCK_GRACE_SEC`、`DK_GUARD_DENY_RE`、`kind_guard_args`、`hooks/dk-guard`、`hooks/claude-employee.settings.json`、`hooks/LICENSE-mattpocock-skills`。
- 文件沒寫下游專案名與員工名；沒宣稱「本波已用到」，CHANGELOG 明寫 hook 與寬限尚未實跑驗證。
- 紅測試的 25_docs_policy 取紅是在工作樹內先寫測試後直接跑（文件當時尚未改），沒有用 stash 或 checkout。
## 疑慮
- guard 的已知缺口（`xargs rm`、`find -delete`、`eval`、子殼、`{ …; }`）寫進了 `.dkbo/README.md` 與 CHANGELOG；背景 `&` 依 `dk-guard` 實作是切段分隔符，不列缺口（與 brief AC2 的缺口清單不同，已按實作寫）。
- 文件對 guard 的敘述已對照 `dk-guard` 檔頭一次。`dk-guard` 檔頭仍寫「員工跑在 acceptEdits 模式」，那是 backend-guard 的檔，與 PROTOCOL 的 `grep -c acceptEdits` 無關（只查 PROTOCOL），但措辭可讓領導留意。
- hook 與寬限在本任務內不會生效（領導跑主樹腳本），文件與 CHANGELOG 都標「尚未實跑驗證」，我沒有實測。

## 修復：reviewer Minor 1、2（[BUG] 來自領導）
- 根因：Minor 1，我把 backend-watch 回報的「鍵數 11→12 紅」套到 `34_kind_down` 上，沒對 diff 核實；實際 34 改的是過期的寫死日期（2026-11-11→2030）。Minor 2，我把 `dk-guard` 的兩種失敗放行併成一句，沒分「整條放行」與「只略過自訂樣式」。
- 紅：`tests/run.sh tests/unit/25_docs_policy.bats` → `not ok 21 … # README 的失敗放行沒寫整條放行`（新增斷言：README 失敗放行分兩種、CHANGELOG 不再說 34 改鍵數且寫明日期）。
- 綠：同一指令改字句後，`04_docs`、`21_version`、`25_docs_policy`、`35_test_hygiene` 共 42 條全 ok。
- Minor 3（`dk-guard` 檔頭 acceptEdits）、4、5 不在我的檔案範圍，未動。

## 修復後全套（guard、watch 的 [FIXED] 到齊後）
- 指令：worktree 內 `tests/run.sh`；結果：rc=0、`1..861`、861 條全 ok、無 `not ok`（`37_shellcheck` 實跑）。806 → 861（+55）：`40_guard` 26、`09_watch` 12、`26_watch_events` 7、`03_kinds` 4、`25_docs_policy` 3、`07_spawn` 1、`11_chore` 1、`14_install` 1。
- CHANGELOG「測試：861 bats（+55…）」已更新；feat(guard) 條補上 guard 新認得的前綴（`time`／`nohup`／`exec`／`timeout` 與 `if`／`then`／`else`／`elif`／`do`／`while`／`until`／`!`）與 `$( … )`／heredoc 內文照 shell 規則走；`.dkbo/README.md` 的「員工 guard」同步。
- 文字更新後再跑 04／21／25／35 共 42 條全 ok。
