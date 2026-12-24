# shipci-reviewer-a 報告（波 3，修復波）
結論：Important 0 條。①–⑦ 都做到了，上一輪的 Important 1 已修好。新增 Minor 1 條，可以留。差異包與 worktree 現況一致。

## 規格合規
- ✅ ① AC6 有人要求修改就不合併（`.dkbo/bin/dk-ship:592-593`）：不看 `reviewDecision`，目前與較舊 commit 都算，exit 3，訊息寫明幾人與「複審或 dismiss」。之後改為核准或被 dismiss 的人不算；只補一則 COMMENTED 的仍算。
- ✅ ② minor 5（`watch_review`）：查詢失敗時沿用上一輪的 `ask`，逾時照樣通知領導，人數用的是上一次查到的值。
- ✅ ③ minor 6（`pr_ready_task`）：波已結而 pane 還開著 → 逐一列出 `dk-wave-close --agent <員工>`；波沒結時訊息不變。
- ✅ ④ minor 10（`mark_merged`）：合併後狀態顯示「已合併」；清掉 pid，還在跑的監看自行結束、不把結論蓋回去。合併成功但 pull 失敗時也顯示「已合併」，與事實相符。
- ✅ ⑤ minor 8（`.dkbo/skills/run/SKILL.md:39`）：合併那一步補了主分支未推會 exit 3；「會擋」那句與 ① 一致；仍是 60 行。
- ✅ ⑥ `changes/` 記 +87，與 `@test` 數相符（45_ship 77、25_docs_shipci 10）。
- ✅ ⑦ `.dkbo/README.md:116` 補上條件，與程式一致。
- ✅ AC5：監看的分流邏輯沒變，只有 ②。
- ✅ AC8：取紅紀錄有附，我重跑得到同樣的紅。完整測試 1318 綠是 dev 回報，我沒有重跑。
- ✅ 全域約束：沒看到違反；shellcheck 零警告；共用契約的指令形狀與 process 行沒變。
- ✅ 所有權：5 個檔都在 backend-ship 的可改範圍內。

## Important
無。

## Minor
累積 Minor 逐條判，merge 前**沒有必須修的**：
- minor 1、3、4：前兩波已修。
- minor 2（403 一律當限流）：可以留，已有 ruling。
- minor 5、6、8、10：本波已修，見上。
- minor 7（有人直接在 GitHub 合併時沒有通知）、minor 9（佇列任務走 PR 後要不要 `dk-queue resume`）、minor 11（很小的 `COLUMNS` 讓 `ps` 截斷）：可以留，照 ruling 記 BACKLOG。

本波新增：
1. `.dkbo/bin/dk-ship:442`（`reviews(last: 100)`）— 審查超過 100 則時，更早的要求修改不在查詢結果裡，① 擋不到（dev 的疑慮，讀碼確認，沒有實測）。這是原本就有的上限，倉有要求審查時 `reviewDecision` 仍會擋。可以留，記 BACKLOG；要修就翻頁，或在超過 100 則時明說看不全。

## 測試
審查用，全部在 scratchpad 的獨立副本跑，沒有動 worktree，跑完沒有殘留監看：
- `45_ship`：rc=0，77 條 ok、沒有 skip。`25_docs_shipci`＋`04_docs`：20 條 ok。`37_shellcheck`：8 條 ok、沒有 skip。
- 取紅：把 `dk-ship` 換回 fab1c12，新增的 6 條有 5 條紅；「改為核准 → 可以合併」那條本來就該綠。
- 突變：① 只數目前 commit 的人 → 測試變紅；④ 不清 pid → 測試變紅。
- 自寫 3 條臨時測試都通過：dismiss 後可合併、只留 COMMENTED 仍擋、別人核准也擋；pull 失敗與重跑後都顯示「已合併」；兩個 pane 的訊息與波沒結的訊息。
- 沒跑：完整測試、真的 `gh` 與真的 PR、macOS／bash 3.2。

---
（以下是整枝評議、波 2 與波 1 的報告）
# shipci-reviewer-a 報告（波 task，整枝評議）
結論：Important 1 條，修完再合併。Minor 都可以留。差異包與 worktree 的 HEAD（fab1c12）一致。

