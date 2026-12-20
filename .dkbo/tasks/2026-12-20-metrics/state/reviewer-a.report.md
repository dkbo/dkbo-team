# reviewer-a 報告（波 2：修復波，--all 只算逐波）

## 做了什麼
- 讀 `waves/2.diff`（2 檔，base 02167fa，全在未 commit 工作樹）、brief 波次表第 2 列與 AC3（人在關卡③定的口徑）、backend-metrics 波 2 report。
- 快照比對：`git diff -U10 02167fa -- .dkbo/bin/dk-metrics tests/unit/41_metrics.bats` 與差異包的 diff 段逐行相同（只差檔尾一個空行）。
- 查 `W_rounds`／`W_imp`／`wave_sum`／`g_imp` 全部呼叫點：只有 `--all` 的總表列（`.dkbo/bin/dk-metrics:248`、`:258`）與彙總累加（`:263`、`:290`）用到；單一任務表的「整枝評議」列另印 `S_tvc`／`S_timp`（`:192`），不受影響。
- 用 `git archive 02167fa` 解到 scratchpad、只換上新的 `41_metrics.bats` 自行取紅；再以舊／新兩版 `dk-metrics --all` 跑同一份 flowgap 夾具對照數字。

## 規格合規
- ✅ 波 2 完成條件「`--all` 總表的 `波審查輪`、`Important` 欄與彙總『波審查 Important 總數』只算逐波」：`wave_sum` 起算值 `W_rounds=0`、拿掉 `W_imp=$S_timp`（`.dkbo/bin/dk-metrics:135`），三處讀數一起改口徑。實測 flowgap：舊碼 `7 | 3`、彙總 `3`；新碼 `6 | 1`、彙總 `1`，與單一任務表逐波列（4 波共 6 輪、首條 Important 1）相等。
- ✅ 波 2 完成條件「41 補一條斷言：flowgap 在 `--all` 那一列 `波審查輪` 是 6、`Important` 等於逐波 Important 之和」：`tests/unit/41_metrics.bats:242-254`；第 18、19 欄的取法（`awk -F' [|] '`，首欄帶前導 `| `）對得上契約的欄序（專案 1 … 波審查輪 18、Important 19）。
- ✅ 「隨行為改的既有期望值照改」：沒有需要改的——`grep` 過 `tests/unit/*.bats`，沒有其他斷言讀總表這兩欄或彙總 Important 總數；既有 17 條無一刪改或放寬。
- ✅ AC3 其餘部分（欄位逐字、跨目錄、exit 1、唯讀）未動，對應測試照舊全過。
- ✅ 全域約束：只改所有權內兩檔；`lib/**` 零改動；無 bash 4 語法；無 `! cmd`；shellcheck 零警告。
- ✅ AC6（本波部分）：41 全 18 過；dev report 有紅綠；我在 base 碼上自取紅，紅在同一行（`:251`），與 dev 報告一致。
- 文件：`.dkbo/README.md:68-74`、CHANGELOG 的 feat(metrics) 都沒寫總表這兩欄的口徑，原本就沒說「含整枝評議」，改口徑後與 brief「名詞」的波審查輪數定義一致，不需跟著改（文件不在本波所有權內）。

## Important
（無）

## Minor
**判定**：本波是逐波審查（不 triage 累積的 Minor）；以下兩條都可以留著，不必在 merge 前修。

1. `tests/unit/41_metrics.bats:253`：`[[ "$(section 彙總)" == *…總數：$per_imp* ]] || [[ "$output" == *…* ]]`——那一行本來就在 `## 彙總` 節內，`||` 後半是多餘的退路；且子字串沒錨行尾，`總數：1` 也會配到 `總數：12`。目前 M1 只放 flowgap 一個任務，實際等於 `1`，不影響判讀。
2. `tests/unit/41_metrics.bats:246`、`:252`：`Important` 的期望值取自單一任務表的加總，不是寫死的數字；兩邊若一起壞同一個方向就抓不到。flowgap 波 1 的 `1` 在 `:67` 寫死、波 2–4 的 Important 沒有寫死，風險很低。dev 自己在 report 也註明 Important 兩行沒有單獨取紅（我在 base 碼上實測：舊碼這一欄是 3、新碼 1，斷言確實分得開）。

## 測試
只讀審查，沒有改碼；跑的都是讀取或暫存目錄內的指令：
- `tests/run.sh tests/unit/41_metrics.bats tests/unit/35_test_hygiene.bats tests/unit/37_shellcheck.bats`：`1..26`，26 ok、0 not ok（37 實跑，`shellcheck` 存在）。
- `shellcheck .dkbo/bin/dk-metrics`：零警告。
- 取紅：`git archive 02167fa` 解到 scratchpad、換上新的 41 → `not ok 14 … line 251 … print $18 }')" = 6 ]' failed`，其餘 17 條 ok。
- 對照：同一份 flowgap 夾具，`DK_ROOT=<暫存>/.dkbo <base 版>/dk-metrics --all` 得 `波審查輪 7、Important 3、總數 3`；worktree 版得 `6、1、1`。
- 快照比對：工作樹 diff 與 `waves/2.diff` 相同。
- 沒跑完整 `tests/run.sh`（reviewer 不必；dev 報告完整套件 1001 全綠，wave-close 會再跑一次）。

