# backend-wire 報告（波 1）
## 做了什麼
- 新增 `.dkbo/hooks/claude-employee.settings.json`：只有一個 PreToolUse、matcher `Bash`、command `"$DK_ROOT"/hooks/dk-guard`（不寫死絕對路徑）。
- 三個 kinds 檔各加 `kind_guard_args`：claude 回 `--settings $DK_ROOT/hooks/claude-employee.settings.json`（DK_ROOT 當下的絕對路徑），codex、agy 回空。`kind_args` 一個字沒動，旗標走新函式。
- `kinds/claude.sh` 加 `KIND_BLOCK_GRACE_SEC=150` 與依據註解（AC6 只做這一行與註解；`dk-watch` 讀取由 backend-watch 負責）；codex、agy 不設。
- `dk-spawn`、`dk-chore` 把 `kind_guard_args` 接在既有參數（含 `--name`）之後；`dk-leader` 沒碰。
- `dk-chore` 在 `.sessions/chores/<agent>` 多寫一行 `kind=<kind>`（契約「雜務記錄檔 kind 行」）。
- `install.sh`：`.dkbo/hooks/dk-guard` 存在時 chmod +x（檔不存在不報錯，舊版升級與 backend-guard 交件前都安全）。
- 測試：`03_kinds` +4（kind_guard_args 回傳值、三個 kind 皆宣告且 kind_args 不含 --settings、settings JSON 形狀、寬限變數）、`07_spawn` +1、`11_chore` +1（含 `kind=` 行）、`14_install` +1（夾具放假 dk-guard、裝完有執行權限）。
- `07_spawn` 既有四條以 `--name …$` 結尾的斷言改了期望值（行尾多了 ` --settings <DK_ROOT>/hooks/claude-employee.settings.json`）：只隨行為改期望，語意不變。
- `claude --version`：`2.1.353 (Claude Code)`；`claude --help` 的 `--settings` 那行原文：`  --settings <file-or-json>             Settings file or JSON string to load`（只看說明，沒啟動 agent）。
## 測試
### 紅
指令：`tests/run.sh tests/unit/03_kinds.bats tests/unit/07_spawn.bats tests/unit/11_chore.bats tests/unit/14_install.bats`（先寫 7 條新測試、實作前）
輸出（節錄，7 條 not ok，原因都是功能還不存在）：
```
not ok 23 kind_guard_args: claude 回 --settings <DK_ROOT 絕對路徑>/hooks/claude-employee.settings.json，codex 與 agy 回空
# (in test file tests/unit/03_kinds.bats, line 171)
#   `dk_kind_load claude; [ "$(kind_guard_args)" = "--settings $DK_ROOT/hooks/claude-employee.settings.json" ]' failed
# /home/bal/project/teamflow/.worktrees/noprompt/tests/unit/03_kinds.bats: line 171: kind_guard_args: command not found
not ok 24 kind_guard_args: 三個 kind 都宣告了它，且 kind_args 的輸出不含 --settings
# (in test file tests/unit/03_kinds.bats, line 177)
#   `grep -q '^kind_guard_args()' "$DK_ROOT/kinds/$k.sh" || { echo "$k 沒有 kind_guard_args"; false; }' failed
# claude 沒有 kind_guard_args
not ok 25 claude-employee.settings.json：只有一個 PreToolUse、matcher Bash，command 不寫死絕對路徑
# (in test file tests/unit/03_kinds.bats, line 184)
#   `jq -e . "$f" >/dev/null' failed with status 2
# jq: error: Could not open file /tmp/tmp.sVGpdzbgkH/.dkbo/hooks/claude-employee.settings.json: No such file or directory
not ok 26 KIND_BLOCK_GRACE_SEC：claude 是 150，codex 與 agy 不設
# (in test file tests/unit/03_kinds.bats, line 193)
#   `[ "$( . "$DK_ROOT/kinds/claude.sh"; echo "${KIND_BLOCK_GRACE_SEC:-0}")" = 150 ]' failed
ok 27 spawn splits with env, starts agent with tier flags, sends first prompt
--
not ok 71 noprompt AC4: claude 員工的 agent start 接 --settings <DK_ROOT>/hooks/claude-employee.settings.json，codex 員工不帶
# (in test file tests/unit/07_spawn.bats, line 379)
#   `[[ "$start" == *" --name login-qa --settings $DK_ROOT/hooks/claude-employee.settings.json" ]]   # 接在既有參數（含 session 名）後面' failed
ok 72 chore without code splits from current pane in project root
--
not ok 114 noprompt AC4: claude 雜務員工的 agent start 接 --settings，記錄檔寫 kind=；codex 雜務員工都不帶
# (in test file tests/unit/11_chore.bats, line 432)
#   `[[ "$start" == *" --name chore-frontend-1 --settings $DK_ROOT/hooks/claude-employee.settings.json" ]]' failed
ok 115 install creates symlinks, entry files, gitignore; idempotent
--
not ok 128 noprompt AC4: install.sh 的 chmod 涵蓋 .dkbo/hooks/dk-guard
# (in test file tests/unit/14_install.bats, line 114)
#   `[ -x .dkbo/hooks/dk-guard ]' failed
```
### 綠
同一指令（實作與 07 既有四條斷言改期望值之後）：
```
ok 總數: 128；not ok: 0
ok 23 kind_guard_args: claude 回 --settings <DK_ROOT 絕對路徑>/hooks/claude-employee.settings.json，codex 與 agy 回空
ok 24 kind_guard_args: 三個 kind 都宣告了它，且 kind_args 的輸出不含 --settings
ok 25 claude-employee.settings.json：只有一個 PreToolUse、matcher Bash，command 不寫死絕對路徑
ok 26 KIND_BLOCK_GRACE_SEC：claude 是 150，codex 與 agy 不設
ok 71 noprompt AC4: claude 員工的 agent start 接 --settings <DK_ROOT>/hooks/claude-employee.settings.json，codex 員工不帶
ok 114 noprompt AC4: claude 雜務員工的 agent start 接 --settings，記錄檔寫 kind=；codex 雜務員工都不帶
ok 128 noprompt AC4: install.sh 的 chmod 涵蓋 .dkbo/hooks/dk-guard
```
另跑 13_leader、23_leader_kind、20_review、27_qa_gate、10_resume、35_test_hygiene、37_shellcheck：13、20、27、10、35、37 全綠，23 只有「settings.env 有整波逾時這個鍵」一條紅（見疑慮）；`shellcheck .dkbo/bin/dk-spawn .dkbo/bin/dk-chore .dkbo/install.sh .dkbo/kinds/*.sh` 零警告。

完整測試（送 DONE 前跑一次，共用 worktree，同波夥伴的檔也在內）：`tests/run.sh` → 851 ok、3 not ok，37_shellcheck 實跑（「全域約束的檔案集合 shellcheck 零警告」ok，不是 skip）。3 條紅都不在我的所有權、也都不是我的改動造成：
- 23_leader_kind.bats:41「settings.env 有整波逾時這個鍵」：期望 DK_ 鍵數 11，backend-guard 依 AC3 加了 `DK_GUARD_DENY_RE` 後是 12。
- 26_watch_events.bats:329「AC6 events: 訂閱沒命中但畫面讀不到時不誤記自解」：backend-watch 本波新寫的測試，它的 dk-watch 實作還在進行中。
- 34_kind_down.bats:43「dk_kind_recover_epoch: codex 算術得 exact」：測試寫死 `2026-11-11T15:15`，今天是 2026-12-19，目標時間已過所以走 guess。是既有的時間腐化，與本任務無關。
## 自我審查
- 旗標位置：`kind_guard_args` 接在 `--name` 之後，所以 07 既有四條行尾錨定的斷言要改期望值（claude 員工每一條 `agent start` 都多尾巴）；沒有放寬或刪除任何斷言，語意不變。
- `13_leader`、`23_leader_kind` 沒改檔；領導參數不含 `--settings`（`kind_args` 輸出一字未動，03_kinds 新增一條斷言守著）。
- `install.sh` 的 chmod 做成「檔在才 chmod」：不加條件的話 backend-guard 交件前、或升級自沒有 hooks/ 的舊版時 `set -e` 會讓整個 install 失敗。
- 試過並排除：把 `--settings` 併進 `kind_args`（會改 dk-leader 與 13／23 的輸出，違反約束）；用 `--settings` 的 JSON 字串而不是檔案路徑（路徑才符合契約「`--settings <DK_ROOT>/hooks/…json`」且 `"$DK_ROOT"` 由 hook 執行時的環境展開）。
- 本波的 hook 與寬限不會在本任務內生效（領導與員工都跑主樹腳本），所以以上都只有單元測試與 stub 驗證，沒有實跑。
## 疑慮
- `23_leader_kind.bats:41` 要把 11 改 12：已 `[ESCALATE]` 給領導，該檔無人擁有，brief 又說 13／23「未改且仍綠」，兩者衝突。
- 34_kind_down 的 `2026-11-11` 寫死日期（見上），建議另派雜務改成相對現在的日期。
- `DK_ROOT` 路徑含空白時 `--settings` 會被切斷（`$args` 不加引號展開，與既有 `--add-dir` 同一個限制）。
- 雜務記錄檔的 `kind=` 在 `dk-chore` 寫入時就是最終的 kind（含 `--kind` 覆寫）；舊記錄檔沒有這行，backend-watch 視為寬限 0。
