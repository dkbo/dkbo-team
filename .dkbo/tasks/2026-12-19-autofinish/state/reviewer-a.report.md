# reviewer-a 報告（波 1）
## 複看（2026-12-20T11:40 差異包）結論：Important 0
- Important 1 已修：`.dkbo/skills/run/SKILL.md:40`、`:55` 都改成「在 brief 該條 AC 行尾加上 `【未達成】`」，全檔 58 行；`25_docs_policy.bats:207` 加了 `refute_grep -F 'park 成未達成'`。AC7 改判 ✅。
- Minor 1 已修：`verdict_all_ok`（`dk-task-close`）去掉 `ok` 之後若又出現 `<別名>:` 就判不是 ok。實測 `a: ok, b: important 2`、`a: ok；b: important 2`、`a: ok b: important 1` 都 FAIL；`a: ok / b: ok`、`a: ok（複看 Important 0）`、`a: ok — 無 Important` 仍 PASS。有新測試。
- Minor 2 已修：未知參數 `dk_die`（`dk-task-close:201`），測試用 `--atuo` 驗證不合併、不寫 task-close。
- Minor 4 已修：`dk-task-close:11` 在 `dk_task_env` 之前先 `unset DK_FINISH`，有新測試（.task.env 沒有這個鍵、環境帶 merge → 退回「結案方式是等人」）。
- Minor 6 已修：`CHANGELOG.md` 升級條補上「尚未實跑」。測試條數改成 916（+55 的分項與 diff 新增的 55 條 @test 逐檔相符；`grep -h '^@test' tests/unit/*.bats | wc -l` = 916）。
- Minor 7 已修：`12_task_close.bats:531` 改比對 `6 --auto 退回等人`；`:582` 改成延遲 8 s、返回門檻 5 s、`wait_stub` 最多等 15 s，負載再高也不會誤紅，也仍證明背景關 tab 不會卡住呼叫端（代價是這條測試要跑約 8 s）。
- Minor 3、5：領導裁定不修、記 BACKLOG（process.md 11:26 的兩條 ruling），我同意，兩條都是退回的方向或只是維護成本。
- 新 Minor 8（修 Minor 1 帶出來的，可以留著，併進 Minor 3 那條 BACKLOG）：附註裡有 ASCII 冒號，乾淨的 verdict 也會被退回。實測 `a: ok (複看 Important 0，README.md:109 已修)`、`a: ok — …；10:21 補記` 現在都判 FAIL，因為 `md:`、`10:` 被當成第二個別名。兩種寫法在既有任務的 process.md 裡都真的出現過。退回是安全方向，但會讓自動合併白白失效。建議之後在 run SKILL 跑一波第 4 步註明「verdict 附註不要寫 `/` 與 `file:line`」，或把別名限制成 reviewer 別名的形狀（`^[a-z][0-9]*:`）。`.dkbo/bin/dk-task-close` 的 `verdict_all_ok`（`again` 正規式）。
- 複驗：`bats` 12／05／13／16／25／04／21／15／28／35／37 共 11 個檔，1..270，全部 ok（shellcheck 實跑）；worktree 的 `git status` 仍只有那 16 個檔，所有權沒變。

---
（以下是第一輪報告原文，保留備查）
審的是 waves/1.diff（2026-12-20T11:17 快照，base 30df031，16 檔、未 commit 的工作樹）。本任務只有一波，這次審查（L、effort high）照 run SKILL 即整枝評議。

