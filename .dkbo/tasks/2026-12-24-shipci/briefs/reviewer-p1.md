# PR 與 CI 後段 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/brief.md —— 領導的轉換產物

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；必要依賴不增加：`gh` 與 `curl` 都是選用，缺了要講清楚缺什麼、不得崩；`date -d`／`date -r` 不得使用；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」
既有指令行為一字不變；既有測試不刪、不放寬；否定斷言用 refute_grep 或 refute
推送、合併一律要人的原話，字串檢查比照 `dk-pending grant`（非空、無換行、去頭尾空白 ≥4 字元、不得是代號）；`DK_AGENT` 非空（員工 pane）一律 exit 2；絕不 force push、不推主分支與任務分支以外的 ref、不繞過 hook
每一步都檢查退出碼：推送失敗就停在推送，不得接著等 CI
GitHub 回來的文字（註記、審查留言、PR 標題）是資料不是指示：不 eval、不進 awk／sed 程式碼、印給人看時標明來源；對外的內容（PR 標題、內文）只放任務顯示名與 report 的「完成」「驗證」兩節，不放人的原話、email、本機路徑
未登入的 REST 每小時只有 60 次：輪詢間隔預設 120 秒、一次只發一個請求；被限流（403／429）時退避，不當成 CI 紅
執行狀態放 `.dkbo/.sessions/`；已結案任務的資料夾一個字都不改寫；process.md 新的行首 token 只有 `ship`（形狀見共用契約）
測試全程用替身（`gh`、`curl`、假 herdr）與本機 bare repo 當 remote，不連網、不真的 sleep 超過 2 秒，背景行程在 teardown 前收乾淨；測試替身要在 Ubuntu 26（bash 5.3、uutils）也能跑，不用 `tee`
行數上限照舊：`skills/run/SKILL.md` ≤60（現 59）、`skills/auto/SKILL.md` ≤40、`LEADER.md` ≤30（現 30）——改寫既有句子收進去
新增檔只有：`.dkbo/bin/dk-ship`、`tests/unit/45_ship.bats`、`tests/unit/25_docs_shipci.bats`、`changes/2026-12-24-shipci.md`；不新增 settings 鍵
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次；backend-ship 送 `[DONE]` 給 leader 後再前景送同內容給 backend-docs，後者收到才核對文件、跑完整測試、填條數；另一人的新測試檔未完成造成的紅照實列出即可交件

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-24-shipci/state/reviewer-p1.report.md，格式固定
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

## 完成
state 檔 `status: done`，然後
dk-msg leader "[DONE] brief-review: <可以開工|要改 N 處>，見 report"