## 自我審查
- 只看了本波兩處改動與其呼叫點；波 1 的整體判讀見下方附錄，本波沒動那些部分。
- bash 3.2 相容是讀碼判斷（改動只是兩個賦值，無新語法）。

## 疑慮
- 波 1 Minor 1 已由人裁定並在本波修掉；process 21:38 那條「park Minor 1、記 BACKLOG」若真的寫進了 BACKLOG，結案時該刪掉那一條（領導的事，不在本波檔案內）。

---
# 附：波 1 報告（原樣保留）
# reviewer-a 報告（波 1；單波，本審查同時是整枝評議）

## 做了什麼
- 讀 `waves/1.diff`（15 檔，base 7df2272，含未 commit 工作樹）、完整 brief、三位 dev 的 report。
- 確認快照與目前工作樹一致：`dk-metrics`、`41_metrics.bats` 從差異包抽出與檔案逐位元組相同；`dk-guard`、`40_guard.bats`、`CHANGELOG.md`、`.dkbo/README.md` 的 `git diff -U10 7df2272` 與差異包相同。
- 逐條全域約束與 AC 檢查程式、測試、文件；用主樹真實 process.md 核對式子（`grep` 全部 `blocked|limit|timeout|idle|watch died|review … verdict|[UNDELIVERED]` 的真實寫法），並在 scratchpad 造邊界資料實跑。

## 規格合規
- ✅ AC1 單一任務：引數規則與 `dk-timeline` 同一段碼（`.dkbo/bin/dk-metrics:302-308`）；五節標題逐字、依序（`:166`、`:179`、`:187`、`:196`、`:207`）；九種事件＋送不到＋guard＋三大類（`:167-177`）；guard.log 不存在印 `—（無紀錄）`，存在印行數並逐樣式列次數（`:172-176`）；計畫審查直接印 `dk_brief_rounds` 每列與走勢（`:179-185`），沒有 `brief-review` 行只印 `—`；波審查每波六欄＋整枝評議一列＋修復波一行（`:187-194`）；結案節（`:196-205`）；時間節原樣附 `dk-timeline`、失敗印一行摘要（`:207-209`）。`41_metrics.bats:46-95` 斷言 highfix／flowgap／tasktab／autofinish 的全部指定數字，夾具 README 表有人手算數。
- ✅ AC2 錨定與壞資料：五種自由文字／形狀不符行不計、self-cleared 1、herdr-degraded 1（`41_metrics.bats:97-119`）；verdict 切段與 skipped（`:121-140`）；修復波與 auto-declined（`:142-174`）；缺 process.md、非 UTF-8、空行（`:176-186`）；計畫審查 round＋報告 heredoc、`1 4 p1`／`2 0 p1`、走勢逐字、`--all` 兩欄、無 brief-review 印 `—`（`:188-217`）。
- ✅ AC3 `--all`：先本專案再依序引數目錄；引數全部先驗、不存在或沒 `tasks/` 在印表頭前 `dk_die` 點名（`dk-metrics:222-226`）；24 欄逐字（`:231`，測試 `41_metrics.bats:210` 逐字比對）；專案欄＝上一層 basename；時長欄取 `dk-timeline` 的任務／計畫列（`:251-254`）；彙總各項齊全（`:270-292`）。測試涵蓋兩目錄列數、limit 相加、兩個 basename、exit 1 無表頭、`find -newer` 唯讀（`41_metrics.bats:230-263`）。
- ✅ AC4 guard 紀錄點：只在 `guard_line` 拒絕後、印 stderr 前呼叫 `_log_deny`（`.dkbo/hooks/dk-guard:401-404`（`_log_deny` 在 `:402`））；空、非目錄、不可寫一律不寫，`date` 失敗與追加失敗都吞掉（`:47-53`）；放行路徑完全不經過。40_guard 補的九條涵蓋 brief 列的每一條（含 `mkdir guard.log` 失敗與 root 下 skip 的唯讀目錄），既有 26 條照舊全過。
- ✅ AC5 文件：兩份頂層 README 的指令表在 `dk-timeline` 下一列（`25_docs_policy` 用行號斷言）；`.dkbo/README.md` 段落涵蓋兩種用法、九種事件與三大類、兩個近似定義、guard.log（誰寫／形狀／只有升級後才有、舊任務印無紀錄）、送不到被結構性誤送墊高、brloop 舊制、跨專案與公開前自己看過；run SKILL 第 17 行改寫、未加行（04_docs 過）；CHANGELOG Unreleased 有 feat(metrics)（依據不含任務或下游專案名）、升級（metrics）、測試行 973→1000（+27＝41 的 17＋40 的 9＋25 的 1，我逐檔數 `@test` 得 1000）。
- ✅ AC6：本機實跑 41／40／25／04／21／35／37 全綠（37 實跑非 skip）；三位 dev 的 report 都有紅綠；backend-metrics 附 `--all` 全文並註明 finish／auto-declined 現況與「不要求相等」。
- ✅ 全域約束：無 bash 4 語法（`printf -v`、`+=`、`<<<`、`[[ =~ ]]` 皆 3.x 可用）、無 `date -d/-r`、`lib/**` 零改動（`git diff 7df2272 --stat -- .dkbo/lib` 為空）、只讀不叫 herdr、新增檔只有 brief 允許的那幾個、所有權內改檔、夾具 `cmp` 等於來源且不含下游專案名、測試日期都是過去日期、沒有 `! cmd`。