## 規格合規
- ✅ AC1 brief 標頭：`templates/brief.md:4` 新增那一行，原文一字不差；`dk-brief-check:22-27` 只看第一個 `## ` 之前的標頭，取值規則（到三個連續空白或行尾、去頭尾空白）照寫；非法值 FAIL 並列出三個合法值；沒有這一行不 FAIL 也不 WARN。`16_brief_check` 新增一條，涵蓋三個合法值（有無尾註）、兩種非法值、舊 brief。
- ✅ AC2 關卡①凍結：`dk-task-new:39-57` 在既有三道閘之後才讀；非法值在記 `gate1 approved` 之前 `dk_die`；`dk_env_set DK_FINISH` → `gate1 approved`（原行不變）→ 緊接 `finish <值>`；凍結理由寫在註解。`05_task_new` 4 條（含「下一行就是 finish」與 `gate1 approved` 只出現一次）、`13_leader` 1 條（`--run` 不洗掉 `DK_FINISH`）都在。
- ✅ AC3 十個條件：`dk-task-close:79-153`。逐條比對：① `DK_FINISH` 空值也不成立；② in-tree／多 repo 立即退回、不往下判；③ 每個 `wave-open N` 取最後一條 `review N verdict`，逐段判 ok；④ 最後一條 `review task(…)? verdict|skipped:`，只認 `修復波`，`單波` 要恰好一個波號才算；⑤ 任一條 `review-drift` 就不成立；⑥ wave-open 與 wave-close 波號取聯集，缺行、`failed`（含 `failed (…, forced)`）、`skipped (no DK_TEST_CMD)` 都不成立；⑦ 只看 `## 驗收標準` 段的 `- [ ] AC`／`- [x] AC` 行加 `【未達成】`；⑧ `rev-list DK_BASE..HEAD`，排除 `.dkbo/tasks` 與 `.dkbo/decisions.md`，legacy 或沒有 DK_BASE 不成立；⑨ 在預檢裡判，exit 5 優先；⑩ 最後一條 `commit <sha> wave N` 與任務分支 HEAD 前綴相等，沒有這種行時 `DK_BASE..分支` 要是 0。全部錨定 `^[^ ]+ <token>`，不成立的全部列出。已核對 dk-wave-close 真正寫出的行格式（`commit $sha wave N`（short=7）、`wave-close N tests ok|failed|skipped (no DK_TEST_CMD)`、`review-drift N:`），都對得上。`ruling: [自主]` 不是條件。
- ✅ AC4 退回動作：`auto_decline`（`dk-task-close:154-162`）不合併、不 cleanup、不刪分支；記 `auto-declined:`（行首不是 task-close）；只有 ⑨ 時另記 `merge-conflict … repos:`；帶 `--auto` 不會走到 exit 3；report 第 2 行 ⚠ 行可取代；發通知（失敗不擋）；commit 記憶；stdout；exit 6。檔頭退出碼註解加了 6。`--auto --abandon`（兩種順序）會 `dk_die`。brief 列的測試清單逐條都有（共 43 條）。
- ✅ AC5 摘要行：`set_summary_line`（`dk-task-close:61-68`）在 merged 與 in-tree 兩條成功路徑都會呼叫；N＝含 ` ruling: [自主]` 的行數，M＝`## 未完成 / 遺留` 段 `- ` 開頭的行數（範本的指引行以 `（` 開頭，不算進去）；已有的會被取代；沒有 `結果：` 行就不動；`--abandon` 不寫。範本 `templates/report.md:3` 有佔位行。
- ✅ AC6 收尾：成功後發「已自動合併」通知；`merge-close` 且 tab 非空時，在最後一次 commit 記憶之前記 `task tab close scheduled`，stdout 印完後背景跑 setsid／nohup，三條串流都導到 /dev/null；這種情況不印 finish_note。exit 4／5 不關 tab、不發通知。要求的四類測試都在，2 秒那條實測整條 2.4 s（dk-task-close 本身約 0.4 s）。
- ❌ AC7 run SKILL：主體都做了，逐字核過——不停車句、結案第 2／3 步、跑一波第 4 步加的半句、降級不得自己記 ok verdict、`單波`／`修復波` 不得改字、exit 1 手動補 commit 會被退回、領導不得改 `DK_FINISH`、熔斷器的 `【未達成】`，全檔 58 行。**缺**的是 AC7 括號裡那句「故障段同一種說法一併改」：故障段還有兩處寫「park 成未達成」、沒提標記，見 Important 1。
- ✅ AC8 plan SKILL 第 7 步：三個選項、預設等人、自主裁定是事後複核、乾淨跑完的五個條件都寫了，要求先寫進 brief 標頭再跑 `--gate1`；全檔 20 行；`25_docs_policy` 有反向斷言 `四種硬條件`。
- ✅ AC9 說明文件：`.dkbo/README.md:76` 的要點逐條都有（三個值、凍結、十個條件、刻意從嚴、多數任務仍會停在關卡③、摘要行、退出碼 6、`git revert -m 1`、領導不得改、人改 `.task.env`）；兩份頂層 README 各同步兩處；CHANGELOG 有 feat(finish)、test、升級三條，測試條數 913（+52 分項與 diff 的新增 @test 數逐檔相符，`grep -h '^@test' tests/unit/*.bats | wc -l` = 913）。小缺漏：「尚未實跑驗證」寫在 feat 那條，不在升級那條（Minor 6）。
- ✅ AC10：受影響的 10 個測試檔我自己重跑，261 條全綠，`37_shellcheck` 是實跑（/usr/bin/shellcheck 有裝），不是 skip；三位 dev 的 report 都有紅綠紀錄，backend-docs 記錄全套 913/913。
- 全域約束：沒有 bash 4 語法（用到的 `local -a`、`read -a`、`[[ =~ ]]` 都是 3.2 就有的）；沒有 `date -d`／`-r`；沒有新增 settings 鍵、bin、skill、測試檔；`.task.env` 只多 `DK_FINISH`，`templates/task.env` 沒動；VERSION 與 `VER=` 沒動；`gate1 approved` 行沒變；測試日期都是過去的 2026-09-19；新增文字沒有下游專案名；16 個檔都落在各自擁有者的可改欄內。report 都沒宣稱「本波已用到」。

