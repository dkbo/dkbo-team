# 結案方式在關卡①決定 — 給 backend-docs 的切片（波 1）
由 dk-wave-open 產生，只讀。完整 brief 在 /home/bal/project/teamflow/.dkbo/tasks/2026-12-19-autofinish/brief.md。

## 目標
結案方式在關卡①由人決定並凍結：`等人`（預設，現況）、`自動合併`、`自動合併並關 tab`。選了自動的任務，執行領導寫完報告後由 `dk-task-close --auto` 機械判定，過了就合併（並關 tab），不過就退回等人並寫明原因；自主裁定不擋合併。合併後報告最上面多一行摘要。
不做：push、PR 模式、合併後自動 revert、多任務的合併佇列、風險分級；不升版；人手動跑的 `dk-task-close`（不帶 `--auto`）除了多一行摘要，行為不變。

## 全域約束（全文）
bash 3.2+；不得使用 bash 4 語法（關聯陣列、${x^^}、declare -A、mapfile）；依賴只有 herdr 0.9.0、git ≥ 2.17、jq ≥ 1.5、flock，不得新增必要依賴；`setsid` 是選用的（有才用，沒有照舊 `nohup`）；`date -d`／`date -r` 不得使用
shellcheck 零警告（`37_shellcheck.bats` 守）
否定斷言一律用 tests/helpers.bash 的 refute_grep（grep 類）或 refute（其他指令），不得寫 `! cmd`；`35_test_hygiene.bats` 會擋
既有測試語意不變：不刪、不放寬，只允許新增斷言或隨行為改期望值；`04_docs.bats` 的行數上限不得放寬（`skills/run/SKILL.md` ≤60、`skills/plan/SKILL.md` ≤25、`LEADER.md` ≤30）——補規則要改寫既有句子收進去
改任何檔之前先 `grep -l <檔名> tests/unit/*.bats`，並 grep 寫死的計數斷言（`grep -c`、`wc -l`、`-eq <數字>`）：引用它的測試檔不在你的可改欄、而你的改動會讓它紅，就 `[ESCALATE]`，不要自己改
process.md 的 `gate1 approved` 那一行**一個字都不變**（`dk-leader` 用 `^[^ ]+ gate1 approved$` 整行比對，`dk-timeline` 也認它）；結案方式另記一行
不新增 settings.env 鍵、不新增 bin、不新增 skill、不新增測試檔；`.task.env` 新鍵只有 `DK_FINISH` 一個（由 `dk_env_set` 追加，`templates/task.env` 不動）；測試裡不寫死未來的絕對日期
本倉是 public：註解、測試、文件、CHANGELOG 不寫下游專案名與其員工名
面向使用者與員工的文案是繁體中文；不升版：變更併入 CHANGELOG 的 `## Unreleased` 節，`.dkbo/VERSION` 與 README 的 `VER=` 不動
例外：本任務的成員**可以**修改 `.dkbo/` 底下的腳本、規則檔與 skill 文件（PROTOCOL 停止條件「不改 .dkbo/ 規則檔」在本任務不適用；ruling 見 process.md）；但只能改所有權表劃給自己的檔
編輯一律用切片「## 倉庫」段的 worktree 路徑；`$DK_ROOT` 指向主樹，只拿來跑 `dk-msg`，不得當編輯路徑
取紅一律 cp 到獨立目錄或 `git archive <base>` 解到暫存目錄做，不在 worktree 用 `git stash`／`git checkout -- <檔>`（同波三人共用一個 worktree）
領導跑的是主樹的腳本：本任務的新行為在本任務內一次都不會生效（本任務自己的結案方式是等人）；report 不得宣稱「本波已用到」
backend-close、backend-brief 送出 `[DONE]` 給 leader 之後，再前景送一則同內容的 `[DONE]` 給 backend-docs；backend-docs 等兩則都到了才跑完整測試填條數

## 你的波次
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-docs | AC7–AC9：run SKILL 的不停車句與結案步驟、plan SKILL 第 7 步、`.dkbo/README.md` 與頂層 README、CHANGELOG Unreleased。名稱、退出碼與行格式照「共用契約」表逐字抄；等另兩位的 `[DONE]` 都到了，在 worktree 跑完整 `tests/run.sh`，把 CHANGELOG 的測試條數填成實跑值再送 `[DONE]` | M | 04/21/25 全過；全套實跑綠（紅了對擁有者送 `[BUG]` 並回報 leader）；CHANGELOG 測試條數等於實跑值 |  |

