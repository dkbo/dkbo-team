# brloop 計畫審查 — reviewer-p4（第 4 輪，整份重讀）

依據：request.md、brief.md（含 p1–p3 採納後的改寫）、process.md 的 ruling。先獨立寫完四段，最後才讀 `state/reviewer-p3.report.md` 核對上一輪的修法。另外只讀查證：`dk-brief-review:28`（池是寫死的字串 `"p1 p2 p3 p4 p5 p6"` 傳給 `dk_review_aliases`）、`settings.env` 的 `DK_REVIEW_KINDS`（說明寫「1 至 3 個」）、`dk-task-new:32,37` 的別名抽取、引用 README 的測試檔、`dk-timeline`（不認 `brief-review` 行）、autofinish process.md 的四條 verdict 行。

## 需求覆蓋
- 要改才觸發、可以開工直接過 → 名詞「收斂」＋AC2(b) ✅
- 整份 brief 重讀 → AC4(c)「整份 request 與 brief 從頭讀、四段照常寫完之後，再讀前幾輪的報告」✅
- 同一位續看或新派要裁定記 ruling → 目標「不做：同一位續看」＋ruling 00:10 ✅
- 只有領導改 brief、不做雜湊 → 目標「不做」✅
- 某一輪必改為 0 才通過、上限 4 輪 → AC2(b)、AC3 ✅
- 到上限停下來給人看走勢、由人決定 → 走勢定義、AC2(b) 上限訊息、AC3、AC4(a) 三個選項、AC5 ✅（但「再審一輪」這個選項在常見設定下派不出去，見「驗收標準可驗證性」必改 1）
- 領導不能提前喊停、`--gate1` 機械擋 → AC2＋「0 只能來自報告」。我另走了三種繞法：只寫 skipped、關 pane 前沒報告就寫 `pN: skipped`、報告格式走樣後 verdict 寫 `可以開工`——都只會讓那一輪變無效輪，最後一個有效輪仍是有必改的那輪，照樣被 (b) 擋 ✅
- 寫 brief 要知道的事（autofinish 基準、gate1 行不變、SKILL ≤25、dkbo 改自己的例外、public、不升版、grep 計數斷言、只派 claude、手動跑迴圈）→ 全域約束與 ruling 都接住 ✅

本段無必改。

## 驗收標準可驗證性
AC1–AC3 的測試清單具體、可判；名詞一節我拿 autofinish 的累積寫法（4 條 verdict、`p1: … / p2: …`）與本任務自己的逐輪寫法（`verdict p2: …`、`verdict p3: …`）各走一次，都切成正確的輪。AC5、AC6 靠 25 的關鍵字＋人讀，可接受；AC7 可判。

**必改 1 — 別名池 p1–p12 是在「人可以加開一輪」之前定的尺寸，加開那一輪在 3 個 kind 時一定派不出去，池用完的出路也只剩空頭的「交人決定」（AC4(a)、AC4(b)、共用契約「計畫審查別名池 p1–p12」）。**
池的理由寫的是「4 輪 × 3 個 kind」，正好用滿。p3 必改 1 採納 (A) 之後，人到上限可以 `dk-brief-review --over-cap` 再審一輪，但：
- `DK_REVIEW_KINDS` 設 3 個 kind（settings.env 註明允許 1–3 個、README 寫「派 1 到 3 位」）時，4 輪剛好用完 p1–p12；人說「再審一輪」→ `dk-brief-review --over-cap` 記下 over-cap 行，接著 AC4(b) 的池檢查就 `dk_die`。訊息叫人「改用 `--kinds` 少派」，可是剩 0 個，少派也沒用；剩下的「交人決定」，人剛剛就是在做決定。AC4(a) 的 die 訊息列給人的三個選項裡，有一個做不到。
- 同一輪的補派、全熔斷或 prompt-failed 的無效輪都會吃別名（p3 已點出）。2 個 kind 時，只要中途有一次補派或一個無效輪，就可能在湊滿 4 個有效輪之前用完池。這時 `--gate1` 擋（沒收斂），`--over-cap` 也不收（不到 4 輪），只剩 `--abandon`。AC4(b) 寫的「或交人決定」沒有任何機械出口可以接。
- AC4 的測試「4 輪未收斂時帶 `--over-cap "再審一輪"` → 派得出去」用 1 個 kind 就會綠，所以這個洞測試抓不到。

可驗證的改寫，擇一記 ruling：
（A，建議）把計畫審查的池放大到加開幾輪也用不完，例如 p1–p30。`dk-brief-review:28` 本來就是傳一串字串給 `dk_review_aliases`，函式不用動。28 那條改成「池用到 p30、第 31 位才死」（期望值隨行為改，語意仍是「池用完就死」），再補一條：3 個 kind 跑滿 4 輪未收斂時，`--over-cap` 仍派得出去。AC4(b) 的訊息刪掉「或交人決定」，或改成實際做得到的出路。契約表「p1–p12」同步改。
（B）保留 p1–p12，但讓池用完也成為人可以 `--gate1 --over-cap` 的條件（「4 個以上有效輪未收斂，或池已用完且未收斂」）。AC3、AC4(a)、契約、AC5、AC6 都要跟著改；改動面比 (A) 大。
兩個做法的成本差很多，所以我建議 (A)；要選 (B) 也可以，但現在這樣不行：AC4(a) 給人的選項有一個，在某些設定下機械上做不到。

