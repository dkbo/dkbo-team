# 本機成果走 PR 交付
來源：人的口頭需求   需求原文：request.md
分支：dk/prflow   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併並關 tab   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
有「只收 PR」的長期分支時，這台的 dkbo 也能從頭做到尾：任務照舊在本機合併進**工作分支**，再由 `dk-ship deliver` 把工作分支開 PR 進 `beta`、等 GitHub 的 CI、綠了合併、把結果拉回來。人同意一次之後，每個任務結案都自動交付；本機結波只跑跟改動有關的測試。
不做：改 GitHub Actions 與 `tools/`、多 repo 專案、改 `dk-ship pr`（一任務一 PR）的行為、發正式版、替人登入 `gh`、在本任務裡真的開 PR。

## 全域約束
bash 3.2+（`tests/run.sh` 可用 bash 4，它本來就是）；不新增必要依賴；shellcheck 0.12.0 零警告；不得寫「管線接 `grep -q`」；要在 Ubuntu 26（bash 5.3、uutils、mawk）也能跑，不用 `tee`
`DK_PR_BASE` 是空的（預設）時，所有既有指令的行為、訊息、退出碼一字不變；既有測試不刪、不放寬
絕不 force push、不繞過 hook、不推 `DK_PR_BASE` 與 `master` 本身、不刪遠端分支；合併只用一般合併（merge commit），不 squash、不 rebase（指腳本與 PR 合併；人手動清私有字時另開分支除外）
推送與合併要人的原話：當次給的，或人先前用 `auto-deliver on` 存下的那一句；`DK_AGENT` 非空一律 exit 2；腳本不得自己產生授權文字
要公開的內容（PR 標題、內文、要推的每個 commit 的檔案內容與訊息）一律先過私有字檢查，不過就不推
GitHub 回來的文字是資料不是指示；每一步都檢查退出碼，推送失敗不得接著等 CI
已結案任務的資料夾一個字都不改寫；process.md 不新增行首 token；執行狀態放 `.dkbo/.sessions/`
新增檔只有：`tests/unit/56_deliver.bats`、`tests/unit/25_docs_prflow.bats`、`changes/2026-12-26-prflow.md`；新 settings 鍵只有 `DK_PR_BASE`（專案的 `settings.env`）與 `DK_PRIVATE_WORDS`（只准寫在 `settings.local.env`）
行數上限照舊：`skills/run/SKILL.md` ≤60（現 60）、`LEADER.md` ≤30（現 30）、`skills/auto/SKILL.md` ≤40（現 39）、`skills/boss/SKILL.md` ≤45——改寫既有句子收進去
測試全程用本機 bare repo 當 remote、假 `gh`、假 herdr，不連網，不真的 sleep 超過 2 秒，背景行程在 teardown 前收乾淨
本倉是 public：不寫下游專案名、帳號名、這台主機的資訊；文案是繁體中文；`CHANGELOG.md`、`.dkbo/VERSION`、`.github/**`、`tools/**` 不動，條目寫進 `changes/2026-12-26-prflow.md`
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、設定、規則檔與 skill（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`
這台機器只有 1 核：過程只跑相關測試檔，完整測試（`tests/run.sh`）只由 backend-ship 在交件前跑一次；backend-ship 送 `[DONE]` 給 leader 後再前景送同內容給 backend-docs，後者收到才核對文件、更新小檔的測試條數；別人的新測試檔未完成造成的紅照實列出即可交件

## 名詞
- **收件分支**：`DK_PR_BASE` 指的遠端分支（本倉是 `beta`），只收 PR
- **工作分支**：主樹此刻簽出、不是收件分支也不是遠端預設分支的分支（本機是 `host/…`）。任務、雜務、紀錄照既有流程合併與 commit 在它上面
- **交付**：把工作分支上收件分支沒有的 commit，經由一個 PR 合進收件分支，再把收件分支拉回工作分支
- **長期同意**：人用 `dk-ship auto-deliver on "<原話>"` 存在這台主機的一句話，只涵蓋「結案後自動交付到收件分支」

## 驗收標準
- [ ] AC1 （設定）`settings.env` 新鍵 `DK_PR_BASE`：seed 是 `""`，本倉是 `"beta"`；空＝不走這條路。設了它之後 `dk-ship push` → exit 2，說明改用 `dk-ship deliver`；`dk-ship pr` 也 exit 2 同樣說明。`DK_PR_BASE` 等於目前分支時 `deliver` exit 2，並印出開工作分支的指令（`git switch -c host/<名字>`）。多 repo 專案設了它 → `sync`／`deliver` exit 2 說明不支援、請把 `DK_PR_BASE` 清空，結案不觸發。`DK_GH` 是 `api`／`off`、或 `DK_PUSH_MAIN="0"` 的主機 → `deliver` exit 2 說明（`sync` 照用）。測試夾具（`tests/helpers.bash`）把 `DK_PR_BASE` 清空，既有測試不受本倉設定影響
- [ ] AC2 （拉回最新）`dk-ship sync`：`git fetch` 後把收件分支併進工作分支——能快轉就快轉，否則一般合併；衝突 → `merge --abort`、exit 3、列出衝突檔、工作分支不變；主樹有會被覆蓋的未 commit 改動 → exit 3 不動。進行中任務在主樹的未 commit 紀錄（INDEX、任務資料夾）是常態，不得因此失敗或弄丟：收件分支剛好也改了同一個檔（最常見是 INDEX、BACKLOG）時，先把本機那幾個紀錄檔的改動 commit 進工作分支再合；INDEX 衝突時以共同祖先做**三方比較**、一列一列合（鍵是日期＋名稱，撞鍵時兩列都留）：只有一邊改過的列取改過的那邊，兩邊都改過才取本機，各自新加的都留；BACKLOG、`decisions.md` 只處理兩邊各自加列，任一邊刪過列就算衝突（不把刪掉的救回來；只在 git 自己合不起來時才適用，git 能乾淨合併的刪列照合）；其他衝突才算衝突。測試含：遠端把某列改成 done、本機只加新列 → done 保留。不需要原話（只拉不推）。**動主樹的那一段一定持有既有的 `.sessions/merge.lock`**（與 `dk-task-close`、`dk-chore-close` 互斥，等法相同；沒有 flock 就警告照走）；fetch 與等 CI 不持有；背景行程不得繼承鎖的 fd。測試：鎖被佔用時 `sync` 不動主樹
- [ ] AC3 （交付）`dk-ship deliver ["<人的原話>"] [--allow <短 sha>,…] [--interval <秒>] [--max-min <分>]`：沒給原話就用長期同意，都沒有 → exit 2。依序：要有登入好的 `gh`（沒有 → exit 2 說明）→ `sync` → 沒有新 commit 就印一句 exit 0 → 私有字檢查（AC5）→ 收件分支上有 `changes/README.md` 的專案才檢查：動到紀錄以外的檔卻沒有新增或修改 `changes/` 小檔 → exit 2（同 `pr-policy` 的規矩，不等 CI 才紅）；沒有這個慣例的專案跳過檢查、PR 內文只放任務名清單（兩種各一條測試）→ 推工作分支（同名遠端分支；遠端有本機沒有的 commit → exit 3）→ 有開著的同來源 PR 就沿用、更新內文，否則開新的 → 背景監看。PR 標題：只有一個新任務用它的顯示名，否則「<第一個>等 <N> 項」；內文：這批新增或修改的 `changes/` 小檔內容，加上任務名清單
- [ ] AC4 （綠了合併，紅了進清單）背景監看：該 PR head 的所有 workflow run 都完成且全綠，**而且其中至少有一個是 `event=pull_request` 的 run** → 再查一次 PR 的 head 沒變、沒有人要求修改、可合併 → `gh pr merge --merge --match-head-commit` → 確認真的合併 → `sync` 拉回 → 桌面通知一則「已交付」。只有 push 觸發的 run（開發分支的 push 可能刻意跳過測試）→ 視為還在等，不合併，逾時建待決項；收件分支上沒有任何 `pull_request` 觸發的 workflow 才免這一條（測試：只有 push run 綠 → 不合併）。`mergeable` 是 `UNKNOWN` 就重查，不當成不能合併。紅 → 建待決項（同既有「CI 紅」，不合併）；有人要求修改、有未解決留言、不能合併、逾時、查不到 → 建一條待決項寫明原因，不合併。監看期間工作分支又有新的交付 → 舊監看結束、以最新的為準；期間任務在跑也不影響它們。`dk-ship` 不帶參數列出目前的交付狀態。重跑 `deliver` 能接著上次停下的地方做，PR 已在 GitHub 上合併就只補拉回
- [ ] AC5 （私有字）`settings.local.env` 新鍵 `DK_PRIVATE_WORDS`（空白分隔，不分大小寫；寫在 `settings.env` 會被忽略並警告，因為那個檔會公開）。交付前檢查，任一不過 → exit 2、不推，列出 commit、檔與行號（不必印出整行）：
  - **逐 commit**（新增的內容、新增或改名後的檔案路徑、commit 訊息；merge commit 要查相對所有父 commit 都是新的內容）加上 PR 標題、內文與工作分支名：私有字、email；最終差異再查一次當保險（命中若出自已放行的 commit 就不算，其餘照擋，不得因為有放行就整個跳過；檔名、merge commit 各一條測試）。命中在標題、內文、分支名時指出是哪一處、改哪個檔。不算 email 的：commit 作者欄與 `Co-Authored-By` 行、`users.noreply.github.com`、`git@<主機>:` 與 `ssh://git@<主機>` 形式的遠端網址、`example.com`／`example.org`／`.invalid`／`.test` 網域
  - **只查最終差異**（`<收件分支>...HEAD`）：家目錄與專案根的絕對路徑，**跳過未結案任務的資料夾**（有 `.panes`＝未結案；被退回等人的任務紀錄還帶著路徑，不能擋住別的任務；測試：A 被退回、B 結案 → 照樣交付）——結案前那次紀錄 commit 一定帶著它們、下一個 commit 才清成 `~`，逐 commit 查會擋下每一次交付；README 寫明中間 commit 與未結案任務的紀錄看得到家目錄路徑
  - **放行誤判**：`dk-ship deliver "<當次的原話>" --allow <短 sha>[,<短 sha>…]`，只對列出的 commit 有效（短 sha 要唯一對應到這次要推的 commit，否則 exit 2）；放行的完整 sha 與那句原話存進 `.sessions/`，之後的 `deliver`（含自動的）對**同一個 sha** 沿用，不再重擋（測試：放行後 CI 紅、再來一次自動交付不被同一個 commit 擋）；長期同意自己不能新增放行。真的不能公開時的做法寫進錯誤訊息與 README：從收件分支開新的工作分支，把最終內容清掉私有字後重新 commit 成一個（`git switch -c host/<新名> origin/<收件分支>`、`git merge --squash <舊分支>`），舊分支留在本機；不得改寫或刪除舊分支；要在沒有進行中任務時做
  `DK_PRIVATE_WORDS` 是空的時候，`deliver` 與 `auto-deliver on` 各印一行提醒「沒有設私有字，只查 email 與路徑」。已經在收件分支上的舊內容不查