## 規格合規
- ✅ AC1 推送（`.dkbo/bin/dk-ship:66-125`）：前置、fetch、落後、明確 refspec、失敗不起監看都符合。
- ✅ AC2 等 CI：全部 workflow run completed 才下結論；404、限流、逾時回 4，不說成綠或紅。
- ✅ AC3 紅了怎麼辦：去重依 process.md 10:34 的 ruling（同 ref 同 sha）判；主分支與 PR 的監看互不影響。
- ✅ AC4 修復需求檔：來源標示、不知道推送範圍的寫法、`dk-queue add` 收得下，都有測試。
- ✅ AC5 開 PR 與監看：前置、公開內容檢查、各種審查情境都有測試。
- ❌ AC6 合併：`pr-merge` 的「審查狀態不是 `CHANGES_REQUESTED`」在不要求審查的倉會漏，見 Important 1。其餘（CI、head、主分支前置、merge commit、pull 失敗、之後的 `dk-task-close` 兩種情境）符合。
- ✅ AC7 文件：auto、run、LEADER、三份 README、小檔與斷言都在。唯一與程式不一致的是 Important 1 那句「`CHANGES_REQUESTED` 時會擋」。
- ✅ AC8：`waves/2.test.log` 是 1312 條全 ok、0 紅、沒有 skip，shellcheck 有跑。兩位 dev 都附取紅紀錄；真環境唯讀實測附在 backend-ship 的波 1 報告。
- ✅ 全域約束：沒看到違反。行數 run 60、auto 38、LEADER 30；新增檔只有約束列的 6 個。
- ✅ 所有權：12 個檔都在兩位成員的可改範圍內。

## Important
1. `.dkbo/bin/dk-ship:583` — 不要求審查的倉，有人對目前的 head 要求修改，`pr-merge` 照樣合併，而且不提這件事。
   - 原因：這裡只看 `reviewDecision`（`p_dec`）。它是空的時候，`pr_query` 算好的要求修改人數（`n_chg`、`n_chg_old`）沒有拿來擋。監看那一側（`:612-613`）有看，兩邊不一致。
   - 重現（替身）：`reviewDecision` 為 null、bob 對目前 head 送 `CHANGES_REQUESTED`、沒有行內留言 → exit 0、遠端已合併，畫面只印「CI 綠，審查 NONE，未解決留言 0 則」。
   - 會碰到的情況：待決項建立時還沒有審查，人授權之前或之後才有人要求修改。人依「審查 0 則」的題目授權，合併時看不到新的反對意見。
   - 違反：AC6；`.dkbo/skills/run/SKILL.md:39` 與 `.dkbo/README.md:116` 也都說會擋。
   - 建議修法：`:583` 之後加一行，`n_chg + n_chg_old` 大於 0 就 exit 3 並寫明幾人要求修改；補一條測試（`REV="bob:CHANGES_REQUESTED:$H" prj 1 "$H" -`）。已在副本試過：重現情境變成 exit 3，既有 AC6 的 8 條測試仍綠。
   - 沒驗到的：真的 GitHub 在這種倉、有人要求修改時，`reviewDecision` 是不是 null（查了資料沒找到明確說明）。若它回 `CHANGES_REQUESTED`，現有檢查就夠，多這一行也無害。

## Minor
累積 Minor 逐條判，merge 前**沒有必須修的**：
- minor 1（pushurl 不同倉）：波 1 返工已修（`.dkbo/bin/dk-ship:66-80`）。
- minor 2（403 一律當限流）：可以留，已有 ruling，原因文字寫了「限流或拒絕」。
- minor 3（沒有 workflow 的倉收到「不知道」）：波 2 已補 README。
- minor 4（`ssh.github.com:443` 與主機別名被擋）：波 2 已補 README。
- minor 5（逾時那一刻查詢失敗，領導沒收到，`.dkbo/bin/dk-ship:608`）：可以留。人仍收到通知。既然要返工 `dk-ship`，可順手修：查詢失敗時保留上一輪的 `ask`。
- minor 6（評議 reviewer 的 pane 開著時訊息說先結波，`.dkbo/bin/dk-ship:481`）：可以留。可順手改訊息。
- minor 7（有人直接在 GitHub 合併時沒有通知，`.dkbo/bin/dk-ship:647`）：可以留，記 BACKLOG。
- minor 8（run 篇合併那一步沒提主分支不得有未推的 commit）：可以留。`pr-merge` 的錯誤訊息會說先 `dk-ship push`。
- minor 9（佇列任務走 PR 後要不要 `dk-queue resume`）：可以留，記 BACKLOG。

