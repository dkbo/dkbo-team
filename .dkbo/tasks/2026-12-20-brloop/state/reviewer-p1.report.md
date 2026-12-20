# brloop 計畫審查 — reviewer-p1

依據：request.md、brief.md；另對照了現行 `dk-task-new --gate1`（L14–39）、`lib/review.sh` 的 `dk_review_prev`／`dk_review_aliases`、`skills/plan/SKILL.md`（20 行）、autofinish 四份 reviewer 報告與其 process.md（實跑資料：verdict 每輪累積重寫 `p1: … / p2: … / p3: …`，報告結論行皆為裸字 `要改 N 處`）。

## 需求覆蓋
逐條對照 request「領導的提案」兩版與「寫 brief 時要知道的事」：
- 觸發條件「要改才觸發、可以開工直接過」→ AC2 收斂判定 ✅
- 看什麼「整份 brief 重讀」→ AC4(c) 切片 ✅
- 誰複看（同一位 vs 新派，request 要求裁定並記 ruling）→ 目標「不做：同一位續看」＋ process ruling 00:10 ✅
- 停止條件「某一輪必改為 0」、上限 4 輪、到上限給人看走勢由人決定 → AC2(b)、AC3、AC4(a)、AC5 ✅
- 領導不能提前喊停、`--gate1` 機械擋 → AC2；verdict 蓋不掉報告（名詞「必改數」）✅
- reviewer 不改 brief、不做雜湊 → 目標「不做」✅
- 與 autofinish 同批檔、等合併後才 run → 全域約束末兩條、ruling ✅（目前 master 30df031 尚無 autofinish，關卡①要告訴人，brief 已寫）
- 行數上限、public、不升版、計畫審查只派 claude、本任務手動跑迴圈 → 全域約束與 ruling ✅

**漏接 1（必改 1）**：request 的核心是「領導改完的內容沒有人再看過」與「領導就是想提前喊停」。現行 plan SKILL 第 6 步後半有一條與之直接衝突的流程：「達 `DK_REVIEW_MIN` 且意見已採納就往下走關卡①，不等晚到的 reviewer……人拍板前它回來了，就把採納的修改併進 brief、告訴人改了什麼，再補一行交代它的 verdict」再跑 `--gate1`。迴圈上線後，晚到者只要報告有必改，那一輪就沒收斂、`--gate1` 會擋（人正在等的時候）；照舊文寫的「併進 brief 就過」正好是「改完沒人再看」。AC5 只說「第 5、6 步改寫成迴圈」和「收斂之後只准併 Minor」，沒點名這一段，而 25 行上限的壓力下 dev 很可能原樣保留它。
改寫建議：AC5 加一句「第 6 步『不等晚到的 reviewer』一段改寫為：晚到者算在它被派的那一輪；它的報告必改不為 0 就是那一輪沒收斂，要改 brief 再開一輪，不得只併進 brief 補 verdict 就過」，`25_docs_policy` 那條順便斷言 plan SKILL 不再含「併進 brief、告訴人改了什麼」。

## 驗收標準可驗證性
- AC1–AC4 的測試清單都具體、可判，好。以下三處定義有洞，dev 只能猜，猜法不同測試仍會綠：

**必改 2 — 「空輪」與後補 verdict 行沒有定義（名詞「輪」、AC1、AC2 逐別名閘）。**「每一條 verdict 行結束一輪」加上「該輪 reviewer＝spawned 名單差集」，在兩個既有且常見的寫法下會產出**沒有任何別名的輪**：(1) plan SKILL 第 6 步的「晚到者回來後再補一行 verdict」；(2) 領導改寫／更正同一輪的 verdict（autofinish 的 verdict 每輪都把舊別名重抄一遍，領導很自然會補一行更正）。brief 沒說：
  - 空輪算不算一輪、佔不佔輪號（照「有效輪」定義它不是有效輪，但 AC2 的「該輪」、AC2(a) 的「第 N 輪」用哪個輪號沒寫）；
  - AC2 改後的逐別名閘「只要求最後一條 verdict 交代該輪的別名」——最後一條 verdict 結束的是空輪時，該輪別名是空集合，閘直接放行。結果：第 1 輪派 p1、p2，verdict 只寫 `p1: 可以開工`（漏 p2）被擋，領導再補一行同樣內容就過了，p2 永遠沒交代——這是現行閘擋得住、新閘擋不住的**退步**；
  - 「沒有結論時改看該輪 verdict 行」：晚到者 p2 屬第 1 輪，但交代它的是後補的第 2 條 verdict，第 1 條根本沒提 p2，這時算 0、算略過、還是沒定義？（現在的文字只列了 `要改 N`／`skipped`／其他→0，「沒被提到」不在其中，落到「其他→0」就是領導漏寫即放行。）
  可驗證改寫：名詞補「沒有新別名的 verdict 行不開新輪（併入前一輪，不佔輪號）；某別名的 verdict 回退值取**它所屬那一輪的 verdict 行起、最後一條提到 `<別名>:` 的 verdict 行**；都沒提到 → 視同沒交代」，逐別名閘改成「最後一個非空輪的每位別名，在該輪 verdict 行起的某條 verdict 有交代」。28 補「後補 verdict 行不增加輪數」、05 補「漏交代 p2 後再補一行不含 p2 的 verdict → 仍擋」。

