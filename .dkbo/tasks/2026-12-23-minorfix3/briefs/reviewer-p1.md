# BACKLOG 小修第三批 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-minorfix3/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-minorfix3/brief.md —— 領導的轉換產物

## 全域約束（全文）
bash 3.2+，不得使用 bash 4 語法；`flock` 是軟依賴，缺了要照舊能跑；不新增依賴、bin、skill、settings 鍵、環境變數、`.task.env` 鍵
shellcheck 0.12.0 零警告（`37_shellcheck.bats` 守，本機已裝）；不得寫「管線接 `grep -q`」
既有測試語意不變：不刪、不放寬，只允許新增斷言或隨行為改期望值；否定斷言用 refute_grep 或 refute，不得寫 `! cmd`；`dk-resume` 的輸出 ≤150 行上限照舊
process.md、messages.log 的行格式一個都不改；使用者看得到的既有訊息逐字不變，除非 AC 明寫
本倉是 public：不寫下游專案名；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-23-minorfix3.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本與文件（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`；測試只用 `tests/stub` 的假 herdr，不碰真 herdr（AC5 指定的那一個唯讀查詢除外）
這台機器只有 1 核，完整測試一次要十幾分鐘：過程只跑相關測試檔，完整測試只在交件前跑一次

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-minorfix3/state/reviewer-p1.report.md，格式固定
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
