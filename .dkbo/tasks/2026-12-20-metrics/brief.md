# dk-metrics 任務統計
來源：人的口頭需求   需求原文：request.md
分支：dk/metrics   worktree：（/dkbo-run 交棒時建立）
結案方式：等人   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
新增唯讀指令 `dk-metrics`：從任務紀錄（process.md、messages.log、新增的 guard.log）算出每個任務的中斷次數、計畫審查與波審查的輪數、autofinish 的退回原因與自動合併率、各階段耗時，單一任務印詳表、`--all` 印跨任務總表（可加別的專案的 `.dkbo/` 目錄一起算）。另在 `dk-guard` 補一個紀錄點，讓「guard 擋下幾次」之後數得出來。
不做：寫任何任務檔或 process.md（guard.log 由 guard 寫，不是 dk-metrics 寫）；改既有任何 process 行的格式；回頭補歷史任務的紀錄；JSON 輸出（`dk-status --json` 已是 dashboard 的出口）；圖表；token 或費用統計；不升版。process 行格式以 autofinish 與 brloop 的 brief 為準（見全域約束最後兩條）。

## 全域約束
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
可並跑：本任務不必等其他任務合併，過關卡①後可以直接 `/dkbo-run`；與 autofinish、brloop 只重疊 `CHANGELOG.md`、`README.md` 的指令表與文件測試（各加各的幾行），合併時這幾處預期有機械式衝突，照 run SKILL 處理。process 行格式仍以那兩個任務的 brief 為準（兩者目前都已合併）：autofinish 已合併（`finish <值>`、`auto-declined: <原因>`、`task-close merged <sha>` 行與 `DK_FINISH`）；brloop 已合併（2bdf7fc），加了 `brief-review round <N> <別名…>`、`brief-review over-cap: <原話>` 行、每輪各一份報告與 `lib/review.sh` 的輪計算函式——在那個基礎上做，不得改動它們的行為與斷言
backend-metrics、backend-guard 送出 `[DONE]` 給 leader 之後，再前景送一則同內容的 `[DONE]` 給 backend-docs；backend-docs 等兩則都到了才跑完整測試填條數

## 名詞（本 brief 全文照這個意思用）
- **任務**：`<dkbo 目錄>/tasks/` 底下名字符合 `^[0-9]{4}-[0-9]{2}-[0-9]{2}-[^/]+$` 的資料夾（同 `dk-status` 的 `DK_TASK_RE`）。沒有 process.md 的任務（例：只留 brief 的舊資料夾）列出來但各欄為 `—`，不報錯
- **中斷事件**：下表「中斷事件」契約裡的九種，各自依式子逐行計數；`watch died` 以「不同時間戳的數目」計（同一次死亡 events 與 poll 各記一行）
- **三大類**（重現先前人工統計用）：卡審批＝`blocked`；額度＝`limit` ＋ `timeout … → kind … down`；逾時＝`timeout … working (no kind down)` ＋ `timeout wave` ＋ `idle`
- **波**：process.md 有 `wave-open <N> ` 行的波號 N（去重）
- **波審查輪數**：該波 `review <N> verdict ` 行的條數。**Important 條數**：該波**第一條** verdict 行依 `/` 切段，每段要有 `<別名>:`，其後去掉前導空白不分大小寫符合 `^important +([0-9]+)` 取該數、符合 `^ok([^A-Za-z0-9]|$)` 取 0、其他（`skipped`…）不計；各段相加。整枝評議（`review task` 與 `review task(…)`）同樣算，另列一欄
- **修復波**：`wave-open` 行出現在第一條 Important 條數 >0 的 `review task verdict` 行之後的波（整枝評議後加開的波）。逐波審查之後順手加的波不算（process 沒有可靠標記，ruling 見 process.md）
- **自動合併**：process 有 `finish merge` 或 `finish merge-close`，且有 `task-close merged ` 行、該行之前沒有任何 `auto-declined: ` 行（近似：人手動不帶 `--auto` 合併選了自動的任務也會算進去；ruling 見 process.md）
- **計畫審查輪**：brloop 輪計算函式印出的**有效輪數**（非 `skip` 的輪）；process 一條 `brief-review ` 行都沒有的任務印 `—`。**必改走勢**：同一函式組的走勢字串去掉 `必改數走勢：` 前綴；沒有有效輪印 `—`
- **狀態**：最後一條 `task-close merged|in-tree|abandoned` 行的第三欄；沒有就是 `進行中`