本輪新增，都可以留：
1. `.dkbo/bin/dk-ship:660` — PR 合併、任務結案之後，`dk-ship` 狀態仍會顯示「綠，等人授權合併」，因為結論只有監看會寫，`pr-merge` 不更新它。讀碼得出，沒有實跑這一段。
2. `.dkbo/bin/dk-ship:354` — 環境有匯出很小的 `COLUMNS` 時，`ps` 會截斷命令列，監看認不出自己：狀態顯示「沒在跑」，重跑會換一隻新的（舊的自行結束，不會重複通知）。用 `COLUMNS=40` 重現。`dk-queue`、`dk-watch` 也用同樣的 `ps` 寫法，屬既有做法；要修就一起改成 `ps -ww`。

## 測試
審查用，全部在 scratchpad 的獨立副本跑，沒有動 worktree，跑完沒有殘留監看：
- 自寫 3 條臨時測試：重現 Important 1 與新 Minor 2；另確認 `pr-merge` → `dk-task-close` → `dk-ship push` 接得起來，推上去的只有任務記憶的 commit。
- 套上建議修法後跑 `45_ship.bats -f AC6`：8 條 ok。
- 核對 `waves/2.test.log`：1312 條 ok、0 條 not ok。
- 沒跑：完整測試（沿用 wave-close 2 的結果，程式沒有再變）、真的 `gh` 與真的 PR、macOS／bash 3.2。

---
（以下是波 2 與波 1 的報告）
# shipci-reviewer-a 報告（波 2）
結論：Important 0 條，Minor 5 條，都可以留。差異包與 worktree 現況逐字相同。

## 規格合規
- ✅ AC5 開 PR 與監看（`.dkbo/bin/dk-ship:478-546`、`:605-650`）
  - 前置不過、主分支未推、fetch 失敗、推送被拒、開 PR 失敗都在對的那一步停下，退出碼符合契約。
  - email、`$HOME`、專案根、原話的檢查在推送之前，各有測試；標題與內文只取顯示名與「完成」「驗證」兩節。
  - brief 點名的審查情境都有測試：空且無審查、空且有未解決留言、`APPROVED`、`CHANGES_REQUESTED`、舊 sha 的 `CHANGES_REQUESTED`。
  - 主分支與 PR 的監看互不影響，已用 `dk-ship pr` 補測。
- ✅ AC6 分流與合併（`.dkbo/bin/dk-ship:557-602`）
  - `pr-findings` 唯讀、去控制字元、截 300 字元、標明來源。
  - `pr-merge` 的條件任一不成立 → exit 3；合併帶 `--merge --match-head-commit`；pull 失敗 → exit 1、不印接著結案；重跑只補 pull，不重複記行。
  - 之後的 `dk-task-close` 兩種情境都有測試，沒有改 `dk-task-close`。
- ✅ AC7 文件：run 篇第 3–5 步、`LEADER.md` 授權段、三份 README、`changes/` 小檔與斷言都在，內容與 `dk-ship` 的行為一致。波 1 留下的兩句說明與英文版 `60 requests` 已補。
- ✅ AC8：兩位 dev 都附取紅紀錄；`37_shellcheck` 我重跑沒有 skip。完整測試我沒有重跑，依據 dev 回報：backend-ship 那次 1311 綠、1 紅（`28_brief_review` 間歇性，根因未確認），backend-docs 之後那次 1312 全綠。
- ✅ 全域約束：沒看到違反。不 force push；fetch／push 非互動；GitHub 的文字只經 jq；行數 run 60、auto 38、LEADER 30，都在上限內。
- ✅ 所有權：10 個檔都在兩位成員的可改範圍內。測試條數 +81（71＋10）與 `@test` 行數一致。

