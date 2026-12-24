# 自動取名與遠端控制
來源：人的口頭需求   需求原文：request.md
分支：dk/titlerc   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併並關 tab   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
同時開好幾個產品時一眼分得出誰是誰：①任務 tab 自動顯示「產品・任務・狀態」並隨進度更新，人手動改過就不再覆蓋；②一個指令改給人看的任務名；③執行中的 lead 自動開 Remote Control，手機上看得到同樣的「產品・任務」。
不做：BOSS 層、改 herdr 註冊名（`leader-<短名>` 是送訊息的地址）、員工與規劃領導開 RC、改分支或資料夾名、push、升版。

## 全域約束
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

## 名詞
- **產品名**：`settings.env` 的 `DK_PRODUCT`；空或讀不到就用專案根資料夾名
- **任務名**：`dk-title set` 設過的名字，沒設過就是 `.task.env` 的 `DK_DISPLAY`
- **狀態**：依 process.md 與 `.task.env` 的事實推導，不另外記；從上往下第一個成立的：
  1. `task-close merged`／`task-close in-tree` → `已完成`；`task-close abandoned:` → `已放棄`（只有這三種 `task-close` 行算結束）
  2. 以下任一成立而**其後**沒有成功結案、也沒有新的 `wave-open` → `等你決定`：`auto-declined:`、`task-close merge-failed`、`task-close local-changes`、`merge-conflict`；或 `gate1-held:` 之後沒有 `gate1 approved`；或該任務有未決的待決項
  3. 有開著的波，且該波最後一條 `review <N> spawned` 之後沒有該波的 `review <N> verdict` 或 `review <N> skipped:` → `波<N>審查`
  4. 有開著的波 → `波<N>`
  5. 有 `handoff run-leader` 行：已結過任何一波 → `收尾`，否則 `準備中`
  6. 其餘 → `計畫中`

