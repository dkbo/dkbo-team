# subworker-reviewer-p1 報告（計畫審查 第 2 輪）

第 1 輪的必改（p1 4 條、p2 3 條，guard 一條重複）逐條核對，全部解決：

| 第 1 輪 | 現在寫在哪 | 結果 |
|---|---|---|
| p1-1 同波 qa 由誰叫起來 | AC5 派工檔那句與斷言、AC6 提醒、AC11 run 篇步驟 | ✅ |
| p1-2 `workers` 欄位沒有 AC | AC8 定值與舊任務預設；全域約束加第三個例外 | ✅ |
| p1-3／p2-2 guard 找任務的鍵 | AC10 與 `dk_session_key` 同順序，兩種鍵各一條測試 | ✅ |
| p1-4 主樹警告漏新增檔 | AC7 開波快照、排除清單、三種情形的測試 | ✅ |
| p2-1 換 session 的綁定 | AC8 `--run` 與 `dk-resume <短名>` 重綁，用兩個 session id 測 | ✅ |
| p2-3 48_ws.bats 會紅 | AC9 補 `.gitignore`，檢查含 48_ws 斷言不改 | ✅ |

## 需求覆蓋
無必改。request 第 5 點「清上下文後怎麼接回」現在由 AC8、AC11 接住。

## 驗收標準可驗證性
無必改。改過的 AC5–AC12 都能判過或不過，AC12 也分得出「跑成／沒跑成」。

## 檔案所有權
無必改。`.dkbo/SUBAGENTS.md`、ENTRY.md 都有人擁有，成員間沒有重疊；qa 的獨佔資源已填；拿掉 dk-pending、dk-kind 沒有讓任何 AC 失去擁有者。

## 波次切法
無必改。波次表沒改，「做法」補的三句與它相符。

## Minor
1. AC7「不因 tab 欄 0 略過」：多窗格略過 tab 0 是為了放行 pm 這類 `worktree: false` 的顧問（dk-wave-open:19 的註解）。照現在的寫法，子代理任務裡名單上還有 pm 就開不了波。建議改成「角色檔 `worktree: false` 的照舊略過，其餘 `subagent` 列算還沒關」，18_wave_open.bats 各一條。
2. AC6「同波有待命的 qa」：「待命」在波次表是一種型態，同一條前面的「待命除外」正是那個意思，會被誤讀。建議改成「同波有在等上游的 qa」，並在 06_msg.bats 斷言這句提醒（現在只點名要測上鎖與返工）。
3. AC6：觸發提醒的 dk-msg 是 dev 子代理跑的，輸出只有它看得到。建議派工檔叫 dev 把這句放進最後的一句結果，領導才會直接看到；AC11 的 run 篇步驟仍是主要保障。
4. AC7 主樹快照：`git status --porcelain` 預設把整個未追蹤資料夾縮成一行，之後在裡面新增檔看不出來。建議寫明用 `--untracked-files=all`；多 repo 時每個 repo 的主樹各記一份。
5. 38_status.bats 會檢查每個 JSON 鍵都寫在 status-schema.md，而這兩份分屬 backend-flow 與 backend-docs。先改 dk-status 的人會暫時看到紅，建議在「做法」提一句，請 backend-docs 先補欄位。
6. ENTRY.md 劃給了 backend-docs，但 AC11 沒說要改什麼。建議補一句「子代理員工的身分以派工檔為準」。04_docs.bats 不准 ENTRY.md 出現 `LEADER.md`，改時留意。

## 測試
不適用: 計畫審查，沒有程式碼。只唯讀查了 dk-wave-open、install.sh 與相關 bats，沒跑測試。

## 結論
可以開工
