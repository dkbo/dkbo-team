# lightroute-reviewer-a 報告（波 1，第 3 輪）
只看 `waves/1.r3-delta.diff`，對照起點 b5071ca。全部是讀碼，照交代沒有跑任何測試。

## 規格合規
- ✅ 舊雜務的測試指令回到起點的行為：
  - `common.sh` 的 `dk_settings` 與 `dk__settings_local` 跟 b5071ca 一字不差；整個檔跟起點只差超時提醒那一段。`repos.sh`、`tier.sh` 沒動。
  - `dk-chore-close:232-233` 不是輕量就照舊走 `dk_settings --project-tests`。前面新加的 `dk_settings` 只在輕量時跑，`dk_light_overdue` 在子殼裡載設定，都不會把值留給舊雜務。
  - 所以多 repo 只寫在本機的測試指令，舊雜務照跑、紅了 exit 7，我 r2 的 Minor 1 解決了。62 的測試也改成守這個行為。
  - 舊雜務跟起點仍有一處不同，不是這輪改的：沒有執行記錄、INDEX 又有找不到記錄的輕量雜務時，只能 `--abandon`。上一輪已寫明。
- ✅ 輕量兩處都有清：派工 `dk-chore:68`（在子殼裡）、收尾 `dk-chore-close:232`，都用 `dk_light_settings`，先清再載。收尾從清掉到取用測試指令之間，沒有再載一次設定。`--review`、`--fix` 不用測試指令，不必清。AC1b 仍成立。
- ✅ 鎖失敗善後：
  - 新人起來但記錄寫不進去：關掉剛開的 pane，記錄保持原樣，重跑同一條指令走得通；換人時舊 pane 已關，訊息有講。
  - 送不到又換不回記錄：訊息照實說「寫成已指派」，建議的 `--handoff` 在 `--review` 與 `--fix` 兩邊都走得通。
  - 兩條路都是 exit 非 0，沒有找到會因此放行合併的路。
- ✅ `SUBAGENTS.md` 補的空窗說明，跟 `dk_worker_ended` 與輕量的 `wmix`／`rmix` 實作一致。
- ✅ `changes/`：拿掉不再成立的 `fix(chore)`，補了輕量只認 `settings.env`；測試數 +91 的加總與 61、62 的條數都對得上。

## Important
無。

## Minor
無。

## 測試
沒跑，照這輪的交代。61、62 新增與改過的測試只讀過內容，沒有自己驗證是綠的。
