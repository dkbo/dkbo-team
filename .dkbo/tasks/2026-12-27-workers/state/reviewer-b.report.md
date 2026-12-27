# workers-reviewer-b 報告（波 1，複看）
## 規格合規
驗收標準由另一位核對。這裡逐條核對 `waves/1.fix.md`，**全部修好**：

| 項目 | 結果 | 依據 |
|---|---|---|
| a.I1 dk-pending 不叫 herdr | ✅ | 讀碼；59 的測試過。多窗格照舊通知 |
| b.1 `--run` 被砍後卡死 | ✅ | 重現腳本：重跑會收掉半成品重切，之後 `dk-wave-open` 成功；分支上有 commit 時不動它 |
| b.2 待轉 `[BUG]` 被清掉 | ✅ | 重現腳本：結波 rc=1，在關人與 commit 之前擋下 |
| b.3 員工冒充領導回報 | ✅ | 重現腳本：rc=2、不落盤；`--relay --again` 可重印上一批（殘留見 Minor 2） |
| b.4 多行訊息 | ✅ | 重現腳本：整則併成一行送出，清單沒有殘列 |
| a.M1、沒綁 id 的提醒、`--force` 的說明 | ✅ | 重現腳本 |
| relay 鎖、`git status` 失敗、dk-wave-open 文字、install.sh 舊版 herdr | ✅ | 讀碼；install 那條 59 有測試 |
| shellcheck | ✅ | 37 全過（用領導給的 0.12.0） |
| backend-core 報告測試段、a.I2 的鍵數 | ✅ | 測試段已補；23 全過 |

## Important
無。

## Minor
修正引出或殘留的，都不擋結波：
1. `.dkbo/bin/dk-wave-close:13` 的 `--agent` 與待轉閘：收件人被 `--agent` 關掉、又不重派時，給他的待轉 `[FIXED]` 等訊息轉不出去，結波一直被拒，而提示叫人跑的 `--relay` 沒有用。只剩重派一位或 `--force`，後者會連其他閘一起跳過。已重現。建議 `--agent` 關人時順手清掉給他的待轉列並印出來。
2. `.dkbo/bin/dk-msg:109` 的身分檢查只擋「寄給 leader」。員工裸跑 `dk-msg <同事> …` 仍算領導發的，隔離的 reviewer 也一樣：rc=0、log 記成 `leader-login -> login-backend`，SendMessage 印在員工那邊，對方多半收不到。已重現。fix.md 只要求擋寄給 leader 的；真的子代理會不會走到，等 AC15 實測。

上一輪的其他 Minor 都已修好。

## 測試
都在暫存專案跑，沒有改 worktree 的檔。
- 59：36/36；60：29/29；43：16/16；23：12/12；37（shellcheck）：8/8。
- 自寫重現腳本 10 條：上一輪 7 條重跑，加上收件人被關、裸送同事、`--again` 三條。
- 沒跑整套（領導在跑），也沒有在真的 Claude Code 子代理裡跑過。
