# subworker-reviewer-p2 報告（計畫審查 第 2 輪）

## 需求覆蓋
第 1 輪的必改逐條核對，全部解決：
| 第 1 輪 | 現在寫在哪 | 結果 |
|---|---|---|
| p2-1 換 session 接不回綁定 | AC8：`--run` 與 `dk-resume <短名>` 都綁到目前 session，13、10 用兩個 session id 測；AC11 限制有寫 | ✅ |
| p2-2／p1-3 guard 的鍵對不上 | AC10：順序與 `dk_session_key` 相同，兩種鍵各一條，斷言 guard.log 有員工名 | ✅ |
| p2-3 新連結弄紅 48_ws | AC9：路徑補進 `.gitignore`，48_ws 斷言不改照樣全過 | ✅ |
| p1-1 qa 由誰叫起來 | AC5 派工檔寫「寫 state 後結束」；AC6 記 `dev-done` 時提醒領導；AC11 run 篇有這一步 | ✅ |
| p1-2 `dk-status` 的 `workers` 沒定義 | AC8 定了欄名、值、舊任務的值；全域約束加了 38_status 例外 | ✅ |
| p1-4 主樹警告漏掉新檔 | AC7：含未追蹤與 cksum，三種情形都測 | ✅ |

沒有因此漏掉 request 的項目。

## 驗收標準可驗證性
改過的 AC5–AC12 都能明確判過或不過。無必改。

## 檔案所有權
新增的 `.dkbo/SUBAGENTS.md`、`.dkbo/ENTRY.md` 都歸 backend-docs，沒有重疊；qa 的獨佔資源已補。拿掉 dk-pending、dk-kind、43_pending 沒有影響，沒有 AC 要改它們。無必改。

## 波次切法
無必改。提醒一處同波先後：38_status.bats:325-328 會核對 JSON 的每個鍵都寫在 status-schema.md。backend-flow 加了 `workers`，要等 backend-docs 寫進 schema 才會綠。請 backend-docs 先寫這一行。

## Minor
- AC7「看 pane 欄 `subagent`、不因 tab 欄 0 略過」：多窗格會略過 pm（`worktree: false`，本來就 tab 0），照新寫法子代理任務裡還在名單上的 pm 會擋住開波。建議寫明 pm 照舊略過（例如看角色檔的 `worktree: false`），或寫明開波前要先 `dk-wave-close --agent` 收掉，並在 18_wave_open 測一條。
- `.dkbo/ENTRY.md` 劃給了 backend-docs，但 AC11 沒說要改什麼。建議補一句，例如「被派工檔叫起來的子代理以派工檔的身分為準」。
- 做法段說子代理任務不叫桌面通知，但 `dk-pending` 的通知現在沒人可改。它本來就吞掉失敗，沒裝 herdr 也不會壞，維持現狀即可。

## 測試
不適用: 計畫審查，沒有程式碼。只做唯讀查閱，沒跑 bats。

## 結論
可以開工
