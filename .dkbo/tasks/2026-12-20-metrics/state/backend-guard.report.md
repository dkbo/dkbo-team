# backend-guard 報告（波 1）
## 做了什麼
AC4：`.dkbo/hooks/dk-guard` 每次拒絕（exit 2）前，若 `DK_TASK_DIR` 非空且是可寫目錄，追加一行 `<YYYY-MM-DDTHH:MM> <代理名或 ?> <樣式名>` 到 `$DK_TASK_DIR/guard.log`。
- `_deny` 多設全域 `GUARD_PAT`（樣式名，取第一個參數）；新增 `_log_deny`，在 `main` 印 stderr 之前呼叫。
- 時間用 `date +%Y-%m-%dT%H:%M`，不 source common.sh；`DK_AGENT` 空寫 `?`，代理名內的空白換成 `_`。
- 寫入包在 `{ …; } 2>/dev/null || true`，寫失敗（guard.log 是目錄、目錄唯讀）一律吞掉，exit code 與 stderr 不變；用 `>>` 所以不會建目錄；放行路徑不呼叫它。
- 檔頭介面註解補一行說明。
- `tests/unit/40_guard.bats` 追加 9 條 `metrics AC4` 測試（共 35 條）。
## 測試
### 紅
先只加測試、未動 dk-guard：
`tests/run.sh tests/unit/40_guard.bats`
`not ok 27 metrics AC4 拒絕 git push 後 guard.log 恰一行…（`[ -f "$DK_TASK_DIR/guard.log" ]' failed）`
`not ok 28 metrics AC4 DK_AGENT 空時代理名寫 ?…（guard.log: No such file or directory）`
`not ok 29 metrics AC4 專案自訂樣式也記…（grep: guard.log: No such file or directory）`
（1..35，其餘 32 條 ok——放行不產生檔、DK_TASK_DIR 空／不存在／普通檔／寫失敗本來就不寫，這些是行為保護測試，紅的三條是「該寫卻沒寫」）
### 綠
實作 `_log_deny` 後同一條指令：`tests/run.sh tests/unit/40_guard.bats` → 1..35 全 ok（27–35 皆 ok，含唯讀目錄那條；本機非 root 所以沒 skip）。
另跑 `tests/run.sh tests/unit/40_guard.bats tests/unit/35_test_hygiene.bats tests/unit/37_shellcheck.bats tests/unit/03_kinds.bats tests/unit/14_install.bats tests/unit/25_docs_policy.bats`：111 條只有 `25_docs_policy` 的 `metrics AC5`（backend-docs 新加、對應它還沒寫的文件）紅，其餘全過；`shellcheck -x .dkbo/hooks/dk-guard` 零警告（hooks/ 不在 37 的檔案集合內，另外手跑）。
## 自我審查
- grep 引用：`dk-guard` 被 03_kinds（只查 settings 接線）、14_install（chmod）、25_docs_policy（文件詞）、37 引用，沒有寫死行數或計數斷言碰到我改的內容。
- 否定斷言用 `[ ! -e … ]`（既有測試也這樣寫，35_test_hygiene 通過）。
- 守住「不 source common.sh」：只用 `date`、`printf`。檔頭已 `export LC_ALL=C`，不影響日期格式。
- 本任務內領導跑主樹腳本，guard 的紀錄點不會對本任務生效，沒有宣稱已用到。
## 疑慮
- 樣式名在 bash -c 遞迴時取最後一次 `_deny` 的值，與實際印出的訊息一致。
- 任務目錄唯讀的測試在 root 下會 skip（按 brief）。
- `25_docs_policy` 目前紅屬 backend-docs 範圍，等它的文件寫完才轉綠。
