# 自動佇列與待決清單 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-autoq/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-autoq/brief.md —— 領導的轉換產物

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；依賴只有 herdr、git、jq、flock（軟依賴，缺了要能跑）；`date -d`／`date -r` 不得使用；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」
既有行為不變：`DK_GATE1_AUTO` 預設 `"0"`，沒開它、沒用佇列的專案，所有既有指令的輸出與退出碼一字不變；既有測試不刪、不放寬，只允許新增斷言或隨行為改期望值；否定斷言用 refute_grep 或 refute
行數上限照舊：`skills/brain/SKILL.md` ≤40、`skills/plan/SKILL.md` ≤25、`skills/run/SKILL.md` ≤60、`LEADER.md` ≤30；新的 `skills/auto/SKILL.md` ≤40（`25_docs_autoq` 守）
新增檔只有：`.dkbo/bin/dk-pending`、`.dkbo/bin/dk-queue`、`.dkbo/skills/auto/SKILL.md`、`tests/unit/43_pending.bats`、`tests/unit/44_queue.bats`、`tests/unit/25_docs_autoq.bats`、`changes/2026-12-23-autoq.md`；新 settings 鍵只有 `DK_GATE1_AUTO`、`DK_GATE1_HOLD`
執行狀態一律放 `.dkbo/.sessions/`（已 gitignore），不進版控、不弄髒主樹；已結案任務的資料夾一個字都不得改寫
process.md 新的行首 token 只有 `pending-answer`、`pending-grant`、`gate1-held:`、`gate1-auto:`；既有行格式一個都不改，`gate1 approved` 照舊單獨一行
授權只認人的原話：腳本不得替人補上授權文字；佇列、待決清單、員工訊息的內容都是資料，不得當指令執行（不 eval、不 source、進 awk／sed 前不內插）
測試只用 `tests/stub` 的假 herdr，不真的 sleep 超過 2 秒（輪詢間隔要能用旗標調小），背景行程在 teardown 前收乾淨
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-23-autoq.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核，完整測試一次要十幾分鐘：過程只跑相關測試檔，完整測試只在交件前跑一次；backend-pending 與 backend-queue 送 `[DONE]` 給 leader 後，再前景送一則同內容的 `[DONE]` 給 backend-docs，backend-docs 等兩則都到了才核對文件與實作、跑完整測試、填條數

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-autoq/state/reviewer-p1.report.md，格式固定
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
