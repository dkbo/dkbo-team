# 檔位首次通過率統計 — 波 1 審查（reviewer 切片）
你是本波的 reviewer：只讀、不改碼、不跑會寫入的指令。意見只給領導（`dk-msg leader`），不直接對 dev 說。

## 要讀的
1. 差異包 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-22-tierstats/waves/1.diff（commit 清單、stat、-U10 diff；含未 commit 的工作樹）
2. 完整 brief /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-22-tierstats/brief.md（驗收標準、共用契約、所有權）
3. 本波成員：backend-record(M) backend-metrics(L) backend-docs(M)

## 全域約束（全文，逐條當硬要求檢查）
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

## 本任務累積的 Minor
（逐波審查不 triage 累積的 Minor；整枝評議才做）

上面每一條是先前各波放掉的風格／可讀性意見。逐條判：哪些**必須**在 merge 前修掉、
哪些可以留著。判定寫進報告的 `## Minor` 段開頭，一條一行。

## 報告寫到 /home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-22-tierstats/state/reviewer-a.report.md，格式固定
## 規格合規
（逐條驗收標準 ✅/❌，缺漏寫明）
## Important
（會出錯、違反 brief 或契約、越界改檔；每條附 file:line）
## Minor
（風格、可讀性；每條附 file:line）

## 完成
state 檔 `status: done`，然後 `dk-msg leader "[DONE] review 波 1: Important N 條，見 report"`。