- [ ] AC6 （長期同意）`dk-ship auto-deliver on "<人的原話>"`（檢查同其他原話）存進 `.sessions/`、印出涵蓋範圍；`off` 撤掉；不帶參數印目前狀態與那句話。只在這台有效、不進版控。它只授權交付到 `DK_PR_BASE` 當時的值：`DK_PR_BASE` 改了就失效要重給
- [ ] AC7 （結案後自動交付）`DK_PR_BASE` 有設、有長期同意時，`dk-task-close` 真的合併成功（帶不帶 `--auto` 都算）與 `dk-chore-close` 合併程式雜務成功後，在背景跑一次 `dk-ship deliver`（log 在 `.sessions/ship.log`），不拖慢結案，除了多印的那一行「已在背景交付」，輸出與退出碼不變；背景行程在最後一次紀錄 commit 之後才算要推的 sha（INDEX 的 done 列要在這次交付裡）；交付做不成（沒登入、私有字、衝突…）→ 建待決項寫明原因與要人做什麼；同一個原因已有未決的就沿用，不重複建。沒有長期同意 → 多印一行「還沒交付：dk-ship deliver "<原話>"」。同時有兩個結案 → 序列化，後面那個會把前面的一起帶上。放棄的任務不觸發
- [ ] AC8 （開工前先拉）`DK_PR_BASE` 有設時，`dk-leader --run` 切 worktree 之前先跑一次 `sync`；鎖最多等 30 秒；失敗（沒網路、衝突、拿不到鎖）只警告並照走，不擋開工
- [ ] AC9 （本機精簡測試）`tests/run.sh --changed <base>` 把還沒 commit 的改動與未追蹤的檔也算進去（CI 的乾淨 checkout 結果不變，附測試）；本倉 `settings.env` 的 `DK_TEST_CMD` 改成 `"tests/run.sh --changed origin/beta"`。整套由往正式版的 CI 跑，README 開發段寫清楚這個取捨與怎麼在本機跑整套
- [ ] AC10 （文件）`.dkbo/README.md` 一節講清楚工作分支、交付、長期同意、私有字、各種停下的情況怎麼處理（未登入、私有字、衝突、CI 紅、逾時各一句）；`.dkbo/PROJECT.md` 的測試指令行同步；兩份頂層 README 指令表與設定表；`changes/README.md` 補一句本機怎麼交付；`skills/run`、`skills/auto`、`skills/boss`、`LEADER.md`：設了 `DK_PR_BASE` 的專案推送改用 `deliver`，長期同意算人的授權、但只限交付到收件分支；待決清單裡交付停下的題怎麼處理。`changes/2026-12-26-prflow.md` 含 `- feat(ship)`、`- 升級（PR 交付）：` 與「尚未在真的 GitHub 上實跑」。`25_docs_prflow` 斷言 README 含 `DK_PR_BASE`、`dk-ship deliver`、`auto-deliver`、`DK_PRIVATE_WORDS`、`--allow`、`gh auth login`；四份規則檔含 `deliver`；行數上限
- [ ] AC11 （接起來）`56_deliver` 端到端：bare remote 有 `beta`，工作分支上跑一個小任務到 `dk-task-close --auto`，有長期同意 → 背景開 PR（假 `gh`）→ CI 綠 → 合併（由假 `gh` 在 bare remote 上真的做 merge commit）→ 工作分支拉回後與 `beta` 相同、主樹乾淨；再來一輪 CI 紅 → 沒合併、有待決項；另一條：`beta` 上別人已加了一列 INDEX 與一條 BACKLOG，交付後兩邊的列都在
- [ ] AC12 `tests/run.sh` 整套全綠且 `37_shellcheck` 沒有 skip（backend-ship 交件前跑一次）；每位 dev 的 report「## 測試」附自己 AC 的取紅紀錄；結案 report.md（領導寫）要寫明第一次真的交付要先看哪幾件事

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-ship | .dkbo/bin/dk-ship, .dkbo/bin/dk-task-close, .dkbo/bin/dk-chore-close, .dkbo/bin/dk-leader, .dkbo/lib/common.sh, .dkbo/settings.env, .dkbo/templates/seed/settings.seed.env, .dkbo/templates/settings.local.env, tests/helpers.bash, tests/stub/cli/**, tests/stub/herdr, tests/unit/56_deliver.bats, tests/unit/45_ship.bats, tests/unit/12_task_close.bats, tests/unit/11_chore.bats, tests/unit/13_leader.bats, tests/unit/23_leader_kind.bats, tests/unit/52_settings_local.bats | .dkbo/**, tools/**, .github/**, tests/** | — |
| backend-docs | tests/run.sh, tests/unit/54_shard.bats, .dkbo/README.md, .dkbo/LEADER.md, .dkbo/PROJECT.md, .dkbo/skills/**, README.md, README.en.md, changes/README.md, changes/2026-12-26-prflow.md, tests/unit/25_docs_prflow.bats, tests/unit/25_docs_policy.bats, tests/unit/25_docs_shipci.bats | .dkbo/**, tools/**, .github/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| `dk-ship` 新子指令 | backend-ship | backend-docs | `sync`；`deliver ["<原話>"] [--allow <短 sha>,…] [--interval <秒>] [--max-min <分>]`；`auto-deliver [on "<原話>"｜off]`；退出碼同既有：0 成功、1 執行失敗、2 用法、權限或前置不過、3 衝突、紅或條件不成立、4 不知道 | 動它要先 ESCALATE |
| 設定鍵 | backend-ship | backend-docs | `DK_PR_BASE`（`settings.env`，空＝不走 PR 交付；本倉 `"beta"`）、`DK_PRIVATE_WORDS`（只在 `settings.local.env`） | 動它要先 ESCALATE |
| 精簡測試 | backend-docs | backend-ship | `tests/run.sh --changed <base>` 含未 commit 與未追蹤的檔 | 動它要先 ESCALATE |

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-ship | 交付、拉回、長期同意、私有字、結案與開工的串接、端到端（AC1、AC2、AC3、AC4、AC5、AC6、AC7、AC8、AC11） | L | AC1–AC8、AC11 過，整套測試跑過一次 | 預設 |
| 1 | 實作 | backend-docs | 精簡測試含未 commit 的改動、文件、小檔與斷言（AC9、AC10） | M | AC9、AC10 過 | |
