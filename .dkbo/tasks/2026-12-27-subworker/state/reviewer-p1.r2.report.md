## 需求覆蓋
- 第 1 輪必改 1（沒有 herdr 時 init 偵測不到 claude）：已解決。AC13 加了 `dk_kinds_available` 的行為與 bats，AC16 點名 init 第 1、2a 步，`lib/kinds.sh` 已歸 backend。
- 改過的地方沒有讓任何需求漏接。
## 驗收標準可驗證性
- 第 1 輪必改 2（換人前沒停舊子代理）：已解決。AC6b 有兩種可 grep 的訊息，用 `CLAUDE_CODE_SESSION_ID` 比；「官方事實」、AC15、AC16 同步，也明說 `/clear` 的行為沒驗到。「只提醒、不擋」可接受：腳本查不到子代理是否還活著。
- AC4、AC5、AC7 的新增句都能明確判定。
## 檔案所有權
- 第 1 輪必改 3（不得呼叫 herdr 與 `dk-pending`、`dk-ship` 衝突）：已解決。約束第 6 條列為例外，兩支不改，不再需要擁有者。
- 新增的 `lib/kinds.sh`、`tests/helpers.bash` 只歸 backend，沒有重疊。
## 波次切法
無
## Minor
- 約束第 6 條說桌面通知的例外要「寫進限制」，但 AC15 的限制清單沒列這一項，it-docs 照 AC15 做會漏。建議在 AC15 補「`dk-pending`、`dk-ship` 仍會試著發 herdr 桌面通知，沒有 herdr 就沒有通知」。
## 結論
可以開工
