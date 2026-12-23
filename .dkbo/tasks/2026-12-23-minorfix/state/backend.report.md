# backend 報告（波 1）
## 做了什麼
- AC1 `.dkbo/bin/dk-metrics`：新增 `testred()`，波審查「測試紅」欄與待歸屬條件 (b) 共用。紅＝`tests failed…` 開頭，或該行同時有 ` failed (` 與 `, forced)`（多 repo 不限第幾個 repo；指令文字只有 `failed` 不算）。
- AC2 同檔：「guard 擋下」總數改用 `NF >= 3`，與逐樣式表一致；`.dkbo/README.md` 定義同步。
- AC3 同檔：`timeline()` 成功只收 stdout；失敗時不寫暫存檔、再跑一次取 `2>&1` 的錯誤。
- AC4 `41_metrics`：補「逾時熔斷 0」「大類：額度 0」；彙總斷言拿掉 `||`、改整行比對；flowgap 逐波 Important 寫死 1。
- AC5 `.dkbo/bin/dk-msg`：收件者成員名是 `pm`／`pm-*` 不印返工提醒。
- AC6 `.dkbo/bin/dk-task-close`：**重現得出來**（BACKLOG 原本是讀碼推論）。`sync_state` 對起點 sha 做 `rev-parse --verify`，找不到就回傳「repo 裡找不到 <sha>（來自 …）」，`sync_query_failed` 把它併進原訊息；其他失敗路徑訊息不變、exit 1 不變。
- AC7 `skills/run/SKILL.md`：兩處各補半句，行數維持 58。
- AC8 `README.md`／`README.en.md` 的 shellcheck 指令補兩個檔；`37_shellcheck` 加一條比對兩份 README。
- AC9 `BACKLOG.md` 刪六列（diff 只有 6 行刪除）；新增 `changes/2026-12-23-minorfix.md`。
## 測試
### 紅
指令（新測試寫好、實作前）：`tests/run.sh tests/unit/41_metrics.bats tests/unit/06_msg.bats tests/unit/12_task_close.bats tests/unit/37_shellcheck.bats`（220 條，rc=1）
```
not ok 13 minorfix AC2 guard.log：空行與 2 欄壞行不算，總數等於各樣式之和
not ok 31 minorfix AC1 多 repo 結波：任一 repo failed 就算測試紅…（期望測試紅 1 1 1 1 0 0 1，實得全 0）
not ok 32 minorfix AC3 時間節：dk-timeline 成功時的 stderr 不混進去（實得多一行「警告-STDERR」）
not ok 102 minorfix AC5: 領導送 [BUG] 給 pm／pm-* 不印返工提醒…（refute_grep 命中提醒）
not ok 215 minorfix AC6: 結波 sha 或 DK_BASE 在 repo 裡找不到…（訊息沒有「找不到 deadbee」）
not ok 220 README.md 與 README.en.md 的 shellcheck 清單…（缺 .dkbo/hooks/dk-guard、tests/run.sh）
```
AC3「失敗時印第一行」那條是守住既有行為，舊碼本來就綠。AC4 是收緊斷言、AC7 是文件，不取紅。
### 綠
同一條指令（實作後）
```
1..220，ok 220 條，not ok 0，無 skip，rc=0
```
完整測試：`tests/run.sh` → `1..1147`，ok 1147、not ok 0、skip 0（含 `37_shellcheck`）。完整測試期間我改過 `skills/run/SKILL.md` 一個標點，之後補跑讀 skills 的 11 個文件測試檔：215 條全過。
## 自我審查
- AC1–AC10 逐條對過；diff 只動所有權表內 13 個檔，process.md／messages.log／guard.log 行格式、總表 24 欄與各節標題未動。
- AC1 的判斷式在 mawk 與 gawk 各驗過一次（結果一致）；BSD awk 與 bash 3.2 本機沒有，未驗。
- AC6 排除過：`sync_eligible` 只看 DK_BASE 非空，壞 sha 走得到 `sync_state`；`--auto` 由 ⑩ 先退回、走不到這條。
- 寫測試時第一次的 heredoc 分隔字撞名，幾行測試碼被當指令執行（寫向 `/tasks`、`/.dkbo`，全部失敗）；確認過 worktree 無變更、根目錄沒有多出東西。
## 疑慮
- AC1 的判斷靠字樣：若某個測試指令文字本身同時含 ` failed (` 與 `, forced)` 且結果全綠，會誤判為紅。實際指令不會長這樣，沒有改成解析括號（指令裡不成對的括號反而會讓解析出錯）。
- AC3 失敗路徑會把 `dk-timeline` 跑兩次（唯讀，只在失敗時）；`--all` 多個任務都失敗時會多花一倍時間。
