# 自動取名與遠端控制 — 計畫審查第 3 輪（複看切片）
這是計畫審查的**第 3 輪**。前幾輪的 reviewer 提了必改，領導已依那些意見改過 brief，
現在請你再審一次。你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（順序是刻意的）
1. **整份 request 與 brief 從頭讀**，不只看改過的段落，也不只核對上一輪的清單（你是替補的話是前一位的）——
   修一處常在別處引出新問題，只看 diff 的人抓不到
   - 需求原文 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-titlerc/request.md
   - brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-titlerc/brief.md
2. 照下面的格式把前四段寫完，**寫完之後**才讀前幾輪的報告，逐條核對每條必改的修法
   有沒有在別處引出新問題（新問題照樣算進必改）：
   - /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-titlerc/state/reviewer-p1.report.md
   - /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-titlerc/state/reviewer-p1.r2.report.md

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；不新增必要依賴；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」
名字是資料：含空白、全形字、引號、`$`、反引號、`|` 都不得被拆成多個參數或執行；進 herdr 與 CLI 一律用陣列或加引號傳
取名與 RC 都是錦上添花：herdr 改名失敗、名字過長、CLI 不支援 RC，都不得讓任務停下或指令回非零（在 `.sessions/<任務>.watch.log` 記一行就好，不寫 process.md，同一種失敗不重複記）；已知例外：某台機器第一次開 RC 的確認對話框會擋住啟動，靠失敗訊息與文件指路
herdr 註冊名、分支名、任務資料夾名、`.panes`、`DK_SHORT` 都不變；既有測試不刪、不放寬，只隨行為改期望值
RC 會把對話上傳：設定讀不到 `DK_RC` 時視為 `"0"`（升級的既有專案不會突然開始上傳），文件要寫明上傳這件事與怎麼關
新增檔只有：`.dkbo/bin/dk-title`、`.dkbo/lib/title.sh`、`tests/unit/46_title.bats`、`tests/unit/25_docs_titlerc.bats`、`changes/2026-12-24-titlerc.md`；新 settings 鍵只有 `DK_PRODUCT`、`DK_RC`
執行狀態放 `.dkbo/.sessions/`；已結案任務的資料夾一個字都不改寫；process.md 不新增行首 token
行數上限照舊：`skills/run/SKILL.md` ≤60（現 60）、`LEADER.md` ≤30（現 30）、`skills/init/SKILL.md` 不超過現在的行數加 2——改寫既有句子收進去
測試只用 `tests/stub` 的假 herdr 與假 CLI，不連網、不真的 sleep 超過 2 秒；要在 Ubuntu 26（bash 5.3、uutils、mawk）也能跑，不用 `tee`
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-24-titlerc.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、設定與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次；backend-title 送 `[DONE]` 給 leader 後再前景送同內容給 backend-docs，後者收到才核對文件、跑完整測試、把實際條數填進小檔；另一人的新測試檔未完成造成的紅照實列出即可交件

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-titlerc/state/reviewer-p1.r3.report.md，格式固定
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
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-titlerc/state/reviewer-p1.r3.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r3: <可以開工|要改 N 處>，見 report"