## Important
1. **故障段「park 成未達成」沒改成 `【未達成】` 標記（AC7 括號那句沒做到）**：`.dkbo/skills/run/SKILL.md:40`（`[BLOCKED]` 那條：「照「熔斷器」把它負責的驗收項 park 成未達成」）與 `.dkbo/skills/run/SKILL.md:55`（同一 bug 修兩次那條：「或把那一條 park 成未達成」）跟 base 版逐字相同。AC7 明文要求「故障段同一種說法一併改」，這兩句就是故障段裡「把驗收項標成未達成」的同一種說法。問題出在方向：⑦ 只認 AC 行的 `【未達成】` 字串，領導照這兩句 park，只寫 ruling 和遺留段、沒在 AC 行加標記，`--auto` 就不知道有驗收項沒做到，可能直接合併。這正是本任務「寧可太保守」要擋的那種誤合併。修法：兩處就地改寫成「在 brief 該條 AC 行尾加上 `【未達成】`」（或「照熔斷器加 `【未達成】`」），不加行，仍 ≤60。可以順手在 `25_docs_policy` 的 AC7 測試加一條 `refute_grep -F 'park 成未達成'`。（擁有者：backend-docs）

## Minor
累積 Minor：本任務先前沒有累積的 Minor（切片「本任務累積的 Minor」段是空的），沒有要判的。以下是本次新提的，第 1、2 條建議 merge 前修（都是誤合併方向、改動小），其餘可以留著或記 BACKLOG。

