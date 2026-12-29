Important 0 條

# reviewer-b 第 4 輪複看（波 1 增量 r3→r4，只看 dk-leader 的 sub_clear）
## 規格合規
由另一位核對。第 3 輪的 Important ✅ 修好。以下情形都是 `--run` 被砍後重跑，每一種都 exit 0、接著 `dk-wave-open 1` 成功；另外放的一個人自己的 worktree（資料夾暫時不在）登記都還在：
- 專案路徑是 symlink、半成品有 ignored 檔（第 3 輪的重現）：改名成 `.kept-1` 留著，重切成功。
- 專案路徑是 symlink、`$rwt` 已不在而登記還在：成功。
- 專案路徑是 symlink、整個 `.worktrees/` 都不在：成功。
- 只有 `.worktrees` 本身是 symlink、有 ignored 檔：成功。

## Important
無

## Minor
1. `.dkbo/bin/dk-leader` 的 `sub_clear`：`$rwt` 不在時，只比登記的路徑，不看登記的是哪個分支。
   - 觸發：人自己的 worktree（別的分支）剛好登記在同一個路徑，而且資料夾當下不在，又碰上 `--run` 被砍後重跑。要三件事湊在一起，機率極低。
   - 後果：那筆登記被收掉。分支與檔案都在，但 git 記的暫存狀態（index）會丟；重切後，搬走的那個資料夾的 `.git` 指標會指到任務的新 worktree。
   - 已重現：暫存過的檔變回未追蹤。不是這輪帶進來的：上一輪在非 symlink 路徑就是同樣的判斷（照程式讀的，沒重跑舊版）。
   - 建議：從 `git worktree list --porcelain` 同一段讀 `branch`，不是 `refs/heads/dk/<短名>` 就報錯。可以進 BACKLOG，不必為它再返工一輪。

## 測試
沒有跑專案的測試檔。重現都在 mktemp 夾具裡跑（腳本是 `/tmp/rvb/H.sh`），沒有改 worktree、主樹或它們的 git 狀態。沒有起真的子代理。