## Important
無。

## Minor
累積 Minor：切片沒有列任何一條，這一波沒有要 triage 的。波 1 的 minor 3、4 已在本波補進 `.dkbo/README.md`。

本波新增，merge 前都不必修：
1. `.dkbo/bin/dk-ship:608-609` — 舊 commit 的意見在等複審時，若期限到的那一次查詢剛好失敗，`ask` 會被重設成 `human`：只發桌面通知，領導收不到 AC5 要的逾時通知與未解決數。已用替身重現（領導 0 則、人 1 則）。要剛好撞上才會發生，人仍會收到 `pr-watch` 的指令。修法：查詢失敗時保留上一輪的 `ask`。
2. `.dkbo/bin/dk-ship:481` — 整枝評議 reviewer 的 pane 還開著時也會被擋，訊息卻說「先結波」，而波早就結了。已重現（exit 2）。建議訊息改提 `dk-wave-close --agent <員工>`。
3. `.dkbo/bin/dk-ship:647` — 監看期間有人直接在 GitHub 上合併，領導與人都不會收到通知，任務就停在未結案（已重現，兩邊都 0 則）。合併的人自己知道，重跑 `pr-merge` 也能補完；可以記 BACKLOG。
4. `.dkbo/skills/run/SKILL.md:39` — `pr-merge` 也要求本機主分支沒有未推的 commit。等審查期間別的任務結案會在主分支留下 commit，拿到合併授權後仍會 exit 3，得另要一句推送的原話。這是照 brief 做的，README 有寫；run 篇只在開 PR 那一步提到，合併那一步沒提。
5. `.dkbo/skills/run/SKILL.md:38-39` — 佇列任務走 PR 時，合併結案後要不要 `dk-queue resume` 沒寫（第 4 步只寫在「自動合併退回」那一項）。與 backend-docs 的疑慮同一件事，brief 沒規定，記 BACKLOG 即可。

## 測試
審查用，全部在 scratchpad 的獨立副本跑，沒有動 worktree：
- `tests/run.sh tests/unit/45_ship.bats`：rc=0，71 條 ok，沒有殘留監看。
- `tests/run.sh` 跑 `25_docs_shipci`（10 條）、`37_shellcheck`（8 條）、`04_docs`＋`25_docs_autoq`（18 條）：都 rc=0，沒有紅、沒有 skip。
- 自寫 5 條臨時測試：重現上面 Minor 1–3；另確認使用者設了 `pull.ff=false` 時合併後仍能快轉，以及主分支有未推的記憶 commit 時 `pr-merge` 回 exit 3。
- 沒跑：完整測試、真的 `gh` 與真的 PR、GraphQL 查詢是否被 GitHub 接受（欄位名只憑知識核對）、macOS／bash 3.2。

