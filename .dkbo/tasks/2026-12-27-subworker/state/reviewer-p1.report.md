## 需求覆蓋
- 條件 1（專案預設、開任務臨時改、中途不混用）：AC1、AC2、AC3 接住。
- 條件 2（全流程、紀錄、分檔）：AC4、AC7、AC9、AC11 接住；做不到的項目由 AC15 的限制清單接住。
- 條件 3（只支援 Claude、不默默改用）：AC8 接住，連混合名單都擋。
- 條件 4（單一任務不需要 herdr）：AC9、AC10、AC13 接住腳本主線，但有兩個缺口：
  - **必改 1（AC13、AC16、所有權表）**：沒有 herdr 的機器裝得起來，下一步 `/dkbo-init` 卻走不下去。init 篇第 1 步叫 `dk_kinds_available`，它的 kind 清單來自 `herdr agent start --help`（`.dkbo/lib/kinds.sh:25-34`）；沒有 herdr 就回空，等於「一個可用工具都沒有」。第 2a 步也叫 `herdr agent get`。`lib/kinds.sh` 不在任何人的可改欄。
    建議：backend 可改欄加 `.dkbo/lib/kinds.sh`；AC13 補「PATH 沒有 herdr、有 claude 時 `dk_kinds_available` 印出 claude（bats）；有 herdr 時輸出不變」；AC16 的 init 項點名第 1、2a 步在沒有 herdr 時怎麼做。
  - 另一個見「檔案所有權」必改 3。
- 條件 5（能力限制先查證）：「官方事實」段與 AC15 接住，但「清上下文後怎麼接回」漏了舊員工還活著的情況，見必改 2。
- 條件 6（文件、changes、bats）：AC14 至 AC17 接住。
- 條件 7（實跑）：AC18 接住。
- 「不做」清單與公開 repo 限制：全域約束接住。

## 驗收標準可驗證性
- **必改 2（AC6、AC9、AC16）**：沒有任何一條規定「還在跑的子代理要先停掉」。窗格模式的 `dk-spawn --resume`／`--handoff` 與 `dk-wave-close --agent` 會先 `herdr pane close` 舊窗格，舊員工一定停；子代理模式的腳本關不掉子代理，只刪 `.panes` 列。照現在的 AC 做完，換人、關逾時的 reviewer、`--force` 收波、`--abandon`，或 `/clear` 後照 AC6 指路重派時，舊員工可能還在同一個 worktree 寫檔、寫同一份 state，和新員工互蓋。
  可驗證的改寫：「`dk-spawn --resume`／`--handoff`、`dk-wave-close`（含 `--agent`、`--force`）、`dk-task-close --abandon` 遇到已登記 id、state 不是 done 的員工，印出要先用 TaskStop 停掉的 agent id；id 是別的 session 登記的，印『本 session 停不掉，先確認它已停再派』（bats grep 兩種訊息）」。AC16 的 run 篇同步寫「先停舊的、再派新的」與「`/clear` 之前先等員工做完或停掉」。`/clear` 後背景子代理會不會繼續跑，「官方事實」沒寫，要查證或實測後補一句。
- 其餘 AC 都附了檢查方式，可以判定過或不過。

## 檔案所有權
- 兩位成員的可改欄沒有重疊；獨佔資源沒有遺漏。
- **必改 3（全域約束第 6 條、AC9、backend 列）**：約束說子代理模式任何一條路徑都不得呼叫 `herdr`，但下面兩支在單一任務流程內會叫，檔案沒有任何人擁有：
  - `.dkbo/bin/dk-pending:65`：`add` 一律叫 `herdr notification show`。LEADER.md 要領導用它記待決事項。
  - `.dkbo/bin/dk-ship:45` 的 `notify`：`dk-task-close` 結尾的 `dk_deliver_after_close` 在有 `DK_PR_BASE` 的專案（本倉就是）會叫起 `dk-ship`，背景交付完成或停下時通知。
  兩處都吞掉失敗，沒有 herdr 時不會壞；問題是 backend 要嘛違反約束，要嘛越界改檔。二選一：(a) 兩個檔加進 backend 可改欄，AC9 的清單補 `dk-pending add`；(b) 約束改成「不得依賴 herdr；`dk-pending`、`dk-ship` 的桌面通知例外，失敗不影響流程」，並寫進 AC15 的限制。最保守的是 (b)。

## 波次切法
- 一波兩人合理：共用契約指定 backend 擁有，it-docs 只吃介面。沒有必改。
- AC18 不在波次表任何一列，由領導在波後做，可以接受；實跑找到的問題要另開修復波，建議在波次表後註一句。

## Minor
- AC7「記一次 `dev-done wave N`」：返工後再次全員交件要不要再記，沒寫。窗格模式會再推一次，建議寫明「每輪全員交件各一次」。
- AC7：員工忘了帶 `--as` 時，寄件人會被當成領導（session id 相同，分不出來）。建議子代理模式下領導對 leader 送訊直接拒絕，並提示 `--as`。審查切片範本 `templates/brief-reviewer*.md` 寫的是不帶 `--as` 的 `dk-msg leader`，也沒人擁有，更容易踩到。
- AC5：首段提示要寫出 `DK_ROOT` 的實際路徑。子代理沒有這個環境變數，而 PROTOCOL 與接手段落（`lib/prompt.sh` 的 `$DK_ROOT/methods/debugging.md`）都照字面引用它。
- AC4：`CLAUDE_CODE_SUBAGENT_MODEL_FORCE`、`CLAUDE_CODE_EFFORT_LEVEL` 有設時，`model` 行會跟實際不符。建議 `dk-spawn` 偵測到就在 stderr 警告，不只寫在文件。
- AC6：在 herdr 裡用子代理模式時，任務綁定用 pane id，`/clear` 後不變。「別的 session 登記的」要拿 `CLAUDE_CODE_SESSION_ID` 比，不能拿綁定鍵比，建議寫明。
- `templates/task.env` 加新的佔位符會讓 `tests/helpers.bash` 的夾具檢查失敗（`36_fixture.bats`），而 helpers 沒人擁有。用空字串預設再由 `dk-task-new` 寫值，或把 `tests/helpers.bash` 加進 backend。
- 所有權表的 backend 只讀欄 `.dkbo/**` 夠用；tests 清單逐檔列名很長，但沒有漏掉會動到的檔。

## 結論
要改 3 處