## Important
（無）

## Minor
**整枝評議的判定**（本任務單波，`review task skipped: 單波`，這一輪即整枝評議；brief 的「本任務累積的 Minor」為空，以下只判本輪新提的）：全部可以留著，沒有必須在 merge 前修掉的；第 1 條建議領導至少在 README 補一句。

1. `--all` 的「波審查輪」「Important」兩欄與彙總的「波審查 Important 總數」把整枝評議也加進去（`.dkbo/bin/dk-metrics:135-140`），單一任務表卻把整枝評議分開列。brief「名詞」定義的波審查輪數是逐波 verdict 條數，總表欄位契約又沒有整枝評議欄，這是 dev 自己選的一邊；實例：flowgap 單任務逐波 6 輪，總表印 7（Important 1 vs 3）。`.dkbo/README.md` 沒寫，讀數字的人會對不上。要嘛 README 補一句「總表的波審查輪／Important 含整枝評議」，要嘛改成只算逐波——選哪邊由領導裁定。
2. `41_metrics.bats:97-118` 的錨定測試沒斷言「逾時熔斷 0」與「大類：額度 0」：`timeout backend-docs 照預期：…` 這一行若被誤計成逾時熔斷，現有斷言抓不到（`| 額度 | 0 |` 只是 limit 那列）。
3. guard.log 的「guard 擋下」用 `grep -c .` 計所有非空行，逐樣式列表卻濾掉少於 3 欄的行（`.dkbo/bin/dk-metrics:113-114`）；壞行時兩者加總不一致。guard 自己寫的行一定 ≥3 欄，實務上碰不到。
4. `DK_KIND_LOADED=1`（`.dkbo/bin/dk-metrics:13`）依賴 `lib/review.sh:7` 的內部守門變數名，review.sh 改名後會改去 source `$DK_ROOT/lib/kinds.sh`——功能不壞（本專案一定有），只是隱性耦合；註解已寫明原因。
5. `timeline()` 用 `2>&1`（`.dkbo/bin/dk-metrics:152`）：`dk-timeline` 成功但印了警告時，警告會混進「## 時間」節。實測非 UTF-8 資料沒有觸發，只是留意。
6. 錯誤訊息是英文（`.dkbo/bin/dk-metrics:18`、`:223`、`:226`），與 `dk-timeline` 一致，但 brief 說面向使用者的文案用繁中；既有腳本也中英混用，不修亦可。
7. backend-guard report 寫「hooks/ 不在 37 的檔案集合內，另外手跑」，與事實不符：`tests/unit/37_shellcheck.bats:11` 已含 `.dkbo/hooks/dk-guard`。只是報告敘述，碼沒問題。

## 測試
只讀審查，沒有改碼；跑的都是讀取／暫存目錄內的指令：
- `tests/run.sh tests/unit/{41_metrics,40_guard,25_docs_policy,04_docs,21_version,35_test_hygiene,37_shellcheck}.bats`：17／35／28／10／6／5／3 全 ok、0 not ok；37 實跑（`/usr/bin/shellcheck` 存在），非 skip。
- 逐檔數 `^@test`：總數 1000，等於 CHANGELOG 填的值。
- `DK_ROOT=<主樹>/.dkbo .dkbo/bin/dk-metrics --all`：rc=0、stderr 空、45 行；數字與 backend-metrics report 附的一致（多了本任務與 parallel 兩列是時間差）。
- scratchpad 造兩個任務實跑：verdict 帶 `\377` 與 `IMPORTANT`／雙空白（得 1＋2、1＋3）、`auto-declined` 在 merged 之後又 in-tree、guard.log 只有壞行——皆 rc=0，結果符合定義。
- 快照比對：`dk-metrics`、`41_metrics.bats` 與差異包抽出內容相同；四個追蹤檔的 `git diff -U10` 與差異包相同。

## 自我審查
- 沒在 bash 3.2 實機跑（本機沒有 3.2），bash 3 相容性是讀碼判斷。
- `## 測試` 裡的 1000 條沒有自己跑全套（brief 規定只在送 DONE 前跑一次全套，reviewer 不必；backend-docs 已實跑 1000 ok）。

## 疑慮
- Minor 1 是解讀分歧，不是錯；若領導認為 brief「名詞」的定義在總表也該照字面，就是一個要改的點（改 `wave_sum` 兩行＋測試期望）。
