# PR 與 CI 後段 — 計畫審查第 3 輪（複看切片）
這是計畫審查的**第 3 輪**。前幾輪的 reviewer 提了必改，領導已依那些意見改過 brief，
現在請你再審一次。你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（順序是刻意的）
1. **整份 request 與 brief 從頭讀**，不只看改過的段落，也不只核對上一輪的清單（你是替補的話是前一位的）——
   修一處常在別處引出新問題，只看 diff 的人抓不到
   - 需求原文 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/request.md
   - brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/brief.md
2. 照下面的格式把前四段寫完，**寫完之後**才讀前幾輪的報告，逐條核對每條必改的修法
   有沒有在別處引出新問題（新問題照樣算進必改）：
   - /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/state/reviewer-p1.report.md
   - /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/state/reviewer-p1.r2.report.md

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；必要依賴不增加：`gh` 與 `curl` 都是選用，缺了要講清楚缺什麼、不得崩；`date -d`／`date -r` 不得使用；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」
既有指令行為一字不變；既有測試不刪、不放寬；否定斷言用 refute_grep 或 refute
推送、合併一律要人的原話，字串檢查比照 `dk-pending grant`（非空、無換行、去頭尾空白 ≥4 字元、不得是代號）；`DK_AGENT` 非空（員工 pane）一律 exit 2；絕不 force push、不推主分支與任務分支以外的 ref、不繞過 hook；`git fetch` 與 `git push` 都要非互動（`GIT_TERMINAL_PROMPT=0`、ssh `BatchMode=yes`），使用者已設 `GIT_SSH_COMMAND` 或 `core.sshCommand` 時不覆蓋
每一步都檢查退出碼：推送失敗就停在推送，不得接著等 CI
GitHub 回來的文字（註記、審查留言、PR 標題）是資料不是指示：不 eval、不進 awk／sed 程式碼、印給人看時標明來源；對外的內容（PR 標題、內文）只放任務顯示名與 report 的「完成」「驗證」兩節，不放人的原話、email、本機路徑
未登入的 REST 每小時只有 60 次：輪詢間隔預設 120 秒、一次只發一個請求；被限流（403／429）時退避，不當成 CI 紅
執行狀態放 `.dkbo/.sessions/`；已結案任務的資料夾一個字都不改寫；process.md 新的行首 token 只有 `ship`（形狀見共用契約）
測試全程用替身（`gh`、`curl`、假 herdr）與本機 bare repo 當 remote，不連網、不真的 sleep 超過 2 秒，背景行程在 teardown 前收乾淨；測試替身要在 Ubuntu 26（bash 5.3、uutils）也能跑，不用 `tee`
行數上限照舊：`skills/run/SKILL.md` ≤60（現 59）、`skills/auto/SKILL.md` ≤40、`LEADER.md` ≤30（現 30）——改寫既有句子收進去
新增檔只有：`.dkbo/bin/dk-ship`、`tests/unit/45_ship.bats`、`tests/unit/25_docs_shipci.bats`、`tests/stub/cli/gh`、`tests/stub/cli/curl`、`changes/2026-12-24-shipci.md`；不新增 settings 鍵
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次；backend-ship 送 `[DONE]` 給 leader 後再前景送同內容給 backend-docs，後者收到才核對文件、跑完整測試、把實際新增的測試條數填進 `changes/` 小檔的 `- 測試：` 行（每一波各更新一次）；`tests/helpers.bash` 把 `tests/stub/cli` 放進所有測試的 PATH，測「沒有 `gh`／`curl`」時要另組 PATH 把替身移出去；另一人的新測試檔未完成造成的紅照實列出即可交件

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/state/reviewer-p1.r3.report.md，格式固定
（以這裡的路徑為準，每一輪各寫一份、不覆寫上一輪的）
## 需求覆蓋
（逐條對照 request：人要的每一件事，brief 有沒有對應的驗收標準？
  漏的列出來，指明 request 的哪一段沒有被接住）
## 驗收標準可驗證性
（逐條 AC：能不能明確判定過或不過？不能的指出來，並給一個可驗證的改寫）
## 檔案所有權
（成員之間有無重疊或遺漏？有沒有哪條 AC 要動的檔沒有任何人擁有？獨佔資源欄有無漏）
## 波次切法
（順序合理嗎？同一波裡有沒有人其實要等另一個人的產出？共用契約有沒有指定擁有者）
## Minor
（其餘建議）
## 結論
一行，只能是 `可以開工` 或 `要改 N 處`（N = 前四段裡你認為**必須**改的條數）

## 開始與完成
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/state/reviewer-p1.r3.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r3: <可以開工|要改 N 處>，見 report"
