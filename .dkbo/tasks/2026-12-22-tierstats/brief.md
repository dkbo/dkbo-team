# 檔位首次通過率統計
來源：人的口頭需求   需求原文：request.md
分支：dk/tierstats   worktree：（/dkbo-run 交棒時建立）
結案方式：自動合併   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）

## 目標（≤3 行）
看得出「哪個 kind／檔位／模型／effort 做的工作，第一次交付就過審的比例」：①`dk-spawn` 記下實際模型；②返工記到人、分四種來源（領導用 `dk-process` 記，qa 直接送 dev 的 `[BUG]` 由 `dk-msg` 自動記）；③`dk-metrics` 單一任務列每席、`--all` 出彙總表。
不做：改任何角色的 S／M／L 對應、自動調檔位；刪或合併角色、搬 sdd-go-leo 的程式碼；算 token 或金額；回頭補舊任務的紀錄；push、打 tag、升版。

## 全域約束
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

## 名詞（本 brief 全文照這個意思用）
- **席次**：一位 group=dev 的成員在一波裡算一席，鍵是（波號, 成員 state 名）；同一鍵不管派幾次（resume、關掉重派、prompt-failed 後重派）都是一席。不含 reviewer、qa、雜務；不含 pm（`roles/pm.md` 是 group=dev，所以有模型行也要按名字濾：成員名是 `pm` 或以 `pm-` 開頭）；不含該波型態為 `待命` 的成員（用該任務 `brief.md` 的波次表判，`lib/brief.sh` 的 `dk_brief_wave_standby`；brief 不在或讀不到就當沒有待命）。模型行波號是 `-` 的不成席。被排除者的 `rework` 行歸入「對不上席次的返工行」
- **接手席**：`--handoff` 派的那位，以（波號, 成員）另列一席、標「接手」，不進首次通過率的分子與分母；同一鍵 handoff 多次仍只列一個接手席，模型取最後一條 `handoff` 模型行
- **已結波**：process 有 `wave-close <N> tests … <K> agents closed` 行（`--force` 關的也算）；只有 `wave-close <N> tests failed (…)`、沒有 `agents closed` 結尾的不算
- **退回**：一條 `rework <N> <成員> important|qa|tests`。**沒通過**＝該席有任一條退回，或該鍵有 `handoff` 模型行。只有 `minor` 不算沒通過
- **待歸屬**：波 N 有以下任一情形，該波裡本身沒有「沒通過」的席次一律標待歸屬，不進分子也不進分母：(a) 任一條 `review <N> verdict` 的 Important 條數 > 0（沿用 `scan_awk` 的 `important()`），而該波一條 `rework <N> <成員或 none> important` 都沒有；(b) 有 `wave-close <N> tests failed` 開頭的行，而一條 `rework <N> <成員或 none> tests` 都沒有。用途是抓「領導漏記」，不讓整波漏記變成假的通過。已知限制：該波只要記了一條 important（或 tests）就解除，只漏記其中一位時抓不到
- **首次通過**：已結波、有模型行、不是沒通過、不是待歸屬、不是接手席
- **席次的模型**：該鍵非 `handoff` 的 `model` 行裡，取第一條退回（或第一條 `handoff` 模型行，先到為準）之前的最後一條；都沒有就取最後一條。整枝評議（`review task verdict`）的 Important 不算到任何一席。一律以 process 的寫入順序為準，不看時間；事後補記的返工行因此可能排到換過的模型或接手席，是已知限制