1. **【建議 merge 前修】verdict 用 `/` 以外的分隔時，`important` 會被當成 ok**：`.dkbo/bin/dk-task-close:86-97`。實測 `a: ok, b: important 2`、`a: ok；b: important 2` 都判 PASS，因為整段只切 `/`，第一段 `ok` 後面接非英數字就算過。寫法符合 AC3 的定義，但只要領導沒照 ` / ` 寫，就會往合併方向錯。建議：一段裡 `ok` 之後再出現 `<別名>:`（如 `[a-z][a-z0-9]*:`）就判不是 ok。
2. **【建議 merge 前修】未知參數照舊被默默吞掉**：`.dkbo/bin/dk-task-close:193`（`*) shift;;`）。領導把 `--auto` 打錯成 `--atuo`，就是不帶 `--auto` 的普通合併，十個條件一條都不檢查。舊碼也忽略未知參數，但現在多了一個「打錯字就繞過閘」的旗標，建議未知參數直接 `dk_die`。
3. verdict 附註裡出現 `/`，乾淨的任務也會被退回：`.dkbo/bin/dk-task-close:87-91`。實測 `a: ok (複看：Important 0，全套 772/772)` 判 FAIL（這是現有任務 process.md 裡真的出現過的寫法，三條帶 `/` 的 verdict 裡就有它）。退回是安全方向，但會讓自動合併白白失效。建議 run SKILL 跑一波第 4 步補一句「verdict 的附註不要用 `/`」，或比對時只在 ` / `（前後有空白）切段。
4. 對沒有 `DK_FINISH` 鍵的舊任務，環境變數可以繞過凍結：`.dkbo/bin/dk-task-close:106` 讀的是 `${DK_FINISH:-}`。`dk_task_env` 只會覆寫 `.task.env` 裡有的鍵，所以 gate1 之前就建好的任務，`DK_FINISH=merge dk-task-close --auto` 會被當成 merge。新任務 gate1 一定會寫這個鍵，不受影響。要堵的話，在 `dk_task_env` 之前先 `unset DK_FINISH`。
5. 結案方式的取值邏輯在兩處各寫一份：`.dkbo/bin/dk-task-new:44-47` 與 `.dkbo/bin/dk-brief-check:22-23`（註解已寫明要一起改）。`lib/` 不在本波任何人的可改欄，記 BACKLOG：之後收進 `lib/brief.sh`。
6. CHANGELOG 的「升級（結案方式）」那條沒寫「`--auto` 尚未實跑驗證」：`CHANGELOG.md:18`。AC9 把它列為升級提醒的內容之一，現在只出現在 feat 那條（同一節，資訊沒丟）。
7. 測試可以再收緊：`tests/unit/12_task_close.bats:531` 只 grep 檔頭有沒有 `6 `，任何含「6 」的字都會過，建議比對 `6 --auto 退回`；`tests/unit/12_task_close.bats:582` 用整數 `SECONDS` 斷言 `< 2`，dk-task-close 平常約 0.4 s，但我連跑三次，有一次同檔另一條測試突然慢了約 1.4 s，機器負載高時這條有機會偶發失敗。

## 測試
複看：上方「複看」段最後一條（11 檔、270 條全綠）。第一輪：
不適用取紅：reviewer 不改碼。實跑複驗：
```
$ tests/lib/bats-core/bin/bats tests/unit/{12_task_close,05_task_new,13_leader,16_brief_check,25_docs_policy,04_docs,15_brief_lib,28_brief_review,35_test_hygiene,37_shellcheck}.bats
1..261，全部 ok、無 not ok（shellcheck 有裝，37 實跑）
$ bats --timing -f AC6 tests/unit/12_task_close.bats   ×3
5 條全 ok；「DK_TAB_CLOSE_DELAY=2」那條 2.39–2.49 s；有一次「不帶 --auto」那條 2.0 s（平常 0.65 s）
$ grep -h '^@test' tests/unit/*.bats | wc -l   → 913（與 CHANGELOG 相符）
```
另外把 `verdict_all_ok` 抽到 scratchpad 單獨跑，用 7 種 verdict 寫法驗證 Minor 1、3。過程沒有寫入 worktree：bats 直接呼叫、沒跑 run.sh 的 chmod，跑完 `git status` 仍只有那 16 個檔。
