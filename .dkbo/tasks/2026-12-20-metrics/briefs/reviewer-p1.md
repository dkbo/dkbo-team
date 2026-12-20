# dk-metrics 任務統計 — 計畫審查（reviewer 切片）
你審的是**還沒開工的計畫**，不是程式碼，也不是差異包。只讀、不改任何檔（包含 brief）、
不派工、不寫程式。意見只給領導（dk-msg leader），不要直接對任何人說。

## 要讀的（就這兩份，依序）
1. 需求原文 /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-metrics/request.md —— 人講的原話，領導逐字抄下來的
2. brief /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-metrics/brief.md —— 領導的轉換產物

## 全域約束（全文）
bash 3.2+；不得使用 bash 4 語法（關聯陣列、${x^^}、declare -A、mapfile）；依賴只有 herdr 0.9.0、git ≥ 2.17、jq ≥ 1.5、flock，不得新增必要依賴；`date -d`／`date -r` 不得使用；時間計算只用 `lib/common.sh` 既有的 `dk_ts_pick`／`dk_span`／`dk_ts_minutes`
shellcheck 零警告（`37_shellcheck.bats` 會自動掃到新的 `bin/dk-metrics`）
否定斷言一律用 tests/helpers.bash 的 refute_grep（grep 類）或 refute（其他指令），不得寫 `! cmd`；`35_test_hygiene.bats` 會擋
既有測試語意不變：不刪、不放寬，只允許新增斷言或隨行為改期望值；`04_docs.bats` 的行數上限不得放寬（`skills/run/SKILL.md` ≤60、`skills/plan/SKILL.md` ≤25、`LEADER.md` ≤30）——補規則要改寫既有句子收進去
改任何檔之前先 `grep -l <檔名> tests/unit/*.bats`，並 grep 寫死的計數斷言（`grep -c`、`wc -l`、`-eq <數字>`）：引用它的測試檔不在你的可改欄、而你的改動會讓它紅，就 `[ESCALATE]`，不要自己改
**唯讀**：`dk-metrics` 只讀、零 token、不寫／建／刪任何檔、不叫 herdr、不看 session 綁定以外的狀態（比照 `dk-timeline` 與 `dk-status`）；在 herdr 外也跑得動
**錨定**：比對 process.md 一律錨定行首時間欄之後（`^[^ ]+ <token>`），而且整行形狀要對上「共用契約」表寫的式子；`ruling:`、`note:`、`事故:`、`更正:` 等自由文字行裡提到這些字樣不算，領導手寫、開頭剛好是 `timeout …`／`wave 1 timeout …` 的註記也不算（式子對不上就不算）
**不重寫時間表**：耗時一律呼叫 `dk-timeline` 取得，不在 `dk-metrics` 裡另寫一份階段時長的計算；計畫審查的輪與必改數一律呼叫 brloop 在 `lib/review.sh` 新增的輪計算函式（名字見 `.dkbo/tasks/2026-12-20-brloop/` 的 report 與 `lib/review.sh`），不另寫解析；既有 `lib/**` 一個字都不改
既有的 process 行格式一個都不改，也不要求別人新增任何 process 行；本任務唯一新增的紀錄是 guard 寫的 `guard.log`（形狀見共用契約）
不新增 settings.env 鍵、`.task.env` 鍵、skill；新增檔只有 `.dkbo/bin/dk-metrics`、`tests/unit/41_metrics.bats` 與所有權表列出的 `tests/fixtures/` 夾具；測試裡不寫死未來的絕對日期
夾具照 `tests/fixtures/README.md` 的規矩：真實 process.md／messages.log **原樣複製**（`cmp` 等於來源），人手算出的數字寫進 README 的表；錨定、壞行、缺檔這類邊界情況用測試內的 heredoc 造，不改夾具
本倉是 public：註解、測試、夾具、文件、CHANGELOG 不寫下游專案名與其員工名（用「下游專案 A／B」）；夾具複製前先確認來源檔不含下游專案名
面向使用者與員工的文案是繁體中文；不升版：變更併入 CHANGELOG 的 `## Unreleased` 節，`.dkbo/VERSION` 與 README 的 `VER=` 不動
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill 文件（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`，不得當編輯路徑
取紅一律 cp 到獨立目錄或 `git archive <base>` 解到暫存目錄做，不在 worktree 用 `git stash`／`git checkout -- <檔>`（同波三人共用一個 worktree）
領導跑的是主樹的腳本：`dk-metrics` 與 guard 的紀錄點在本任務內一次都不會生效（本任務的 guard.log 不會出現）；report 不得宣稱「本任務已用到」
本任務要等 brloop（`.dkbo/tasks/2026-12-20-brloop/`）合併進 master 之後才切 worktree：autofinish 已合併（`finish <值>`、`auto-declined: <原因>`、`task-close merged <sha>` 行與 `DK_FINISH`）；brloop 會加 `brief-review round <N> <別名…>`、`brief-review over-cap: <原話>` 行、每輪各一份報告與 `lib/review.sh` 的輪計算函式——在那個基礎上做，不得改動它們的行為與斷言
backend-metrics、backend-guard 送出 `[DONE]` 給 leader 之後，再前景送一則同內容的 `[DONE]` 給 backend-docs；backend-docs 等兩則都到了才跑完整測試填條數

你不需要讀專案程式碼。你要回答的是「這份計畫做出來會不會是人要的東西」，
不是「這段碼寫得好不好」。每條意見都要指名 brief 的哪一段或波次表的哪一列。

## 報告寫到 /home/bal/project/teamflow/.dkbo/tasks/2026-12-20-metrics/state/reviewer-p1.report.md，格式固定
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