## 驗收標準
- [ ] AC1 （記實際模型）`dk-spawn` 在既有 `spawn …` 行**之後**緊接記一行 `model …`（形狀見共用契約「模型行」），model 與 effort 取傳給 `dk_kind_args` 的最終 spec：預設檔位、`--kind` 換 kind（取 `KIND_DEFAULT_TIERS`）、`--model`／`--effort` 單獨或同時覆寫、`--resume`、`--handoff` 都是實際值；波號取 `DK_WAVE`，沒有開著的波寫 `-`；group 取角色檔。所有角色都記（reviewer、qa 也記，統計時才濾）。`agent start` 失敗或更早就 die 的派工不記 `model` 行；第一則提示失敗（`prompt-failed`，pane 活著、領導會重送提示）照記。既有 `spawn …` 行一字不變、stdout 不變。`07_spawn` 補：上列每一種各一條，逐字比對整行（去掉時間欄）；`agent start` 失敗時沒有 `model` 行；`prompt-failed` 時兩行都在、順序是 spawn 在前
- [ ] AC2 （返工行）`dk-process "rework …"` 驗形狀（共用契約「返工行」）：開頭是 `rework` 加空白或 `rework:` 而形狀不合 → exit 2、stderr 印正確寫法、process.md 不多一行；`<成員>` 不是 `none` 且不在 brief 波次表該波（`dk_brief_wave_members`）→ exit 2 並列出該波成員；`none` 只准配 `important`、`tests`。領導帶任務前綴（`login-backend`）一樣擋下並提示去掉前綴。`dk-msg`：寄件者在 `.panes` 是 group=review、收件者（解析後）是 group=dev、型別 `BUG`、有開著的波、**送達後**，自動記 `rework <DK_WAVE> <收件成員> qa`；送不到不記；收件成員名是 `pm` 或 `pm-` 開頭的不記；dev→dev、領導→dev、`FIXED` 等其他型別不記。領導送 `[BUG]` 給 group=dev 的成員時，前景那一次在 stderr 多印一句提醒：`dk-msg: 這是退回的話記一行 dk-process "rework <波> <成員> important|minor|qa|tests"`（背景那一份不重印；不擋、不影響送出）。`36_process` 與 `06_msg` 補上列每一條，含「qa 送兩次 BUG 記兩行」與「dev→dev 的 BUG 不記」
- [ ] AC3 （單一任務）`dk-metrics [<任務>]` 在 `## 時間` 之後多一節 `## 席次`，照共用契約「席次表」：每席一列、依波號再依該波首次派工順序；一波兩人、只有一人有 `rework … important` → 只有那一人「沒通過」，另一人「通過」；四種來源各自成欄、數的是行數；只有 `minor` 的席次是「通過」；`resume` 不增列；`handoff` → 原席「沒通過」，另一列「接手」；未結波 → 「進行中」；待歸屬依名詞段 (a)(b)，`rework N none important`／`none tests` 能解除。表後印 `整枝評議 Important：<N>（不歸到席次）`（取各條 `review task verdict` 首條的條數，沿用現有 `S_timp`，沒有就 `—`），以及對不上席次的返工行數（`對不上席次的返工行：<N>`，0 就不印）。沒有任何席次印一行 `—`。`41_metrics` 補上列每一種，另加：同波一位實作、一位待命，待命者有 `rework N x qa` → 只有實作那一席，且「對不上席次的返工行：1」；有模型行的 `pm` 不成列；波號 `-` 的模型行不成列；任務沒有 brief.md → 照常印表、exit 0、stderr 是空的
- [ ] AC4 （彙總）`dk-metrics --all [<dkbo 目錄>…]` 在 `## 彙總` 的全部內容之後多一節 `## 首次通過率`，照共用契約「通過率表」：按 kind／檔位／模型／effort 分列、跨專案合計；通過率＝首次通過 ÷ 席次，席次＝已結波、有模型行、非接手、非待歸屬的席次；四捨五入到整數百分比；席次 0 印 `—`；席次 < 20（腳本內一個具名常數）在備註欄標 `樣本不足`，通過率照印。表後固定印一行：`各檔位派的工作難度不同，跨檔位不能直接比；要比模型，看同一檔位的不同模型`，再印 `整枝評議 Important 總數：<N>（不歸到席次）`
- [ ] AC5 （舊任務）沒有 `model` 行的席次由 `spawn <agent> (<kind> <檔位>)…` 行推得 kind 與檔位（取該鍵最後一條），模型與 effort 印 `未記錄`，在通過率表按 kind／檔位單獨成列：`--all` 只數已結波的席次；首次通過、通過率、只改 Minor、待歸屬四欄一律印 `—`，備註只印 `未記錄模型`（不足 20 也不加 `樣本不足`）；單一任務表的結果欄也印 `—`（未結波的也是）。`41_metrics` 補一條 heredoc：舊格式、一波已結一波未結 → `--all` 只數已結那一席。波號取該行之前最後一條 `wave-open <N> `；成員名＝agent 去掉 `<短名>-`（短名＝任務資料夾名去掉 `YYYY-MM-DD-`）；沒有 group 可查，所以成員名是 `reviewer`、`qa`、`pm` 或以 `reviewer-`、`qa-`、`pm-` 開頭的濾掉；該波有 `wave-open <N> base <sha> members …`／`wave-refresh <N> members …` 清單的，只收清單聯集裡的成員（別名打錯而立刻關掉的不算一席）。升級到一半的任務：同一任務裡有 `model` 行的席次照新規則，沒有的照本條；原席只有舊 `spawn` 行、之後才有 `handoff` 模型行的，原席印未記錄、接手席照模型行
- [ ] AC6 （夾具與真實紀錄）既有四份夾具（highfix、flowgap、tasktab、autofinish）都沒有 `model` 行：領導人手數的席次是 highfix claude L 1、claude M 1；flowgap claude L 1、claude M 3；tasktab claude M 7；autofinish claude L 1、claude M 2 —— 測試寫死這些數；其餘情境用 heredoc 造。`tests/unit/41_metrics.bats` 的「五節標題逐字、依序」期望值改成多一個 `## 席次`，其餘既有斷言不動；總表 24 欄的表頭斷言照過。唯讀測試涵蓋新節。`tests/fixtures/README.md` 的人手算數表補上這四份夾具的席次人數。backend-metrics 在 report 附本倉主樹 `dk-metrics --all` 的 `## 首次通過率` 節實跑輸出（預期全是「未記錄」）
- [ ] AC7 （其他讀 process.md 的腳本不誤認）`model`、`rework` 兩種新行不影響 `dk-resume`、`dk-timeline`、`dk-status`、`dk-watch`、`dk-wave-close`、`dk-task-close`、`dk-review-pack`、`lib/review.sh`：領導讀碼的結論是這些比對都錨定既有 token、不會誤認；backend-record 逐支複核並在 report 列出每支的比對式與結論，另在 `07_spawn` 補一條實測：process 同時有兩種新行時，`dk-watch` 的 `agent_kind` 所用樣式、`dk_ts_pick` 取 `wave-open`／`review … verdict`／`wave-close` 的結果與沒有新行時相同。發現會誤認就 `[ESCALATE]`，不改那些腳本
- [ ] AC8 （文件）`.dkbo/skills/run/SKILL.md`：第 2 步整段 `trial:` 規則刪掉，由新機制取代（不留兩套口徑），改成一句「實際模型由 `dk-spawn` 自動記；要不要改檔位看 `dk-metrics --all` 的 `## 首次通過率`，樣本不足不下結論」；第 4 步寫明把審查的 Important 轉給 dev、或決定留到下一波修時，對每位該負責的成員記 `dk-process "rework <波> <成員> important"`（不屬於任何成員的記 `none`），要求改 Minor 記 `minor`，領導替 qa 轉的記 `qa`；qa 直接送 dev 的由 dk-msg 自動記，領導不重記；「故障」的 wave-close 測試失敗那條寫明記 `tests`；結案寫 report 之前跑一次 `dk-metrics`，有「待歸屬」就補記。`.dkbo/PROTOCOL.md` 的 BUG 那列補半句：qa 送給 dev 的 `[BUG]` 會自動記成一次返工。`.dkbo/kinds/claude.sh` 註解裡三處 `trial:` 改指 `dk-metrics --all` 的首次通過率，`KIND_*` 的值一個都不改。`.dkbo/README.md` 的 dk-metrics 段：五節改六節，加席次、首次通過、待歸屬、接手、未記錄、樣本不足的定義、「跨檔位不能直接比」、「待歸屬大於 0 時先補記再看比率」，以及名詞段寫的兩個已知限制（只漏記一位抓不到、補記以寫入順序為準）；頂層 `README.md`／`README.en.md` 指令表 `dk-metrics` 那列各補半句。`.dkbo/status-schema.md` 若逐一列舉 `events[].kind` 就補上兩種新 kind，沒列舉就不動。`changes/2026-12-22-tierstats.md`：`feat(metrics)` 一條、`feat(spawn)` 一條、`docs(run)` 一條（`trial:` 退役）、`test:` 一條、`- 升級（首次通過率）：` 一條（升級前的任務一律「未記錄」；尚未實跑）、`- 測試：+<M>（…）` 一條填實跑值。新檔 `25_docs_tierstats.bats`：run SKILL 含 `待歸屬`、`首次通過率`、不含 `trial:`，「跑一波」第 4 步那一行含 `rework`、`important`、`minor`、`none`，「故障」段 wave-close 測試失敗那一行含 `rework` 與 `tests`；`claude.sh` 不含 `trial:`；`.dkbo/README.md` 含 `## 席次`、`待歸屬`、`未記錄`、`樣本不足`；兩份頂層 README 的 dk-metrics 列有新字樣；小檔條目用 `changes_text 2026-12-22-tierstats 'feat(spawn)'` 取；小檔還在時驗格式
- [ ] AC9 （記錄端接統計端）`25_docs_tierstats.bats` 加端到端測試（擁有者 backend-docs，等 backend-record、backend-metrics 兩則 `[DONE]` 後寫）：用假 herdr 的夾具任務，實際跑 `dk-spawn`（兩位 dev，其中一位帶 `--model`／`--effort`；一位 qa）、`dk-process "rework 1 <成員> important"`、qa 身分的 `dk-msg <另一位 dev> "[BUG] …"`，補上結波行後跑 `dk-metrics` 與 `dk-metrics --all`，斷言兩席的模型、effort、來源欄與結果；另跑一次 `--resume`（仍一席）與 `--handoff`（原席沒通過、多一列接手）。不得手寫 `model`／`rework` 行；對不上就 `[BUG]` 給該檔擁有者
- [ ] AC10 `tests/run.sh` 全綠（`37_shellcheck` 沒裝 shellcheck 會 skip，照實寫進 report）；每位 dev 的 report「## 測試」附自己 AC 的取紅紀錄（新測試對 base 的舊碼是紅的）。backend-docs 收尾前 `25_docs_tierstats.bats` 可能還紅，由 backend-docs 負責轉綠；另兩人的完整測試若只紅在這個檔，在 report 照實列出即可