**必改 3 — AC2(a) 少一個分支。** 未結束的一輪只寫了兩種：有人報告有結論 → 擋；全無結論且其後有 `skipped:` → 放行到 (b)。**全無結論、也沒有 skipped 行**（派了第 N 輪、reviewer 沒寫報告就被關掉或還在跑，領導既沒記 verdict 也沒記 skipped）怎麼辦沒寫；照 (b) 去判最後一個有效輪，若前一輪碰巧收斂（例如收斂後又為了必改級修改開一輪）就會放行一輪根本沒審完的審查。改寫：「(a) 最後一條 verdict（或 skipped）之後出現的別名非空時：其後沒有 `brief-review skipped:` 行 → 一律 `dk_die`『第 N 輪還沒裁定』；有 skipped 行但其中有人報告有結論 → 仍 die」，05 補一條「派了新一輪、無報告、無 verdict 無 skipped → 擋」。（pane 閘只擋 pane 還開著的情況，關掉後就靠這一道。）

**必改 4 — 報告結論行的比對寬鬆度沒定義（名詞「必改數」）。** 「那一行兩種都不是 → 沒有結論 → 改看 verdict」：範本 `templates/brief-reviewer-plan.md` 的說明是「一行，只能是 \`可以開工\` 或 \`要改 N 處\`」，reviewer 照抄反引號（`` `要改 2 處` ``）、或寫成「要改 2 處（見上）」「要改 2 處。」都很可能；若比對是整行全等，這些報告就被判成「沒有結論」，必改數改由**領導寫的 verdict** 決定——正好是 ruling 00:10 說要堵的「讓領導自己報數」。dev 選整行全等或前綴比對，兩種都能讓 AC1 的測試綠。改寫：「去掉前後空白與成對反引號後，以 `^(可以開工|要改 *[0-9]+ *處)` 前綴比對，其後文字忽略」，28 補「`` `要改 2 處` `` 與『要改 2 處（見上）』都算 2、verdict 寫 ok 蓋不掉」。另外範本也可順手改成「這一行只寫這幾個字，不加反引號或附註」（範本歸 backend-loop，但 AC4 規定第 1 輪切片逐字不變——要改就得在 AC4 明講例外，不改就靠寬鬆比對）。

其餘 AC：
- AC5、AC6 的文件斷言靠 25_docs_policy 關鍵字與人讀，可接受。AC6「第 35 行附近」能判（目前 README.md:35、README.en.md:35 就是那句）。
- AC7 可判。

## 檔案所有權
- 兩人可改欄無重疊；AC1–AC4 動的檔（review.sh、dk-brief-review、dk-task-new、brief-reviewer-plan.md、05、28）都在 backend-loop；AC5–AC6 的檔與 04/21/25 都在 backend-docs。✅
- 引用被改檔的其他測試：我 grep 了 `--gate1`／`brief-review verdict|skipped` 與別名池——13_leader（6 處）、30_isolation 都走 `brief-review skipped:` 且沒有任何 spawned 行 → 零有效輪 → 收斂，新閘不影響；28:122「到 p6 為止」在 backend-loop 手上，AC4 已說改期望值；04_docs:41 只要求 plan SKILL 含 `dk-brief-check`／`dk-task-new`／`--gate1`。與 ruling 00:10 的結論一致。✅
- `.dkbo/bin/dk-review` 也 source review.sh（波審查），AC1 新增函式不改既有函式即無影響；建議在 backend-loop 切片提醒「不改 `dk_review_prev`／`dk_review_aliases` 的既有行為」（Minor）。
- 獨佔資源：兩人都只跑 bats，`—` 合理。

## 波次切法
- 同一波兩人，backend-docs 依共用契約表寫文件、只有 CHANGELOG 測試條數要等 backend-loop 的 `[DONE]`，已在全域約束末條與完成條件寫明，順序合理。✅
- 共用契約「收斂迴圈的對外行為」有擁有者 backend-loop。若接受必改 2／3／4，契約表的形狀欄要同步補（空輪規則、結論比對規則），否則 backend-docs 在 `.dkbo/README.md` 寫的「輪的算法」會跟實作對不上。
- 本段無必改。

## Minor
1. 一個有效輪都沒有時視為收斂：第 1 輪前直接記 `brief-review skipped:` 仍可完全不審就過——這是既有行為、brief 也明說沿用，但它和「領導不能提前喊停」的精神有落差。建議至少在 CHANGELOG／`.dkbo/README.md` 註明「skipped 只在零有效輪時放行；一旦有一輪要改，skipped 蓋不掉」，讓人知道洞在哪。
2. AC4(a) 只在「4 有效輪且沒收斂」時拒派；收斂後又開第 5 輪（AC5 允許「動到必改等級要再開一輪」）是允許的，屆時第 5 輪若要改，`--over-cap` 條件「4 個以上」成立——行為合理但沒有測試，也沒寫進 `.dkbo/README.md`；建議補一句。
3. 別名池 p1–p12 是「4 輪 × 3 kind」，但同輪補派也耗別名；多次撞額度補派可能第 3、4 輪就把池用完。池用完的 `dk_die` 訊息建議提示「改用 `--kinds` 少派幾個 kind」。
4. AC4(c)「第 N 輪複看」的 N：同一輪內補派時應沿用同一個 N、「前幾輪報告」不含同輪其他人的報告——寫明一句可免 dev 猜。
5. `--over-cap "<原話>"` 是領導代填的，閘無法驗證人真的說了；可接受（關卡①本來就要人點頭），但 AC5 可要求領導在關卡①訊息裡把那句原話給人看過再記。
6. README.md:86／README.en.md:86 表格「派 1 到 3 位 reviewer」可改成「每輪派 1 到 3 位」，AC6 可順手納入。
7. `dk-timeline` 不認得新行 `brief-review over-cap:`；不顯示無害，但若 timeline 有「未知行」處理要確認不會報錯（屬 backend-loop 只讀範圍，dev 驗一下即可）。

## 結論
要改 4 處