## 倉庫
/home/bal/project/teamflow/.worktrees/autofinish
編輯一律用上面的 worktree 路徑；$DK_ROOT 指向主樹的 .dkbo/，只拿來跑 dk-msg 等 bin，不得當編輯路徑

## 你的檔案所有權
| 成員 | 可改 | 只讀 |
|---|---|---|
| backend-docs | .dkbo/skills/run/**, .dkbo/skills/plan/**, .dkbo/README.md, README.md, README.en.md, CHANGELOG.md, tests/unit/04_docs.bats, tests/unit/25_docs_policy.bats, tests/unit/21_version.bats | .dkbo/bin/**, .dkbo/lib/**, .dkbo/templates/**, tests/** |

## 共用契約（全文）
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| DK_FINISH | backend-brief | backend-close, backend-docs | `.task.env` 的 `DK_FINISH="<wait 或 merge 或 merge-close>"`，由 `--gate1` 用 `dk_env_set` 寫入；鍵不存在或空值等同 `wait`。brief 標頭行 `結案方式：<等人 或 自動合併 或 自動合併並關 tab>`；process 行 `finish <值>`，`gate1 approved` 行不變。backend-close 的測試自己在夾具的 `.task.env` 寫這個鍵，不等 backend-brief 交件 | 動它要先 ESCALATE |
| --auto 的對外行為 | backend-close | backend-docs | 指令 `dk-task-close --auto`；退回時 exit 6（含合併衝突；帶 `--auto` 不會回 3）、stdout `auto-declined: <原因>`、process `auto-declined: <原因>`、report 第 2 行 `⚠ 未自動合併：<原因>`；未達成標記是 AC 行內的 `【未達成】`（run SKILL 逐字用同一個字串）；整枝評議被取代的 skipped 理由只認 `單波` 與 `修復波` 兩個開頭（run SKILL 逐字用）；通過時同既有合併輸出，`merge-close` 另記 process `task tab close scheduled <tab>`；摘要行 `摘要：<merged 或 in-tree> <sha>・自主裁定 <N> 條・遺留 <M> 條` 在 `結果：` 行之下；環境變數 `DK_TAB_CLOSE_DELAY`（預設 5） | 動它要先 ESCALATE |

## 驗收標準（全文）
- [ ] AC1 （brief 標頭）`templates/brief.md` 標頭第 4 行新增 `結案方式：等人   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）`。值的取法：`結案方式：` 之後到三個連續空白或行尾為止、去頭尾空白。合法值只有 `等人`、`自動合併`、`自動合併並關 tab` 三個。`dk-brief-check`：有這一行而值不合法 → FAIL，訊息列出三個合法值；沒有這一行（舊 brief）→ 不 FAIL、不 WARN，視為 `等人`。`16_brief_check` 補：三個合法值各過、非法值 FAIL、沒有這一行照過
- [ ] AC2 （關卡①凍結）`dk-task-new <short> --gate1` 在既有三道閘之後讀 brief 的結案方式：值不合法 → `dk_die`（不記 `gate1 approved`）；合法或沒有這一行 → 用 `dk_env_set` 寫 `DK_FINISH`（`等人`→`wait`、`自動合併`→`merge`、`自動合併並關 tab`→`merge-close`），照舊記 `gate1 approved`（該行不變），緊接著另記一行 process `finish <wait|merge|merge-close>`。之後改 brief 那一行不影響 `DK_FINISH`（凍結的理由寫進註解：執行領導會改 brief，不能讓它自己把等人改成自動合併）。`05_task_new` 補：三個值各自寫出正確的 `DK_FINISH` 與 `finish` 行、非法值擋下且沒有 `gate1 approved`、沒有這一行得 `wait`、`gate1 approved` 行仍是整行相等；`13_leader` 補一條：`--gate1` 寫了 `DK_FINISH="merge"` 之後跑 `dk-leader <short> --run`，`.task.env` 的 `DK_FINISH` 仍是 `merge`（交棒不得把它洗掉；若會洗掉，修法在 `dk-task-new` 這一側做不到就 `[ESCALATE]`）
- [ ] AC3 （`--auto` 的判定：全部成立才合併）`dk-task-close --auto`：通過既有前置（report.md 存在、沒有活著的 pane、worktree 乾淨）之後、任何合併動作之前，逐條檢查下列條件，**不成立的全部列出**（不是遇到第一條就停），有任何一條不成立就退回等人。規則刻意從嚴：只認「乾乾淨淨跑完」的任務，曾經紅過、跳過、審後改過的一律等人，不寫解除條件（之後依實跑數據再放寬）。比對 process.md 的行一律錨定行首的時間欄之後（`^[^ ]+ <token> …`），`ruling:`、`更正:` 這類自由文字行裡提到這些字樣不算。「段是 ok」的定義：`verdict` 之後的文字依 `/` 切段，一段要有 `<別名>:`、且其後去掉前導空白符合 `^ok([^A-Za-z0-9]|$)`（`ok`、`ok (…)`、`ok（…`、`ok — …` 都算；`important N`、`skipped (…)`、其他字、沒有別名的段都不算）。條件：① `DK_FINISH` 是 `merge` 或 `merge-close`（空值不成立）→ 不成立時原因「結案方式是等人」；② 不是 in-tree 任務（`DK_WORKTREE` 等於專案根）也不是多 repo 任務（`dk_repos_multi` 為真）→「in-tree 任務不支援自動合併」／「多 repo 任務暫不支援自動合併」，這兩種不再往下判；③ 每個有 `wave-open <N> ` 行的波 N，都有 `review <N> verdict` 行，且最後一條的每一段都是 ok →「波 <N> 的審查不是全 ok」（沒有 verdict、被 `review <N> skipped:` 跳過的純文件波、有 reviewer 沒回來、還有 Important，都落在這一條）；④ 最後一條 `review task verdict` 或 `review task skipped:` 行（`task` 含 `task(…)` 寫法，正規式 `task(\([^)]*\))?`）存在，且它是每一段都 ok 的 verdict，或是理由以 `單波` 或 `修復波` 開頭的 skipped（`單波` 開頭的只在 process.md 的 `wave-open` 行恰好只有一個波號時才算）→「沒有通過的整枝評議」；⑤ process.md 沒有任何 `review-drift ` 行 →「波 <N> 審查後有改動」；⑥ 每個有 `wave-open <N> ` 行的波都有 `wave-close <N> tests ` 行，且所有這種行都不含 `failed`、也不是 `tests skipped (no DK_TEST_CMD)` →「波 <N> 測試紅過或沒有測試」；⑦ brief 的 `## 驗收標準` 段沒有以 `- [ ] AC` 或 `- [x] AC` 開頭且含專用標記 `【未達成】` 的行 →「有驗收項未達成」；⑧ 主分支在 `DK_BASE` 之後，`.dkbo/tasks/` 與 `.dkbo/decisions.md` 以外的路徑沒有變動（legacy 任務沒有 `DK_BASE` 視為不成立）→「主分支在開工後有新 commit，合併結果沒被測過」；⑨ 合併預檢沒有衝突 →「合併有衝突」（帶 `--auto` 時預檢一律先跑；預檢發現主樹有會被覆蓋的本地變更時照既有規則 exit 5、優先於所有退回原因、不寫 report）。⑩ 任務分支的 HEAD 就是最後一次結波的 commit：process.md 最後一條 `commit <sha> wave <N>` 行的 sha 與 `git rev-parse` 任務分支 HEAD 的前綴相等；沒有這種行時，任務分支相對 `DK_BASE` 不得有任何 commit →「最後一次結波之後還有 commit，沒審過也沒測過」（結波後在 worktree 手動補的 commit 就落在這一條）。process.md 裡有幾條 `ruling: [自主]` 都**不是**條件
- [ ] AC4 （退回的動作）AC3 任一條不成立：什麼都不合併、不刪 worktree 與分支、不關 pane；記 process `auto-declined: <原因，以；分隔>`（行首 token 刻意不用 `task-close`：`dk-timeline` 拿 `task-close` 當結案時間）；只有 ⑨ 不成立時也是 exit 6，並照舊另記一行 `merge-conflict <分支> repos:<名>`；**帶 `--auto` 時不會回 exit 3**，exit 3 只出現在不帶 `--auto` 的時候；report.md 標題行的下一行寫入 `⚠ 未自動合併：<同一串原因>`（已有這一行就取代，不重複插入）；`herdr notification show "dkbo: <顯示名> 等你拍板" --body "<原因>"`（失敗不擋）；commit 任務記憶；stdout 印 `auto-declined: <原因>`；exit 6。檔頭的退出碼註解加上 6。之後人或領導不帶 `--auto` 重跑 `dk-task-close` 照常合併，並拿掉 `⚠ 未自動合併` 那一行。`--auto` 與 `--abandon` 同時給 → `dk_die`。`12_task_close` 的測試：**會合併的**（每個夾具都要有一條 `commit <sha> wave N` 行，sha 等於夾具任務分支的 HEAD，⑩ 才會過）——單波任務（`review 1 verdict a: important 3` 之後有 `review 1 verdict a: ok（複看 Important 0）`、`review task skipped: 單波，…`、`wave-close 1 tests ok`）；兩波任務、整枝評議一次全 ok（`review task verdict a: ok — 無 Important`）；整枝評議被 `review task skipped: 修復波 3 的…` 取代；process 有 5 條 `ruling: [自主]`；`ruling:` 自由文字提到 `review-drift` 與 `wave-close 1 tests failed`（不錨定就會誤判）。**會退回的**（各一條，斷言原因文字）——① 空值與 `wait`；② in-tree、多 repo；③ 沒有 verdict、最後一條是 `important 2`、`a: ok / b: skipped (逾時)`、只有 `review 2 skipped: 純文件`；④ 沒有任何 task 行、`review task skipped: all kinds down`、task verdict 全 skipped、`ruling:` 自由文字提到 `review task verdict` 但沒有真的那一行；⑤ 有 `review-drift 1:` 行（之後有複看 verdict ok 也照樣退回）；⑥ `tests failed` 之後又 `tests ok`（紅過就退回）、`tests skipped (no DK_TEST_CMD)`、有 `wave-open 2` 卻沒有 `wave-close 2 tests`；⑦ 有 `【未達成】` 標記（AC 文字出現未達成三個字但沒有標記的不退回）；⑧ 主分支有新 commit（只動 `.dkbo/tasks/` 的不退回）；⑩ 最後一條 `commit … wave 1` 之後 worktree 又多一個 commit；④ 另加「兩個波號配 `單波` 開頭的 skipped」；⑨ 衝突回 6 不回 3；本地變更優先回 5；三條同時不成立時三條都列出；退回後不帶 `--auto` 重跑合併成功且 ⚠ 行消失
- [ ] AC5 （摘要行）每一次合併成功（帶不帶 `--auto`、含 in-tree）都在 report.md 的 `結果：` 行下一行寫 `摘要：<merged|in-tree> <sha>・自主裁定 <N> 條・遺留 <M> 條`：N 是 process.md 裡含 ` ruling: [自主]` 的行數；M 是 report.md `## 未完成 / 遺留` 段裡以 `- ` 開頭的行數。已有 `摘要：` 開頭的行就取代；沒有 `結果：` 行就不寫、不報錯。`templates/report.md` 在 `結果：` 行下加一行 `摘要：（由 dk-task-close 填入，不要手填）`。`12_task_close` 補：merged 與 in-tree 各一條（數字正確）、重跑不重複、沒有 `結果：` 行不動；`--abandon` 不寫摘要
- [ ] AC6 （通過後的收尾）`--auto` 判定全過：照既有流程合併；成功後 `herdr notification show "dkbo: <顯示名> 已自動合併 <sha>"`（失敗不擋）。`DK_FINISH=merge-close` 且 `DK_TASK_TAB` 非空時：記 process `task tab close scheduled <tab>`（在最後一次 commit 記憶之前），stdout 印完之後以脫離本行程的背景行程（有 `setsid` 用它，沒有用 `nohup`）等 `DK_TAB_CLOSE_DELAY` 秒（環境變數，預設 5）再 `herdr tab close <tab>`（這支背景行程的 stdin、stdout、stderr 都導到 `/dev/null`，否則呼叫端會等它結束才返回），這種情況不印「任務 tab 沒有自動關」那一句。`DK_FINISH=merge` 或不帶 `--auto`：tab 不關、那一句照印（現況）。合併中途失敗（exit 4、5）時不關 tab、不發「已自動合併」。`12_task_close` 補：merge-close 會呼叫 `tab close`（測試設 `DK_TAB_CLOSE_DELAY=0` 並等 stub log 出現，不得真的 sleep 5 秒；另一條設 2 秒，斷言 `dk-task-close` 在 2 秒內就返回、之後 stub log 才出現 `tab close`）、merge 不呼叫、不帶 `--auto` 即使 `DK_FINISH=merge-close` 也不呼叫、exit 4 時不呼叫
- [ ] AC7 （run SKILL）`.dkbo/skills/run/SKILL.md`（全檔 ≤60 行，改寫既有句子、不加行）：「不停車」段列舉會停的情況那一句，把「關卡③（合併）」改成「關卡③（結案方式是等人，或 `dk-task-close --auto` 退回時）」；「結案」第 2 步結尾與第 3 步改寫：報告寫完後看 `.task.env` 的 `DK_FINISH`——空或 `wait` 就照舊停在關卡③給人拍板；`merge`／`merge-close` 就跑 `dk-task-close --auto`，exit 0 即結案（`merge-close` 幾秒後 tab 會自己關，人多半不在場，要交代的話一律在跑 `--auto` 之前寫進 report.md，不靠畫面），exit 6 就把印出的原因告訴人、停在關卡③（合併衝突也在這裡，不自己開修復波），exit 4／5 照既有規則。「跑一波」第 4 步在「複看 waves/N.diff」之後加半句：複看完要再記一條新的 `review N verdict`（最後一條 verdict 還是 `important N` 的話 `--auto` 會退回）。結案第 2 步講「不修、記 BACKLOG」的地方加半句：Important 降級不修的，**不得自己記新的 `ok` verdict**——`review <對象> verdict` 只能抄 reviewer 報告的結果；降級的 Important 會讓 `--auto` 退回等人，這是預期行為（`--auto` 從嚴：審後改過、測試紅過、有審查被跳過的任務也一律等人）。同一步講整枝評議 skipped 的兩種寫法（`單波，…`、`修復波 N 的…`）註明開頭不得改字（`--auto` 靠這兩個前綴認它是被波審查取代）。exit 1（前置不過）照故障段處理後重跑 `--auto`；若處理方式是在 worktree 手動補 commit，`--auto` 會以「最後一次結波之後還有 commit」退回等人，這是預期行為。並寫明領導不得自己改 `DK_FINISH`。「熔斷器」段把「對應驗收項在 brief 標未達成」改成「在 brief 該條 AC 行尾加上 `【未達成】`」（故障段同一種說法一併改）。`25_docs_policy` 補一條：run SKILL 含 `dk-task-close --auto`、`DK_FINISH`、`auto-declined`、`【未達成】`
- [ ] AC8 （plan SKILL）`.dkbo/skills/plan/SKILL.md`（全檔 ≤25 行）第 7 步改寫：關卡①除了三份文件，還要請人決定結案方式（講清楚三個選項與預設是等人；自動合併時自主裁定是事後複核；只有乾淨跑完的任務才會自動合併——每波審查全 ok、沒有跳過、測試一次就綠、結波後沒有手動 commit、開工後主分支沒動——其餘一律退回等人），把人的決定寫進 brief 標頭的 `結案方式：` 那一行再跑 `--gate1`。`25_docs_policy` 補一條：plan SKILL 含 `結案方式` 與三個合法值、且不含 `四種硬條件` 這個舊說法
- [ ] AC9 （說明文件）`.dkbo/README.md`：任務生命週期或結案的說明處加一小段「結案方式」（三個值、在關卡①決定並凍結成 `DK_FINISH`、`--auto` 的十個條件（全部成立才合併；刻意從嚴，之後依實跑數據放寬；直接寫明選了自動合併之後，只有每一波一次就綠、沒有純文件波、結波後沒有手動 commit、開工後主分支沒動過的任務才會自動合併，其餘仍停在關卡③，不是功能壞了）、摘要行、退出碼 6（帶 `--auto` 不回 3）、自動合併是一個 merge commit 可用 `git revert -m 1 <sha>` 一次退回、執行領導不得改 `DK_FINISH`、要中途改就由人編輯 `.task.env`）；頂層 `README.md`／`README.en.md` 講關卡③與 `dk-task-close` 的句子同步一句。`CHANGELOG.md` 的 `## Unreleased` 節追加 feat(finish) 一條（含上述要點）、一條「升級」提醒（舊 brief 沒有這一行視為等人；`--auto` 尚未實跑驗證；開工後主分支有別的任務或雜務合併進來就會退回等人；整枝評議的 Important 被判不修時會退回等人；專案沒設 `DK_TEST_CMD`、有純文件波跳過審查、測試曾經紅過、審查後有人改過檔、結波後在 worktree 手動補過 commit 時，一律退回等人），並把「測試：N bats（+M）」那一行更新成實跑值
- [ ] AC10 `tests/run.sh` 全綠（含 `35_test_hygiene`、`37_shellcheck` 實跑不是 skip）；每位 dev 的 report「## 測試」附自己 AC 的取紅紀錄

## 同波成員
backend-close(L) backend-brief(M) backend-docs(M)