## 檔案所有權
- 兩人的可改欄沒有重疊；AC1–AC4 要動的檔（review.sh、dk-brief-review、dk-task-new、範本、05、28）全在 backend-loop 手上；AC5–AC6 的檔與 04/21/25 全在 backend-docs 手上 ✅
- 引用 README 的測試檔有 09、11、12、14、23、24、32、38，都不在可改欄。我 grep 過：它們斷言的是 chore 名稱、安裝指令、`.dkbo/README.md` 連結等，沒有碰到「派 2 到 3 個 kind」那句或指令表那一列 ✅
- `roles/reviewer.md` 有提到計畫審查，但只講職責，不必改；第 N 輪的指示由切片帶 ✅
- `dk-timeline` 不認任何 `brief-review` 開頭的行，新增的 over-cap 行不會讓它出錯（AC4 要的只讀驗證做得到）✅
- 獨佔資源 `—` 合理 ✅
- 本段無必改。

## 波次切法
- 同一波：backend-docs 照契約表寫文件，只有 CHANGELOG 的測試條數要等 backend-loop 的 `[DONE]`，全域約束最後一條與完成條件都寫了 ✅
- 共用契約有擁有者、消費者、變更流程；p3 兩條必改要補的（`dk-brief-review --over-cap`、池用完的訊息）都已進契約表 ✅。必改 1 若採 (A)，契約表的「p1–p12」要一起改；backend-docs 也要在 `.dkbo/README.md` 照新池寫「池用完的出路」。
- 本段無必改。

## Minor
1. **over-cap 行不能被 `--gate1` 當成人的放行**：AC4 只測「加開的第 5 輪 `可以開工` → `--gate1` 過」，沒有反向測試「第 5 輪又 `要改`，process 已有 `dk-brief-review` 寫的 over-cap 行，`--gate1` **不帶** `--over-cap` → 擋（上限訊息）」。實作很容易寫成「process 有 over-cap 行就放行」。建議 05 補這一條。
2. **兩位數別名第一次出現**：池到 p10 以上之後，`p1` 會是 `p10`–`p12` 的前綴。報告路徑、`<別名>:` 錨定、pane 名比對都要整詞比對（如 `reviewer-p1` 後面不能接數字）。建議 AC1 或 AC2 寫明這點，28 用一個含 p1 與 p1x 的情境守住，例如第 1 輪 p1、後面某輪 p10。現有 `dk-task-new:32` 的 `sort -u` 會把 p10 排在 p2 之前；只當集合用沒問題，但實作若用這個順序對「派的先後」，就會錯。
3. AC1 規定「`dk-task-new` 與 `dk-brief-review` 都用它，不各寫一份解析」，但 AC1 的函式只印**有效輪**。AC2(a)、AC4(a) 要的「未結束的一輪」與逐別名閘要的「最後一輪（含無效輪）」都要另外取。建議明寫：這些也放進 `review.sh` 的共用函式（可以多個），兩支 bin 都不自己 grep spawned／verdict 行。否則「不各寫一份解析」很難判過或不過。
4. 「沒有審查結果」那道既有閘和「最後一條決定」的判斷，最好寫明 `brief-review over-cap:` 不算「決定」行。`dk-brief-review --over-cap` 會在 spawned 行之前寫 over-cap 行；實作若把它當成決定，(a) 的「最後一條 spawned 之後有沒有 skipped」不受影響，但第一道閘可能被它誤放。
5. `brief-review skipped:` 在一次都沒派過的任務上照樣放行。這是既有出路，brief 也寫明沿用，可以接受；但 `.dkbo/README.md` 講「領導不能提前喊停」時，可以順帶寫一句：「一開始就寫 skipped 等於整個不審，要在關卡①告訴人」。不然人會以為迴圈閘把這條也擋住了。

## 前幾輪修法核對（四段寫完後才讀 p3 報告；p1、p2 的修法由 p3 已核對，我只抽查）
- p3 必改 1（到上限人只剩開工／放棄）→ 採 (A)，`dk-brief-review --over-cap`。修法本身正確，有測試，契約、AC5、AC6 都同步了 ✅。**但它引出本輪必改 1**：池的尺寸還是加開之前的 4×3，3 個 kind 時加開那一輪派不出去。
- p3 必改 2（池用完訊息與 `dk_review_aliases` 打架）→ AC4(b) 改成事前自算、函式一字不改、訊息不含「收掉這一輪」，28 有斷言 ✅。我查過 `dk-brief-review:28`，池確實是字串參數，事前自算做得到。殘留問題是訊息裡的「或交人決定」沒有機械出口，併在本輪必改 1。
- p3 Minor 1（CHANGELOG 依據 4→4→3→2）→ 我對照了 autofinish process.md 的四條 verdict 行，加總後確實是 4→4→3→2 ✅
- p3 Minor 2（佔位符貼行尾＋`cmp`）✅；Minor 3（原話擋換行與特殊字元）✅；Minor 4（錨定 `verdict `／` / `）✅，兩位數別名的整詞問題見本輪 Minor 2；Minor 5（走勢重複計數寫進 README）✅；Minor 6（die 訊息分列）✅

## 測試
計畫審查，沒有程式可跑。只跑了唯讀查證：`grep` 了 dk-brief-review、review.sh、dk-task-new、dk-timeline、settings.env、tests/unit/*.bats（README 引用），也讀了 autofinish 的 process.md。沒有寫入任何東西。

## 結論
要改 1 處