## 驗收標準
- [ ] AC1 （單一任務）`dk-metrics [<任務>]`：引數規則同 `dk-timeline`（資料夾名或短名，短名取日期最晚者；省略取目前綁定的任務；找不到 `dk_die`）。印 markdown，依序五節，標題逐字：`## 中斷`（九種事件各一列、計數，加三大類小計三列；guard.log 不存在時「guard 擋下」那列印 `—（無紀錄）`，存在時印行數，並在其下逐樣式名列次數）、`## 計畫審查`（每輪一列：輪號、必改數或 skip、別名；最後一行是走勢字串；直接取 brloop 的函式輸出；沒有 `brief-review` 行的任務整節只印一行 `—`）、`## 波審查`（每波一列：波號、審查輪數、Important 條數、`review-drift <N>:` 行數、`wave-close <N> tests failed` 行數、`review <N> skipped:` 有無；另一列整枝評議；再一行「修復波：<波號，逗號分隔或 —>」）、`## 結案`（結案方式＝最後一條 `finish ` 行的值或 `—`；狀態；`ruling: [自主]` 行數；`auto-declined:` 每一條的原因依 `；` 切開逐條列）、`## 時間`（`dk-timeline <任務>` 的輸出原樣附上；它失敗時印一行錯誤摘要、不讓整支失敗）。`41_metrics` 用夾具斷言下列數字（人手算過，見 `tests/fixtures/README.md`）：highfix——額度 2（limit 2）、送不到 1（讀 `highfix-messages.log`）、波 2 個、逐波 verdict 共 2 條（另有 `review task verdict` 1 條，列在整枝評議那一列）；flowgap——limit 2、整波逾時 1、送不到 2（讀 `flowgap-messages.log`）、波 4 個、測試紅 1、逐波 verdict 共 6 條（另有 `review task verdict` 1 條，列在整枝評議那一列）；tasktab——limit 1、`timeout … → kind … down` 2（含一條帶 ` (quota?)`）、逾時 0、波 4 個（`ruling:` 裡寫的 `[TIMEOUT]` 不算）；autofinish——watch died 1 次（兩行同時間戳）、`ruling: [自主]` 5 條、波 1 個、波 1 審查 2 輪且 Important 1、process 裡出現在自由文字中的 `auto-declined` 不算（結案節的退回原因為空）
- [ ] AC2 （錨定與壞資料）`41_metrics` 以 heredoc 造任務補：自由文字行 `ruling: … blocked x …`、`note: limit …`、`timeout backend-docs 照預期：…`、`timeout wave 1: 卡在…`、`wave 1 timeout 60m：…` 全都不計；`block self-cleared a 12s` 計審批自解 1；`herdr-degraded: tab create` 計 1；verdict `a: important 2 / b: ok（Important 0）` 得 2、`a: ok — Important 1 已修` 得 0、`a: skipped (逾時)` 不計；兩條 `review task verdict`（important 2 → ok）之後的 `wave-open 3` 算修復波，而 important 0 的整枝評議之後開的波不算；`finish merge` ＋ `task-close merged` 算自動合併、中間夾一條 `auto-declined: 波 1 的審查不是全 ok` 就不算；沒有 process.md 的任務資料夾在 `--all` 裡一列 `—` 且 exit 0；process.md 有非 UTF-8 位元組或空行時不報錯；計畫審查：heredoc 任務寫 `brief-review round 1 p1`＋`state/reviewer-p1.report.md`（`## 結論` 下一行 `要改 4 處`）、`brief-review round 2 p1`＋`state/reviewer-p1.r2.report.md`（結論 `可以開工`），斷言 `## 計畫審查` 有 `1 4 p1`、`2 0 p1` 兩列、走勢行逐字 `必改數走勢：第1輪 4 → 第2輪 0`、`--all` 那一列的 `計畫審查輪` 是 `2`、`必改走勢` 是 `第1輪 4 → 第2輪 0`；另一個完全沒有 `brief-review` 行的任務，這兩欄都印 `—`
- [ ] AC3 （跨任務總表）`dk-metrics --all [<dkbo 目錄>…]`：先列本專案（`$DK_ROOT`）全部任務，再依序列每個引數目錄的任務（引數是另一個專案的 `.dkbo/` 路徑；不存在或沒有 `tasks/` 就 `dk_die` 點名該路徑，不印半張表）。印一張 markdown 表，一個任務一列，欄位與順序照共用契約「總表欄位」逐字；「專案」欄是該 `.dkbo/` 目錄上一層的 basename。總表的 `波審查輪`、`Important` 兩欄與彙總的「波審查 Important 總數」**只算逐波**（`review <N> verdict`），不含整枝評議（`review task…`），口徑與單一任務表的逐波列一致（人在關卡③定）。表後印 `## 彙總`：九種中斷事件與三大類的全體加總、`auto-declined` 原因依 `；` 切開後各原因的出現次數（多到少排序）、`選自動合併 <N> 個任務，自動合併 <M> 個`、計畫審查的有效輪數分布（`1 輪：<k> 個任務` …；`0` 與 `—` 的任務不進分布，另起一行 `無計畫審查：<k> 個任務`）、波審查 Important 總數與修復波總數。時長欄取自對該任務跑 `dk-timeline` 的「任務」「計畫」兩列的 `時長` 欄（別的專案的任務以 `DK_ROOT=<那個目錄>` 呼叫本倉的 `dk-timeline`）；`（進行中）` 原樣保留。`41_metrics` 補：把夾具任務放進兩個暫存 `.dkbo/` 目錄，`--all <第二個>` 的列數等於兩邊任務數之和、彙總的 limit 總數等於兩邊相加、「專案」欄是兩個不同的 basename；不存在的目錄 → exit 1 且 stdout 沒有表頭；`dk-metrics` 跑完前後 `find <dkbo 目錄> -newer <標記檔>` 為空（唯讀）
- [ ] AC4 （guard 紀錄點）`.dkbo/hooks/dk-guard` 每次拒絕（exit 2）之前，若 `DK_TASK_DIR` 非空且是可寫的目錄，追加一行到 `$DK_TASK_DIR/guard.log`，形狀照共用契約；寫失敗一律吞掉、不改變 exit code 與 stderr 訊息；`DK_TASK_DIR` 空（雜務員工）或不是目錄就不寫；放行（exit 0）時絕不寫。樣式名直接用 `_deny` 的第一個參數（`git push`、`rm -rf`、`專案自訂`…）。`40_guard.bats` 補：拒絕 `git push` 後 guard.log 恰一行且符合式子、樣式名是 `git push`、代理名取自 `DK_AGENT`（空時寫 `?`）；放行 `git status` 不產生檔；`DK_TASK_DIR` 指向不存在的路徑時仍 exit 2、stderr 不變、沒有建出目錄；`DK_TASK_DIR` 指向一個普通檔案時不寫也不報錯；寫入失敗時（`DK_TASK_DIR` 是可寫目錄、但裡面預先 `mkdir guard.log` 讓追加失敗——root 下也會失敗；另一條唯讀目錄在 `id -u` 為 0 時 skip）仍 exit 2 且 stderr 只有原本那一行；既有拒絕訊息的斷言全部照舊通過
- [ ] AC5 （說明文件）頂層 `README.md`／`README.en.md` 的指令表在 `dk-timeline` 那列之後加 `dk-metrics` 一列（英文版用英文）；`.dkbo/README.md` 在 `dk-timeline` 那段之後加一段：兩種用法、九種事件與三大類的定義、修復波與自動合併的近似定義、guard.log（誰寫、形狀、只有升級後的任務才有，舊任務一律印「無紀錄」）、「送不到」會被結構性誤送墊高（dev 照規則對 qa 送 `[DONE]`、那一波卻沒有 qa，也記成 `[UNDELIVERED]`；計法不變，只是讀數字時要知道）、計畫審查的輪數沿用 brloop 的計法（升級前的任務沿用 brloop 的舊制，整份算第 1 輪；該輪略過時記 0 個有效輪）、跨專案用法（引數是別的專案的 `.dkbo/` 路徑，輸出會出現那個專案的資料夾名，貼到公開地方前自己看過）；`.dkbo/skills/run/SKILL.md` 第 17 行講 `dk-timeline` 的句子改寫成同時提到 `dk-metrics [<任務>]`（不加行）。`CHANGELOG.md` 的 `## Unreleased` 追加 feat(metrics) 一條（要點同上；依據：先前人工翻 26 個任務的 process.md 才數出卡審批 6、額度約 28、逾時約 47，autofinish 的自動合併條件之後要依實跑數據放寬，需要可重跑的數字——不寫任務或下游專案名）、一條「升級」提醒（guard.log 只有升級後新派的 claude 員工才會寫；`dk-metrics` 尚未在下游專案實跑），並把「測試：N bats（+M）」那一行更新成實跑值。`25_docs_policy` 補一條：`.dkbo/README.md` 含 `dk-metrics`、`guard.log`、`--all`，兩份頂層 README 的指令表都有 `dk-metrics` 列，run SKILL 含 `dk-metrics`
- [ ] AC6 `tests/run.sh` 全綠（含 `35_test_hygiene`、`37_shellcheck` 實跑不是 skip）；每位 dev 的 report「## 測試」附自己 AC 的取紅紀錄；backend-metrics 另在 report 附「在本倉跑 `dk-metrics --all` 的輸出」全文，讀主樹的任務紀錄：`DK_ROOT=<主樹>/.dkbo <worktree>/.dkbo/bin/dk-metrics --all`（只讀；worktree 裡的 `.dkbo/tasks/` 是 base 的追蹤版本，列數會不同），並註明目前沒有任何任務有 `finish`／`auto-declined:` 行、結案這一面全是 `—`／0 不代表沒有退回（領導拿它對照先前的人工統計，不要求數字相等）

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-metrics | .dkbo/bin/dk-metrics, tests/unit/41_metrics.bats, tests/fixtures/README.md, tests/fixtures/tasktab-process.md, tests/fixtures/autofinish-process.md, tests/fixtures/flowgap-messages.log, tests/fixtures/highfix-messages.log | .dkbo/lib/**, .dkbo/bin/**, .dkbo/tasks/**, tests/helpers.bash, tests/stub/**, tests/unit/**, tests/fixtures/** | — |
| backend-guard | .dkbo/hooks/dk-guard, tests/unit/40_guard.bats | .dkbo/lib/**, .dkbo/bin/**, .dkbo/hooks/**, tests/helpers.bash, tests/unit/** | — |
| backend-docs | .dkbo/skills/run/**, .dkbo/README.md, README.md, README.en.md, CHANGELOG.md, tests/unit/04_docs.bats, tests/unit/25_docs_policy.bats, tests/unit/21_version.bats | .dkbo/bin/**, .dkbo/lib/**, .dkbo/hooks/**, .dkbo/skills/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| guard.log | backend-guard | backend-metrics, backend-docs | 路徑 `$DK_TASK_DIR/guard.log`；一次拒絕追加一行 `<YYYY-MM-DDTHH:MM> <代理名或 ?> <樣式名>`（時間同 `dk_now` 的格式，guard 自己用 `date +%Y-%m-%dT%H:%M` 產生、不 source common.sh；樣式名是 `_deny` 第一個參數，可含空白，取到行尾）；只追加、不輪替。backend-metrics 的測試自己造 guard.log，不等 backend-guard 交件 | 動它要先 ESCALATE |
| 中斷事件 | backend-metrics | backend-docs | 九種，名稱與式子（皆在行首時間欄之後、整行比對）：卡審批 `blocked <代理>$`；審批自解 `block self-cleared <代理> <N>s$`；額度 `limit <代理> → kind <k> down$`；逾時熔斷 `timeout <代理>( \(quota\?\))? → kind <k> down$`；逾時未熔斷 `timeout <代理> working \(no kind down\)$`；整波逾時 `timeout wave <N> \(<M>min\)$`；閒置 `idle <代理> <N>min$`；守望死 `watch died: (events\|poll) pid `（以不同時間戳計）；herdr 降級 `herdr-degraded: `。送不到改讀 messages.log：`^<時間> <寄件人> -> <收件人> \[UNDELIVERED\]`（所有寄件人）；guard 擋下讀 guard.log 行數。三大類定義見「名詞」 | 動它要先 ESCALATE |
| dk-metrics 對外行為 | backend-metrics | backend-docs | `dk-metrics [<任務>]` 五節標題逐字 `## 中斷`、`## 計畫審查`、`## 波審查`、`## 結案`、`## 時間`；`dk-metrics --all [<dkbo 目錄>…]` 印總表與 `## 彙總`；**總表欄位**依序：`專案`、`任務`、`狀態`、`結案方式`、`任務時長`、`計畫時長`、`波數`、`卡審批`、`審批自解`、`guard 擋下`、`額度`、`逾時`、`送不到`、`守望死`、`herdr 降級`、`計畫審查輪`、`必改走勢`、`波審查輪`、`Important`、`修復波`、`drift`、`測試紅`、`自主裁定`、`自動合併`；缺值印 `—`；唯讀、exit 0（引數錯 exit 1、用法錯 exit 2） | 動它要先 ESCALATE |
| 計畫審查的輪計算（外部：brloop，已合併 2bdf7fc） | — | backend-metrics | `.dkbo/lib/review.sh`：`dk_brief_rounds <任務目錄>` 每輪印一列 `<N> <必改數或 skip> <該輪別名…>`；`dk_brief_trend <任務目錄>` 印 `必改數走勢：第1輪 4 → 第2輪 0`，沒有有效輪印空；`dk_brief_tally` 讀 stdin 的 rounds 輸出印 `<有效輪數> <最後有效輪必改數或 -> <最後一輪 N 或 0>`。只呼叫、不改；形狀以合併後的 lib/review.sh 為準 | 動它要先 ESCALATE |

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-metrics | AC1–AC3、AC6 的 `--all` 實跑輸出：`dk-metrics` 單一任務與 `--all`、四個新夾具與 README 的人手算數字、`41_metrics.bats`。先 `grep -rhoE` 掃 `.dkbo/tasks/*/process.md` 的真實寫法核對契約式子，再寫紅測試、再實作 | L | 41 全過；shellcheck 零警告；report 的「## 測試」有紅綠，附 `--all` 輸出 | 預設 |
| 1 | 實作 | backend-guard | AC4：`dk-guard` 拒絕時追加 guard.log，失敗一律吞掉。先寫紅測試再實作 | M | 40 全過；shellcheck 零警告；report 的「## 測試」有紅綠 | |
| 1 | 實作 | backend-docs | AC5：三份 README、run SKILL 第 17 行、CHANGELOG Unreleased、`25_docs_policy`。名稱、欄位與式子照「共用契約」表逐字抄；等另兩位的 `[DONE]` 都到了，在 worktree 跑完整 `tests/run.sh`，把 CHANGELOG 的測試條數填成實跑值再送 `[DONE]` | M | 04/21/25 全過；全套實跑綠（紅了對擁有者送 `[BUG]` 並回報 leader）；CHANGELOG 測試條數等於實跑值 | |
| 2 | 實作 | backend-metrics | 修復（人在關卡③定）：`--all` 總表的 `波審查輪`、`Important` 欄與彙總「波審查 Important 總數」改成只算逐波、不含整枝評議（`wave_sum`）；`41_metrics.bats` 補一條斷言：flowgap 夾具在 `--all` 那一列的 `波審查輪` 是 6（不是 7）、`Important` 等於單一任務表逐波 Important 之和；隨行為改的既有期望值照改。先寫紅測試再改 | M | 41 全過；shellcheck 零警告；report「## 測試」有紅綠 | 預設 |
| 2 | 實作 | backend-docs | 波 2 讓測試多一條：只把 `CHANGELOG.md` 的「測試：N bats（+M）」改成在 worktree 實跑 `tests/run.sh` 的值，其他字不動 | M | 全套實跑綠；CHANGELOG 測試條數等於實跑值 | |