## 驗收標準
- [ ] AC1 （算出標題）`lib/title.sh`：`dk_title_status <任務資料夾>` 依名詞段印狀態，每一種各有一條測試，含「退回後又開修復波 → `波<N>`」「`merge-failed` 不是已完成」「審查改記 `skipped:` 後回到 `波<N>`」；比對 process.md 錨定欄位，自由文字行提到同樣字樣不算。`dk_title_make <任務資料夾> tab|session` 印標題，另有只收產品與任務名、不需要任務資料夾的形式（規劃領導在 `dk-task-new` 之前就要命名）：tab 是 `<產品>・<任務>・<狀態>`，session 是 `<產品>・<任務>`；換行與控制字元換成空白、連續空白併成一個、總長超過 60 個字元時只截短任務名（加 `…`），產品與狀態保留完整，任務名至少留 1 個字元加 `…`，仍超過就允許超長；截斷以字元為準、不切半個 UTF-8 字元（用既有的 `dk_utf8_trunc`）
- [ ] AC2 （tab 自動更新）任務 tab（`DK_TASK_TAB`）建立時的 label 就用 tab 標題（狀態直接用 `準備中`，那時 `handoff run-leader` 行還沒寫）；之後由 `dk-watch` 的輪詢每一輪比對，標題有變才呼叫一次 `herdr tab rename`，沒變不呼叫；`DK_TASK_TAB` 是空的就不呼叫 herdr。**還沒交棒的佇列任務**，守望用同一套規則更新它的規劃 tab（id 在佇列的 `tab` 欄），所以關卡①停下後下一輪會變成 `等你決定`（附測試）；沒有記 id 的規劃（非佇列、grid 模式在人自己的 pane 旁邊）不更新任何 tab，README 寫明。`dk-task-close` 不帶自動關 tab 而合併或放棄、結束前自己更新最後一次（結案會停掉守望）；`--auto` 退回時守望還在，當場也更新一次，讓人立刻看到。**人改過就不覆蓋**：上次由 dkbo 設的 label 存在 `.sessions/title/<任務資料夾名>`；「讀目前 label、rename、寫記錄」在同一把鎖內完成（flock 軟依賴）；rename 前先記下將要設的值，目前 label 等於上次設的、或等於將設的值，都算 dkbo 設的；比較前兩邊都去頭尾空白、併連續空白；其餘才視為人改過，記下並從此不再更新這個任務的 tab。rename 失敗不得判為人改過，下一輪重試；讀不到 label 就這一輪不動；沒有記錄時，label 是 `dk/<短名>`（升級前已在跑的任務）就接手，其他視為人改過。**記錄連同 tab id 一起存**：「上次設的值」與「人改過」只對同一個 tab id 有效，換 tab（交棒）就重新開始。dkbo 建立 tab 時就寫記錄：任務 tab 在寫入 `DK_TASK_TAB` 之前寫好；規劃 tab 那時還沒有任務資料夾，把建立時的 label 與 tab id 記在佇列項裡，守望第一次更新時當作上次設的值。測試含：佇列規劃 tab 從建立到 `gate1-held` 真的變成 `等你決定`（不得手動預先寫好記錄檔）、人改過規劃 tab 而交棒後的任務 tab 照常更新、交棒後第一次輪詢不判為人改過、rename 後還沒寫完記錄就中斷、沒有記錄的兩種、rename 失敗後下一輪成功。規劃領導的 `plan/<短名>` tab 建立時改用 `<產品>・<任務>・計畫中`，關 tab 的既有邏輯靠 id 不靠 label，照舊
- [ ] AC3 （改名指令）`dk-title [<短名>]`（省略＝目前綁定的任務）印該任務的 tab 與 session 標題、是否被人改過（判法與守望共用同一個函式，沒有記錄的 tab 也要答對）；`dk-title set [<短名>] "<新名>"` 改任務名並立刻更新 tab（原本被判為人改過的，也重新接手）；`dk-title auto [<短名>]` 清掉自訂名、恢復自動；新名規則同 `dk-task-new` 的顯示名（空、換行、`"`、`$`、反引號、反斜線拒絕，exit 2）。自訂名放 `.sessions/title/`，不改 `.task.env`、INDEX、brief。已在跑的 lead 的 session 與 RC 標題不會變，要印一句說明請人在該 session 打 `/rename <新名>`
- [ ] AC4 （session 名）執行領導與規劃領導的 CLI 以 session 標題命名（`kind_session_args` 的對象從 `dk/<短名>` 改成它）；`dk-leader` 組 CLI 參數改成陣列；`kind_session_args` 的輸出維持現狀（`dk-spawn`、`dk-chore` 仍以字串接上，它們的名字不含空白），`dk-leader` 要的陣列形式另給函式；名字含空白時仍是一個參數（測試斷言 `herdr agent start … --` 之後收到的參數個數與內容）；codex、agy 沒有對應旗標，照舊不帶。員工（`dk-spawn`、`dk-chore`）的 session 名照舊是註冊名，不改
- [ ] AC5 （RC）新 settings 鍵 `DK_RC`：`"1"` 時執行領導（`dk-leader --run`）的 claude 帶 `--remote-control <session 標題>`；規劃領導、員工、雜務、reviewer 一律不帶；`"0"` 或讀不到不帶。各 kind 新增 `kind_rc_args <名字>`（一行一個參數或等價、能放進陣列的形式），codex、agy 回空。`--remote-control` 與 `--name` 同時帶。有帶 RC 旗標時，`dk-leader --run` 的兩個失敗出口（`herdr agent start` 失敗、首段提示失敗或逾時）各多印一句，內容不同：`agent start` 失敗 → 先看那個 pane：停在 RC 確認就在那裡按過，並印出接下來真的走得通的步驟（以實作當下 `--run` 重跑的實際行為為準，不得留下兩個 claude）；CLI 已退出或不支援 RC 才把 settings.env 的 `DK_RC` 改成 `"0"` 再重跑；首段提示失敗或逾時 → 先看那個 pane：停在 RC 確認就在那裡按過、再照既有訊息重送提示，CLI 已退出才改 `DK_RC="0"` 再重跑（pane 還活著時重跑 `--run` 會判成已交棒，不會用新設定重啟）。不自動重試；沒帶 RC 時不印。兩個出口各有測試，各自斷言自己那句。seed 是 `DK_PRODUCT=""`、`DK_RC="1"`；本倉 `settings.env` 是 `DK_PRODUCT=""`、`DK_RC="1"`；`23_leader_kind` 的鍵數 15 → 17；環境變數裡繼承來的同名值不算
- [ ] AC6 （文件）`.dkbo/README.md` 一節：標題格式、狀態清單、人改過就不覆蓋、`dk-title` 用法、RC 開給誰、**RC 期間對話內容會存在 Anthropic 伺服器**、怎麼關（單一產品 `DK_RC="0"`、整台機器用 Claude Code 的 `disableRemoteControl`）、每台機器第一次要先手動打一次 `/rc` 按過確認（否則 lead 啟動會卡在對話框；卡住時照 AC5 兩種情況各自的處理）、非佇列與 grid 模式的規劃不更新 tab、需要 claude.ai 登入、session 與 RC 標題不會隨進度變。兩份頂層 README：指令表加 `dk-title`、設定表加兩個鍵。`skills/init/SKILL.md`：初始化時問產品名與要不要開 RC（講明會上傳）。`skills/run/SKILL.md` 第 0 步的 tab label 說法改掉。`.dkbo/PROJECT.md` 提到 label `dk/<short>` 的地方同步。`changes/2026-12-24-titlerc.md` 含 `- 升級（取名與 RC）：` 一條（兩個新鍵、不補就不開 RC）。`25_docs_titlerc` 斷言：README 含 `dk-title`、`DK_PRODUCT`、`DK_RC`、`disableRemoteControl`、`Anthropic`、`/rc`；init 篇含 `DK_RC`；run 篇不再寫 label 是 `dk/<short>`；行數上限
- [ ] AC7 `tests/run.sh` 全綠且 `37_shellcheck` 沒有 skip；每位 dev 的 report「## 測試」附自己 AC 的取紅紀錄。backend-title 另在 report 附一次真環境唯讀確認：`herdr tab get <自己的 tab>` 回的欄位含 `label`；不在真 herdr 上改任何 tab 名。結案 report.md 要寫明兩個與人原話的出入：狀態只在 tab、升級的既有專案 RC 預設不開

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-title | .dkbo/bin/dk-title, .dkbo/lib/title.sh, .dkbo/lib/common.sh, .dkbo/bin/dk-leader, .dkbo/bin/dk-watch, .dkbo/bin/dk-task-close, .dkbo/kinds/**, .dkbo/settings.env, .dkbo/templates/seed/settings.seed.env, tests/stub/herdr, tests/stub/responses/**, tests/unit/46_title.bats, tests/unit/13_leader.bats, tests/unit/23_leader_kind.bats, tests/unit/44_queue.bats, tests/unit/03_kinds.bats, tests/unit/09_watch.bats, tests/unit/12_task_close.bats | .dkbo/**, tests/** | — |
| backend-docs | .dkbo/README.md, .dkbo/PROJECT.md, .dkbo/skills/init/SKILL.md, .dkbo/skills/run/SKILL.md, README.md, README.en.md, changes/2026-12-24-titlerc.md, tests/unit/25_docs_titlerc.bats, tests/unit/25_docs_policy.bats | .dkbo/**, changes/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| `dk-title` 指令 | backend-title | backend-docs | `dk-title [<短名>]`；`dk-title set [<短名>] "<新名>"`；`dk-title auto [<短名>]`；退出碼 0 成功、2 用法或名字不合法、1 其他 | 動它要先 ESCALATE |
| 標題格式與狀態字 | backend-title | backend-docs | tab：`<產品>・<任務>・<狀態>`；session 與 RC：`<產品>・<任務>`；狀態字：計畫中、準備中、波<N>、波<N>審查、收尾、等你決定、已完成、已放棄 | 動它要先 ESCALATE |
| 設定鍵 | backend-title | backend-docs | `DK_PRODUCT`（空＝用資料夾名）、`DK_RC`（`"1"` 開、其餘不開；seed 與本倉 `"1"`，讀不到視為 `"0"`） | 動它要先 ESCALATE |

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-title | 標題推導、tab 更新、改名指令、session 名、RC（AC1–AC5） | L | AC1–AC5 與 AC7 過 | 預設 |
| 1 | 實作 | backend-docs | 說明文件、init 與 run 篇、小檔與斷言（AC6） | M | AC6 與 AC7 過 | |
