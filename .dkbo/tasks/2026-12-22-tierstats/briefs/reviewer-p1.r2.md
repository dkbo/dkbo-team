# 檔位首次通過率統計 — 計畫審查第 2 輪（複看切片）
這是計畫審查的**第 2 輪**。前幾輪的 reviewer 提了必改，領導已依那些意見改過 brief，
現在請你再審一次。你審的仍是**還沒開工的計畫**，不是程式碼。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 怎麼讀（順序是刻意的）
1. **整份 request 與 brief 從頭讀**，不只看改過的段落，也不只核對上一輪的清單（你是替補的話是前一位的）——
   修一處常在別處引出新問題，只看 diff 的人抓不到
   - 需求原文 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-22-tierstats/request.md
   - brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-22-tierstats/brief.md
2. 照下面的格式把前四段寫完，**寫完之後**才讀前幾輪的報告，逐條核對每條必改的修法
   有沒有在別處引出新問題（新問題照樣算進必改）：
   - /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-22-tierstats/state/reviewer-p1.report.md

## 全域約束（全文）
bash 3.2+；不得使用 bash 4 語法（關聯陣列、${x^^}、declare -A、mapfile）；awk 要在 mawk、gawk、BSD awk 都能跑；不得新增依賴；`date -d`／`date -r` 不得使用
shellcheck 零警告（`37_shellcheck.bats` 守）；否定斷言一律用 tests/helpers.bash 的 refute_grep 或 refute，不得寫 `! cmd`
既有測試語意不變：不刪、不放寬，只允許新增斷言或隨行為改期望值；`04_docs.bats` 的行數上限不得放寬（`skills/run/SKILL.md` ≤60、`PROTOCOL.md` ≤120）——補規則改寫既有句子
改任何檔之前先 `grep -l <檔名> tests/unit/*.bats`：引用它的測試檔不在你的可改欄、而你的改動會讓它紅，就 `[ESCALATE]`，不要自己改
process.md 新的行首 token 只有 `model` 與 `rework`（形狀見共用契約）；既有的行格式一個都不改，`spawn …`、`resume …`、`ruling: 換 …` 照舊一字不動
比對 process.md 一律錨定行首時間欄之後、整行形狀要對上；`ruling:`、`note:` 等自由文字行裡提到同樣字樣不算
`dk-metrics` 仍是唯讀、零 token、不叫 herdr；不讀角色檔、不讀 kinds/*.sh 來回推模型（舊任務的模型就是「未記錄」）
不新增 bin、skill、settings 鍵、環境變數、`.task.env` 鍵；新增檔只有 `tests/unit/25_docs_tierstats.bats` 與 `changes/2026-12-22-tierstats.md`
本倉是 public：註解、測試、文件、CHANGELOG 小檔不寫下游專案名與其員工名（用「下游專案 A／B」）；面向使用者與員工的文案是繁體中文
不升版：`.dkbo/VERSION` 與 README 的 `VER=` 不動；`CHANGELOG.md` 不動，條目寫進 `changes/2026-12-22-tierstats.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill 文件（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`，不得當編輯路徑
領導跑的是主樹的舊腳本：新紀錄要到下一個任務才會出現，本任務自己不會有 `model`／`rework` 行；report 不得宣稱「本任務已用到」或「已有真實數據」
backend-record 與 backend-metrics 送出 `[DONE]` 給 leader 之後，再前景送一則同內容的 `[DONE]` 給 backend-docs；backend-docs 等兩則都到了才寫 AC9 的端到端測試、跑完整測試、填條數

你不需要讀專案程式碼。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-22-tierstats/state/reviewer-p1.r2.report.md，格式固定
（不是第 1 輪那份、也不是首段提示裡的路徑：每一輪各寫一份，不覆寫上一輪的）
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
開始時把 state 檔改成 `status: working`，並把 `report:` 改成這一輪的報告路徑 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-22-tierstats/state/reviewer-p1.r2.report.md。
寫完改 `status: done`，然後
dk-msg leader "[DONE] brief-review r2: <可以開工|要改 N 處>，見 report"