---
（以下是波 1 的報告）
# shipci-reviewer-a 報告（波 1）
## 複看（第 3 輪，差異包 2026-12-24T11:10）
結論：Important 0 條，沒有新的 Minor。
- 相對第 2 輪只有三行文件不同（`.dkbo/README.md:101`、`changes/2026-12-24-shipci.md:5`、`:7`），其餘 9 個檔逐字相同，三行都在差異包內。
- 內容與 `.dkbo/bin/dk-ship:60-74` 一致：每個推送網址都要和抓取的同倉、否則 exit 2 不推，https 與 ssh 寫法視為相同。
- 測試 +45 正確：`45_ship` 39 條、`25_docs_shipci` 6 條（數 `@test`）。
- 依 leader 指示沒有重跑測試。
- 下方第 2 輪寫的「`changes/` 的 +4 留到波 2」已提前更新完。
## 複看（第 2 輪，差異包 2026-12-24T11:07）
結論：Important 1、2 與 Minor 1 都已修好，沒有新的 Important。**目前未解 Important 0 條。** 下方各段已更新為現況。
- Important 1 ✅ `.dkbo/bin/dk-ship:201-203`、`:227`：`allowed` 只在 run 已 completed 且不紅時成立。重跑原本的重現情境，紅的 job 不再標「判定通過」，exit 仍是 4。
- Important 2 ✅ `tests/unit/45_ship.bats:335` 改成單一 `grep -q`，另加一條掃描測試。
- Minor 1 ✅ `.dkbo/bin/dk-ship:60-74`、`:92`：推送網址不同倉 → exit 2、沒有推；同倉的 https／ssh／scp 寫法得到相同的識別。
- 相對上一輪只動了 `dk-ship` 與 `45_ship.bats`，沒有越界；`changes/` 的 +4 依 leader 指示留到波 2。
## 規格合規
- ✅ AC1 推送：前置、主分支判定、fetch 失敗 1、落後 3、無可推 0、明確 refspec、失敗不起監看，都有對應程式與測試（`.dkbo/bin/dk-ship:51-103`）。
- ✅ AC2 等 CI：退出碼、全部 completed 才下結論、限流退避、註記上限都符合；進行中 workflow 的錯誤標示已修（原 Important 1）。
- ✅ AC3 紅了怎麼辦：監看去重依 process.md 10:34 的 ruling（同 ref 同 sha）判，符合；取代、ls-remote 失敗照建、待決以 sha 去重、互不影響都有測試（`.dkbo/bin/dk-ship:322-407`）。
- ✅ AC4 修復需求檔（`.dkbo/bin/dk-ship:289-320`）：來源標示、不知道推送範圍的寫法都在；測試證明 `dk-queue add` 收得下。
- ⏭ AC5、AC6：波 2。本波沒有半成品：打 `pr*` 是用法錯誤 exit 2，說明文字沒提。
- ✅ AC7 的推送與 CI 部分：auto 篇 ⑤⑥、LEADER 授權段、三份 README、小檔都在，內容與 `dk-ship` 實際行為一致。PR 部分屬波 2。
- ✅ AC8：兩位 dev 都附取紅紀錄；backend-ship 附了真環境唯讀實測。全套 1276 條綠是 dev 回報（返工後），我沒有重跑全套。
- 全域約束：✅ 沒看到違反（原 Important 2 已修）。行數 auto 38、run 59、LEADER 30。
- 所有權：✅ 差異包 11 個檔都在兩位成員的可改範圍內。

## Important
無。（第 1 輪的 2 條已修，見「複看」）

## Minor
累積 Minor 逐條判：
- minor 2（403 一律當限流，`.dkbo/bin/dk-ship` 的 `query_runs`）：可以留，已有 ruling 照現狀。
- minor 3（沒有 workflow 的倉會收到「不知道」通知）：可以留到波 2，由 backend-docs 補 README。

本輪新增：
1. `.dkbo/bin/dk-ship:60-65` — `ssh.github.com:443`（GitHub 的 ssh 走 443 寫法）與 `~/.ssh/config` 的主機別名會被當成不同倉：`url` 用 https、`pushurl` 用這兩種寫法的人會被擋在 exit 2。方向是安全的（不推），`url` 與 `pushurl` 用同一種寫法就不受影響。可以留；波 2 補 README 時順帶一句即可。

## 測試
審查用，全部在 scratchpad 的獨立副本跑，沒有動 worktree：
- `tests/run.sh tests/unit/45_ship.bats` 連跑 3 次：每次 rc=0、35 條 ok；跑完沒有殘留監看。
- `tests/run.sh tests/unit/25_docs_shipci.bats`：6 條 ok。`tests/unit/37_shellcheck.bats`：8 條 ok、沒有 skip。
- 另寫臨時測試重現 Important 1 與 Minor 1，輸出如上。
- 沒跑：全套測試、真的 gh、真的推送、macOS／bash 3.2。

第 2 輪（同一個獨立副本，換上返工後的檔；已核對差異包裡這兩個檔與 worktree 逐字相同）：
- `45_ship` 39 條、`25_docs_shipci` 6 條、`37_shellcheck` 8 條：都 rc=0、沒有紅、沒有 skip，沒有殘留監看。
- 重跑第 1 輪的重現情境：Important 1 不再出現，pushurl 不同倉 → exit 2。
- 沒重跑全套。
