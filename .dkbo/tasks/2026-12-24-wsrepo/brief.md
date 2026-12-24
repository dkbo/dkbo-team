# 產品資料夾與多倉自動合併
來源：人的口頭需求   需求原文：request.md
分支：dk/wsrepo   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併並關 tab   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
①多倉任務也能自動合併：每個 repo 各自接主分支、重測、預檢，全過才一起合，中途失敗停下問人。②一支 `dk-ws` 把產品放成 `~/ws/<產品>/<repo>`：建產品、放進 repo、檢查、更新 dkbo。③推送與程式雜務支援多倉。
不做：BOSS 層、實際搬動這台機器上任何既有專案、跨 repo 的整合測試、多倉走 PR（`dk-ship pr` 照舊只支援單 repo）、自動退回已合併的 repo、升版。

## 全域約束
bash 3.2+，不得使用 bash 4 語法；不新增必要依賴（`gh`、`rsync`、`flock` 都是選用，缺了要講清楚或有替代做法）；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」；要在 Ubuntu 26（bash 5.3、uutils、mawk）也能跑，不用 `tee`
單 repo 專案（`DK_REPOS` 空）的行為、訊息、process 行、退出碼一字不變；既有測試不刪、不放寬。例外：`12_task_close` 斷言多 repo `--auto` 要退回的那條、`45_ship` 斷言多 repo `push` 要 exit 2 的那條，斷言的正是本任務要改掉的行為，由擁有者改寫成新行為的測試
`dk-ws` 絕不刪除使用者的檔案；目的地已存在就拒絕，不覆蓋；搬移、推送、更新都要人的原話（檢查比照 `dk-pending grant`），`DK_AGENT` 非空一律 exit 2；路徑含空白 → exit 2 說明（`DK_REPOS` 以空白分隔）
迴圈裡跑使用者指令一律 `</dev/null`；brief 與設定的欄位是資料，不做 pathname expansion、不 eval
process.md 的單 repo 行格式不變；多 repo 新增的形狀只有共用契約列的那幾種；已結案任務的資料夾一個字都不改寫
測試全程用暫存目錄當 `ws` 根（`DK_WS`）、本機 bare repo 當 remote、假 herdr、假 `gh`；不碰真的 `~/ws`、`~/repo甲` 或任何家目錄專案，不連網，不真的 sleep 超過 2 秒
新增檔只有：`.dkbo/bin/dk-ws`、`tests/unit/48_ws.bats`、`tests/unit/49_multirepo_close.bats`、`tests/unit/25_docs_wsrepo.bats`、`changes/2026-12-24-wsrepo.md`；不新增 settings 鍵；新的環境變數只有 `DK_WS`（預設 `$HOME/ws`）
行數上限照舊：`skills/run/SKILL.md` ≤60（現 60）、`LEADER.md` ≤30（現 30）、`skills/auto/SKILL.md` ≤40、`skills/brain/SKILL.md` ≤40——改寫既有句子收進去
本倉是 public：不寫下游專案名與這台機器的專案名，例子用 `shop`、`web`、`api`；文案是繁體中文；`CHANGELOG.md` 與 `.dkbo/VERSION` 不動，條目寫進 `changes/2026-12-24-wsrepo.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試只在交件前跑一次；同波的實作成員送 `[DONE]` 給 leader 後再前景送同內容給 backend-docs，後者收齊才核對文件、跑完整測試、更新小檔的測試條數；別人的新測試檔未完成造成的紅照實列出即可交件

## 名詞
- **產品**：`<DK_WS>/<產品>/`，名字 `[a-z][a-z0-9-]{0,30}`；它自己是一個 git 倉（**主 repo**），只追蹤 `.dkbo/`、`README.md`、`.gitignore` 與入口檔，底下每個 repo 資料夾寫進 `.gitignore`
- **子 repo**：產品資料夾底下的獨立 git 倉，名字同 `DK_REPOS` 的規則 `[a-z][a-z0-9_]{0,15}`；主 repo 在 `DK_REPOS` 裡叫 `hub`，路徑 `.`
- **例外形態**：`<DK_WS>/<產品>/` 本身就是程式 repo、`.dkbo/` 在它裡面、`DK_REPOS` 是空的（`<DK_WS>/<產品>/.dkbo`，掃得到）；`list`、`check`、`upgrade` 照做，`add`、`remote` exit 2 說明
- **有變更的 repo**：任務分支在該 repo 有主分支沒有的 commit。沒有變更的 repo 不接主分支、不測、合併時略過
- **該 repo 的主分支**：該 repo 主工作樹此刻簽出的分支；detached HEAD → 整個結案前置不過（exit 1）、一個都不合

## 驗收標準
- [ ] AC1 （多倉接主分支與重測）`dk-task-close` 對多 repo 任務：逐個有變更的 repo 判斷要不要接主分支（判定同單 repo 的 `needs_sync`，排除任務記憶只對放 `.dkbo/` 的主 repo 有意義）；要接就在它的 worktree `git merge` 接進來。任一 repo 衝突 → 每個 repo 這次的接入都還原到接之前的 HEAD、exit 3，列出哪個 repo 哪些檔（帶 `--auto` 時 exit 3、7 都照既有契約變成 exit 6）。**行的時機**：`main-sync repo <名> <前> <主> <後>` 在所有要接的 repo 都接成功之後才一起寫；衝突時只寫 `conflict` 行，不留已被還原的三 sha 行。全部接好後，只要有任何一個接過，就把**所有有變更的 repo** 的測試都重跑（主 repo 用 `DK_TEST_CMD`、其餘 `DK_TEST_CMD_<名>`，環境同 wave-close）；任一紅 → 其餘照跑完、exit 7、列出紅的 repo 與各自的 log。接入衝突由修復波解掉後重跑，就算這次不用再接，**所有有變更的 repo** 也都要先重測、全綠才往下（判定用 `conflict` 行之後有沒有各 repo 自己的 `tests` 行，不新增 process 行形狀）。紅了之後沒有修復波就重跑 → 擋下（同單 repo）；任一 repo 在紅之後有新的結波 commit 就算有修復波，但**所有有變更的 repo 都要先重測**、全綠才往下（根因常在另一個 repo；測試：`web` 紅、修復波只改 `api`，重跑時 `web` 有重測，仍紅就 exit 7）；測試被中斷 → 下次先補跑。**補跑的判定**：任一 repo 有接入時，每個有變更的 repo（含這次沒接入的）在該次接入之後都要有自己的 `tests` 行，缺一個就算中斷、下次補跑；三 sha 行還沒寫就被中斷時沿用單 repo 的退路（結波後有 merge commit 就算 pending 要補測，`--auto` 由 ⑩ 退回）。測試含：衝突還原、解掉後重跑 `--auto` 能過；第二個 repo 測試前中斷，重跑會補測
- [ ] AC2 （多倉自動合併）`dk-task-close --auto` 接受多 repo 任務，①–⑩（定義見 `dk-task-close` 裡 `auto_check_*`、`check_tip` 的註解與 `.dkbo/README.md`）逐條適用，逐 repo 判：③–⑤、⑦ 不變；⑥ 有變更的 repo 沒有自己的測試指令就算「沒有測試」而退回，沒變更的 repo 不要求（主 repo 有變更卻沒有 `DK_TEST_CMD` 一樣退回，刻意從嚴，寫進 README）；⑧ 用 AC1；⑩ 每個 repo 的分支 HEAD 都要等於它最後一次結波的 commit（沿它自己的接入行往前走；從沒 commit 過的 repo 要等於 `.repos` 的 base）。任一不成立 → 退回並寫明是哪個 repo。in-tree 任務照舊不支援
- [ ] AC3 （一起合，失敗就停）全部預檢過才逐 repo 真合併；合併順序：子 repo 依 `DK_REPOS` 順序、主 repo 最後。`task-close merged <sha>`、report 與 INDEX 的 sha 是主 repo 合併後的 HEAD（主 repo 沒變更就是它當時的 HEAD），另在輸出與 report 的結果行之後列出每個 repo 的合併 sha（重跑接著合時，先前已合的從 git 歷史查，不為此新增 process 行）。中途失敗照既有 exit 4：不自動退回、列出已合（含合併 sha）、失敗、還沒碰的，worktree 與分支全留；排除原因後重跑要能接著合完（已合的 repo 不重合、不報錯），最後正常結案
- [ ] AC4 （建產品）`dk-ws init <產品> [--display "<顯示名>"]`：在 `<DK_WS>/<產品>` 建主 repo，把執行這支指令的 `.dkbo/`（只含發佈內容，不含 `tasks/` 的任務、`decisions.md`、`settings.env`、`PROJECT.md`、`.sessions/`；這些由 `install.sh` 從 seed 補）複製過去並跑它的 `install.sh`，寫 `DK_PRODUCT`、`DK_REPOS="hub=."`、`README.md`、`.gitignore`，做第一個 commit；`install.sh` 產生的 `.claude/skills/`、`.agents/` 寫進 `.gitignore`，做完 `git status --porcelain` 要是空的。資料夾已存在 → exit 2 不動
- [ ] AC5 （放進 repo）`dk-ws add <產品> <來源> [--name <名>] [--move "<人的原話>"]`：名字省略時取來源的資料夾名或倉名，不合命名規則（如含 `-`）、是 `hub`、或重複 → exit 2 要求 `--name`；產品有進行中的任務、佇列或雜務 → exit 2。來源是 URL、scp 寫法或本機 bare 倉 → `git clone`；是本機資料夾 → 一定要 `--move`，先檢查再搬：是 git 倉根、不在別的產品底下、`herdr agent list` 裡沒有任何 agent 的 cwd 在它底下（herdr 不在就 exit 2 說明）、Linux 上另查 `/proc/*/cwd` 沒有別的程式在它底下（查不到的平台印提醒）、同一檔案系統（不同就 exit 2，請人自己搬）、沒有進行中的 merge／rebase。用 `mv` 搬，未 commit、未追蹤、gitignore 的檔都原樣保留；有 linked worktree 就 `git worktree repair` 並驗證；搬完驗 HEAD、`git status`、分支與搬前相同，不同就搬回去並 exit 1。成功後更新 `DK_REPOS` 與 `.gitignore`、commit 主 repo、搬進來的 repo 自己已有 `.dkbo/` 就印提醒、不動它的檔；印出要補的測試指令鍵（`DK_TEST_CMD_<名>`、`DK_SETUP_CMD_<名>`）
- [ ] AC6 （看與查）`dk-ws`（同 `list`）掃 `<DK_WS>/*/.dkbo`，每個產品一列：名字、顯示名、dkbo 版本、repo 數、進行中任務、待決數、是否在跑佇列；`dk-ws check [<產品>]` 列問題：`DK_REPOS` 對不上資料夾、repo 沒寫進 `.gitignore`、缺測試指令、主工作樹不乾淨或 detached、版本落後於執行這支指令的 `.dkbo`；只讀、不寫任何檔，有問題 exit 3。「不乾淨」只算已追蹤檔的改動，且不算 `.dkbo/tasks/` 與 `.dkbo/decisions.md`；例外形態要認得、不報錯
- [ ] AC7 （更新 dkbo）`dk-ws upgrade [<產品>…] "<人的原話>"`：省略產品＝全部；有進行中任務、佇列或雜務在跑的產品跳過並列出；只換發佈內容，`tasks/`、`decisions.md`、`settings.env`、`PROJECT.md`、`.sessions/`、自訂角色檔與被改過的角色檔都不動（改過的列出來請人比對）。**改過的判準**：與主 repo 裡上一次 `dk-ws init`／`upgrade` 的 commit（用固定的 commit 訊息前綴認）裡的同一個檔比，相同才換；找不到基準就當成改過。這個「改過就不換」**只適用角色檔**（`roles/*`）；其餘發佈檔（`bin/`、`lib/`、`VERSION` 等）改過也照換，並列出「改過、已換成新版，舊版在 git」。找不到基準時一樣要列：印一行說明查不到基準，再列出與新版不同而被換掉的檔。新版已移除的發佈檔：與基準相同就刪、不同就留並列出。要換的檔有未 commit 的改動，或內容與新版不同而沒被 git 追蹤（含被 ignore，換了就救不回）→ 該產品跳過並列出；列出新版 seed 有而該產品 `settings.env` 沒有的鍵與其預設值，不代寫；跑 `install.sh`、commit 主 repo；任一產品失敗就還原該產品並續跑下一個，最後彙總。目標版本**等於或新於**來源 → 略過並列出，不降版（測試：來源較舊時目標的檔與 HEAD 都不變）
- [ ] AC8 （私有紀錄倉）`dk-ws remote <產品> "<人的原話>"`：要有已登入的 `gh`，用 `gh repo create <登入帳號>/<產品>-dkbo --private` 依序：先印出完整的 `<擁有者/名稱>` → 建倉 → 查一次確認是 private，不是就不加 origin、不推、exit 1 → 加成主 repo 的 `origin` → 推主分支。已有 origin：指向同一個倉而主分支還沒推成功 → 只補推；其他 → exit 2。預設名稱可用 `--repo <擁有者/名稱>` 改
- [ ] AC9 （波 2：推送多倉）`dk-ship push "<原話>"` 支援多 repo：先對每個 repo 檢查（單 repo 的每條前置都適用），列出每個 repo 要推的 commit 數、remote 與分支，沒有新 commit 或沒有 remote 的寫明略過；任一 repo 前置不過 → 一個都不推；依子 repo 順序、主 repo 最後逐一推，一個失敗就停並列出已推與未推，exit 1；推成功的 `github.com` repo 各自起 CI 監看（紅的待決項題目帶 repo 名）。`dk-ship`、`ci`、`fix-request` 多 repo 時用 `<名>:<sha>` 或逐 repo 列
- [ ] AC10 （波 2：雜務多倉）`dk-chore --code --repo <名>` 在該 repo 開 worktree 與分支；多 repo 專案沒給 `--repo` → exit 1 說明。`dk-chore-close` 依記錄對那個 repo 做接主分支、依賴鉤子、測試（該 repo 自己的指令）與合併；單 repo 與非程式雜務不變
- [ ] AC11 （文件，兩波各做自己的部分）`.dkbo/README.md` 一節講資料夾規則、`dk-ws` 用法、多倉自動合併的條件與中途失敗怎麼收拾；兩份頂層 README 指令表加 `dk-ws`、目錄圖；`skills/init/SKILL.md`：在產品資料夾裡初始化時從 `DK_REPOS` 逐 repo 問測試指令；現況過時的段落要改：`.dkbo/README.md` 講「多 repo 專案的程式雜務只在主 repo 進行」（約 :113）與 push「多 repo 專案不支援」（約 :140）的兩處，另核對 :89、:90、:218 附近只限單 repo 的描述；PR 不支援多 repo 那句保留。skill 用正向補充：run 篇結案段寫多倉任務也能 `--auto`、中途失敗（exit 4）排除後重跑會接著合；brain 篇寫 `--repo <名>`；auto 篇寫多倉產品的題目要標明 repo。`LEADER.md` 的授權段把「搬專案、更新 dkbo」列進要人一句話的事；`changes/2026-12-24-wsrepo.md` 含 `- 升級（產品資料夾與多倉）：` 一條與「尚未在真的多倉產品上實跑」。`25_docs_wsrepo` 斷言：README 含 `dk-ws`、`DK_WS`、`main-sync repo`、「主 repo 最後」；LEADER 含「搬專案」；run 篇含「多倉」；波 2 再斷言 README 不再有「多 repo 專案的程式雜務只在主 repo 進行」與 push 不支援多 repo 的那句、brain 篇含 `--repo`；各篇行數上限
- [ ] AC12 （波 2：接起來，擁有者 backend-close）`49_multirepo_close` 一條端到端：用 `dk-ws init`＋`dk-ws add` 建出有 `web`、`api` 的產品，跑一個同時改兩個 repo 的任務到 `dk-task-close --auto` 成功；開工後 `api` 的主分支另有程式變動，斷言有接入、兩個 repo 都重測、都合併；另一條：`web` 測試紅 → 兩個 repo 的主分支都沒動
- [ ] AC13 `tests/run.sh` 全綠且 `37_shellcheck` 沒有 skip；兩波各自成立；每位 dev 的 report「## 測試」附自己 AC 的取紅紀錄

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-close | .dkbo/bin/dk-task-close, .dkbo/lib/repos.sh, tests/unit/12_task_close.bats, tests/unit/33_repos.bats, tests/unit/49_multirepo_close.bats | .dkbo/**, tests/** | — |
| backend-ws | .dkbo/bin/dk-ws, .dkbo/install.sh, tests/stub/cli/**, tests/stub/herdr, tests/stub/responses/**, tests/unit/48_ws.bats, tests/unit/14_install.bats | .dkbo/**, tests/** | — |
| backend-ship | .dkbo/bin/dk-ship, tests/unit/45_ship.bats | .dkbo/**, tests/** | — |
| backend-chore | .dkbo/bin/dk-chore, .dkbo/bin/dk-chore-close, tests/unit/11_chore.bats | .dkbo/**, tests/** | — |
| backend-docs | .dkbo/README.md, .dkbo/LEADER.md, .dkbo/PROJECT.md, .dkbo/skills/**, README.md, README.en.md, changes/2026-12-24-wsrepo.md, tests/unit/25_docs_wsrepo.bats, tests/unit/25_docs_policy.bats, tests/unit/04_docs.bats | .dkbo/**, changes/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| `dk-ws` 指令 | backend-ws@波1 | backend-close@波2, backend-docs@波1 | `dk-ws [list]`；`init <產品> [--display "<名>"]`；`add <產品> <來源> [--name <名>] [--move "<原話>"]`；`check [<產品>]`；`upgrade [<產品>…] "<原話>"`；`remote <產品> "<原話>" [--repo <擁有者/名稱>]`；退出碼 0 成功、1 執行失敗、2 用法或前置不過、3 `check` 有問題；根目錄 `DK_WS`（預設 `$HOME/ws`） | 動它要先 ESCALATE |
| 多 repo 的 `main-sync` 行 | backend-close@波1 | backend-docs@波1, backend-chore@波2 | `main-sync repo <名> <前> <主> <後>`；`main-sync repo <名> tests ok｜failed｜skipped (<指令或原因>)`；`main-sync repo <名> conflict: <檔…>`；單 repo 的行照舊不帶 `repo <名>` | 動它要先 ESCALATE |
| 多 repo 推送與雜務 | backend-ship@波2 | backend-docs@波2 | `dk-ship push "<原話>"` 一次推整個產品；`dk-ship ci [<名>:<sha>]`、`fix-request [<名>:<sha>]` | 動它要先 ESCALATE |
| 雜務的 repo | backend-chore@波2 | backend-docs@波2 | `dk-chore <角色> "<交代>" --code --repo <名>`；記錄檔多一行 `repo=<名>` | 動它要先 ESCALATE |

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-close | 多倉接主分支、自動合併、中途失敗可續，用手工建的多 repo 夾具驗（AC1、AC2、AC3） | L | AC1–AC3 過；完整測試只紅在別人未完成的新測試檔可交件 | 預設 |
| 1 | 實作 | backend-ws | `dk-ws` 全部子指令（AC4、AC5、AC6、AC7、AC8） | L | AC4–AC8 過；同上 | |
| 1 | 實作 | backend-docs | AC11 中自動合併與 `dk-ws` 的部分 | M | AC11 波 1 部分與 AC13 過 | |
| 2 | 實作 | backend-ship | 推送與看 CI 支援多倉（AC9） | L | AC9 過；同上 | 預設 |
| 2 | 實作 | backend-chore | 程式雜務支援多倉（AC10） | M | AC10 過；同上 | |
| 2 | 實作 | backend-close | 用真的 `dk-ws` 建產品的端到端測試，對不上就修自己的檔、是 `dk-ws` 的問題就 `[BUG]` 給待命的 backend-ws（AC12）；另補 AC1 邊界：衝突未解時跑過 `--no-sync` 留下的 `tests ok` 不算數，`conflict` 之後的第一個結波行也是重測起點（比照 `red`），附測試與取紅 | M | AC12 過；同上 | |
| 2 | 待命 | backend-ws | 只修 AC12（backend-close 送來的 `[BUG]`）抓到的 `dk-ws` 問題；沒有就不用動 | M | 沒有未修的 BUG | |
| 2 | 實作 | backend-docs | AC11 中推送與雜務的部分 | M | AC11 全部與 AC13 過 | |