## 檔案所有權
獨佔資源欄填同一波內不能共用的執行環境（`db`、`port:3000`、`docker`…），逗號分隔，沒有就留空或 `—`。worktree 隔離檔案，不隔離執行環境。
| 成員 | 可改 | 只讀 | 獨佔資源 |
|---|---|---|---|
| backend-record | .dkbo/bin/dk-spawn, .dkbo/bin/dk-msg, .dkbo/bin/dk-process, tests/unit/07_spawn.bats, tests/unit/06_msg.bats, tests/unit/36_process.bats | .dkbo/lib/**, .dkbo/bin/**, .dkbo/kinds/**, .dkbo/roles/**, tests/** | — |
| backend-metrics | .dkbo/bin/dk-metrics, tests/unit/41_metrics.bats, tests/fixtures/README.md | .dkbo/lib/**, .dkbo/bin/**, .dkbo/tasks/**, tests/** | — |
| backend-docs | .dkbo/skills/run/SKILL.md, .dkbo/PROTOCOL.md, .dkbo/README.md, .dkbo/status-schema.md, .dkbo/kinds/claude.sh, README.md, README.en.md, changes/2026-12-22-tierstats.md, tests/unit/25_docs_tierstats.bats | .dkbo/bin/**, .dkbo/lib/**, changes/**, tests/** | — |

## 共用契約
（一列一個契約。擁有者填一個成員短名；消費者填一個或多個、逗號分隔；沒有就填 —。任一方可寫 `<成員>@波<N>` 標出它在第幾波定稿或消費（那一波要有它的列）。完全沒有契約時只留表頭）
| 契約 | 擁有者 | 消費者 | 形狀／簽名 | 變更流程 |
|---|---|---|---|---|
| 模型行 | backend-record | backend-metrics, backend-docs | `<時間> model <波號或 -> <agent> <group> <kind> <檔位> <model>/<effort>`，只有 `--resume` 時行尾加 ` resume`，`--handoff` 時行尾加 ` handoff`（不再加 resume）；例 `model 1 login-backend dev claude M sonnet/high`、`model - login-reviewer-p1 review claude L opus/medium`；model 字元集 `[A-Za-z0-9._-]+` | 動它要先 ESCALATE |
| 返工行 | backend-record | backend-metrics, backend-docs | `<時間> rework <波號> <成員 state 名或 none> <來源>`，來源是 `important`、`minor`、`qa`、`tests` 四者之一，`none` 只配 `important`、`tests`；整行沒有其他文字；例 `rework 1 backend-docs important` | 動它要先 ESCALATE |
| 席次表 | backend-metrics | backend-docs | 節標題 `## 席次`；表頭 `波、成員、kind、檔位、模型、effort、Important、qa、測試紅、Minor、結果`（markdown 表，11 欄）；結果是 `通過`、`沒通過`、`待歸屬`、`接手`、`進行中`、`—`（未記錄模型）之一；判定先後：接手 → 未記錄 `—` → 進行中 → 沒通過 → 待歸屬 → 通過；有 handoff 時返工行按出現先後分給原席（handoff 行之前）與接手席（之後） | 動它要先 ESCALATE |
| 通過率表 | backend-metrics | backend-docs | 節標題 `## 首次通過率`；表頭 `kind、檔位、模型、effort、席次、首次通過、通過率、只改 Minor、待歸屬、備註`（markdown 表，10 欄）；「只改 Minor」＝首次通過裡有 `minor` 返工的席次數；列序：kind、檔位（S、M、L）、模型、effort，未記錄排在同 kind 同檔位的最後；沒有任何席次印一行 `—` | 動它要先 ESCALATE |

## 波次表
一列一位成員；同一波的列相鄰、波號從 1 連續。型態：`實作`、`驗收`，或 `待命`（只修 qa 回報的 BUG，不算進 dev 聚合）。審查欄只填在該波第一列：`預設`（用 settings.env 的 kind）、`skip: <理由>`（純文件波）、`kinds: <k1> [k2] [k3]`。
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend-record | 記模型行與返工行、提醒、複核其他讀 process 的腳本（AC1、AC2、AC7） | M | AC1、AC2、AC7 與 AC10 過 | 預設 |
| 1 | 實作 | backend-metrics | 席次表與通過率表（AC3、AC4、AC5、AC6） | L | AC3–AC6 與 AC10 過 | |
| 1 | 實作 | backend-docs | 文件、`trial:` 退役、小檔、文件斷言與端到端測試（AC8、AC9） | M | AC8、AC9 與 AC10 過 | |
