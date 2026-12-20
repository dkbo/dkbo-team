# brloop 計畫審查 — reviewer-p3（第 3 輪，整份重讀）

依據：request.md、brief.md（含 p1、p2 採納後的改寫）。先獨立寫完四段，最後才讀 `state/reviewer-p1.report.md`、`state/reviewer-p2.report.md` 核對前兩輪必改的修法。另外對照了這些（都只讀）：現行 `dk-task-new --gate1`（L14–40）、`lib/review.sh` 的 `dk_review_aliases`、`dk-brief-review:28`、`templates/brief-reviewer-plan.md`、`05_task_new:149–195` 的既有 gate1 測試、`20_review:114`、`28_brief_review:122`、autofinish 的 process.md 與四份報告的結論行。

## 需求覆蓋
逐條對照 request 的「領導的提案」第一版與修正版，以及「寫 brief 時要知道的事」：
- 要改才觸發、可以開工直接過 → 名詞「收斂」＋AC2(b) ✅
- 整份 brief 重讀 → AC4(c)（先寫完四段再讀舊報告）✅
- 同一位續看還是新派，要裁定並記 ruling → 目標「不做：同一位續看」＋ruling 00:10 ✅
- 只有領導改 brief、不做雜湊 → 目標「不做」✅
- 某一輪必改為 0 才通過、上限 4 輪 → AC2(b)、AC3、AC4(a) ✅
- 領導不能提前喊停，`--gate1` 機械擋 → AC2，加上「0 只能來自報告」✅。我走了五種繞法：刪報告、只寫 skipped、關 pane 後寫 skipped、verdict 寫 ok、新一輪報告有必改卻寫 skipped。照名詞一節的定義都會被 (a) 或 (b) 擋下 ✅
- 到上限停下來給人看走勢，由人決定 → 走勢 ✅；**「由人決定」的選項被 brief 收窄了，見必改 1** ❌
- 以 autofinish 合併後為基準、等合併後才 run、行數上限、public、不升版、只派 claude、本任務手動跑迴圈 → 全域約束與 ruling ✅

**必改 1 — 到上限時人只能「照現狀開工」或「放棄」，「再審一輪」被機械擋死（AC4(a)、AC5、目標「不做」）。**
request 修正版只寫「到上限仍有必改 → 停下來給人看每輪的必改數走勢，由人決定」，沒有限定人能選什麼。brief 在 AC5 只列兩個選項（`--over-cap` 開工、`--abandon`），AC4(a) 又規定 4 個以上有效輪還沒收斂時，`dk-brief-review` 一律 `dk_die`，而且沒有任何旗標能解開。可是唯一一筆實跑資料剛好就停在這裡：autofinish 的 process.md 記著「四輪必改數 4→4→3→2，已到上限 4 輪仍未歸零；**第 4 輪的修改未經複看**，交人決定」。人最自然的回答是「再派一位看第 4 輪的修改」，照 brief 做不到，只剩兩條路：接受沒人看過的修改開工，或整個放棄。這正好又回到 request 一開頭說的「領導改完的內容沒有人再看過」。目標寫的「不做：第 5 輪以後的**自動**處理」也沒蓋到這種情況，因為人親口要求的那一輪不是自動的。
可驗證的改寫，擇一並記 ruling：
（A）人可以要求多開一輪：`dk-brief-review --over-cap "<人的原話>"` 只在 4 個以上有效輪還沒收斂時接受，記 `brief-review over-cap: <原話>`（沿用唯一的新行種）再派人；那一輪收斂就照常過 `--gate1`，沒收斂又回到上限。28 補「上限時帶 `--over-cap` → 派得出去、有 over-cap 行」，以及「不帶 → 照舊拒派」。
（B）明定上限是硬上限：ruling 寫「上限之後人只能選開工或放棄，不能再開一輪，理由是…」，AC5 與 `.dkbo/README.md` 要寫明這一點，關卡①時把這兩個選項明白告訴人。
兩種我都能接受。不能接受的是現在這樣：沒裁定，就用機械方式把第三個選項拿掉。

## 驗收標準可驗證性
- AC1–AC3 的測試清單具體可判。名詞一節的定義，我拿 autofinish 實際用的累積寫法驗過：verdict 行逐條是 `p1: … / p2: … / p3: …`，spawned 名單只增不減，結果正確分成 4 輪（4→4→3→2）。我也拿 `05_task_new:155–187` 四條既有的 gate1 測試逐條走過新定義：都沒有報告、verdict 都是 `ok`／`skipped`，所以零有效輪，等於收斂，逐別名閘的結果也跟現在一樣。AC2 寫的「既有 gate1 測試全部照舊通過」做得到 ✅
- AC5、AC6 靠 25_docs_policy 的關鍵字斷言加上人讀，可以接受。AC7 可判。

**必改 2 — AC4(b) 自相矛盾，而且繼承下來的訊息會叫領導去寫一條新規則下沒用的 skipped（AC4(b)、AC6）。**
池用完時的訊息是 `dk_review_aliases` 內部 `dk_die` 印的，目前寫的是「只能記 dk-process "brief-review skipped: <理由>" 收掉這一輪」，而且 `20_review:114`（不在任何人的可改欄）把「只留 skipped 的出路」這句釘住了。AC4(b) 同時要求兩件事：「`dk_review_aliases` 的既有行為與參數不變」，以及「池用完時的訊息多一句」。照字面兩者做不到並存，dev 只能猜：加一個參數（違反第一句）、在 dk-brief-review 先自己檢查池、或者把訊息攔下來改寫。更嚴重的是，就算加了那一句，計畫審查的這條訊息還是會叫領導「記 skipped 收掉這一輪」。照 AC2(b)，只要有一個有效輪還沒收斂，skipped 就過不了關卡①；AC6 也要文件寫「不要寫 skipped 想過關」。工具自己的訊息和文件互相打架。
還有一條死路：全熔斷或 prompt-failed 的輪不算有效輪，但會吃掉別名。這種輪多了，池可能在湊滿 4 個有效輪之前就用完。這時 `--gate1` 擋（沒收斂、又不到 4 輪，`--over-cap` 不收），`dk-brief-review` 也死（池空），等額度回來也沒用，只剩 `--abandon`。
可驗證的改寫：AC4(b) 改成「dk-brief-review 在呼叫 `dk_review_aliases` 之前先自己算剩下幾個別名，不夠就用自己的訊息 `dk_die`：寫明改用 `--kinds` 少派幾個 kind；已有一輪沒收斂時，寫 skipped 過不了關卡①，池用完只能 `--abandon`（或照必改 1 的裁定交給人決定）；不得出現『skipped 收掉這一輪』。`dk_review_aliases` 一個字都不改（`20_review:114` 守著它）」。28 那條「池到 p12、第 13 位才死」再加一個斷言：輸出含 `--kinds`、不含 `收掉這一輪`（用 refute_grep）。`.dkbo/README.md` 也要補上「池用完」這條出路。

## 檔案所有權
- 兩人的可改欄沒有重疊。AC1–AC4 要動的檔都在 backend-loop 手上，AC5–AC6 的檔與 04/21/25 都在 backend-docs 手上 ✅
- 被改檔牽動、又不在可改欄的測試：`20_review:114` 斷言 `dk_review_aliases` 的訊息，AC4(b) 的寫法可能逼 dev 去動它，見必改 2，照我的改寫就碰不到。13、30、36 走的都是 skipped 路徑，ruling 00:10 與 p2 已經驗過 ✅
- `dk-timeline` 與 `dk-resume`、`dk-leader` 都不認得 `brief-review` 開頭的行（我 grep 過，只有 dk-task-new、dk-review、dk-brief-review、review.sh、README、plan SKILL 會解析），新增的 over-cap 行不會影響它們。AC4 要求的「timeline 只讀驗證」大概不會出事 ✅
- 獨佔資源 `—` 合理 ✅
- 本段無必改。

## 波次切法
- 同一波兩人：backend-docs 照契約表寫文件，只有 CHANGELOG 的測試條數要等 backend-loop 的 `[DONE]`，全域約束末條與完成條件都寫了。順序合理 ✅
- 共用契約有擁有者。採納必改 1(A) 的話，契約表要補 `dk-brief-review --over-cap`；採納必改 2，契約表要補「計畫審查池用完的訊息與出路」，因為 backend-docs 要把這兩件事寫進 `.dkbo/README.md`。
- 本段無必改。

## Minor
1. **AC6 的 CHANGELOG 依據已經過時**：brief 寫的是「另一次三輪必改 4 → 4 → 3」，autofinish 的 process.md 現在已經是四輪 4 → 4 → 3 → 2、到上限交人決定。request 也說「結果見 process.md」。建議改成實際數據，這筆也正好是「到上限」那條路徑的依據。
2. AC4(c)「第 1 輪切片逐字相同、新佔位符代入空字串」：佔位符如果單獨佔一行，代入空字串後會多一行空行，就不是逐字相同了。建議寫明佔位符要貼在既有行尾，或者第 1 輪連同那一行一起刪掉，並由 28 用 `cmp` 比對舊範本的產物。
3. `--over-cap "<原話>"` 要擋換行（必要時也擋 `$`、反引號），否則會把 process.md 的一行切成兩行，`dk-timeline`、人讀都會錯位。比照 `dk-task-new` 對 display name 的檢查。
4. 逐別名閘與 verdict 回退值用的都是子字串比對 `<別名>:`。後補 verdict 的自由文字裡如果寫了「（同 p1: 的意見）」，也會被當成交代了 p1。可接受，但建議錨定在 `verdict ` 或 ` / ` 之後。
5. 一輪的必改數是各 reviewer 的總和。兩位抓到同一件事會算兩次，走勢可能看起來比實際嚴重。不影響收斂判定（只看是不是 0），但 `.dkbo/README.md` 講走勢時可以提一句。
6. AC2(a) 的 die 訊息建議列出未結束那一輪裡哪些別名還沒有報告、哪些已經有結論，領導才知道該補 verdict 還是補 skipped。

## 前兩輪修法核對（四段寫完後才讀 p1、p2 報告）
- p1 必改 1（晚到者併進 brief 就過）→ AC5 已點名改寫、25 有斷言 ✅，沒有引出新問題。
- p1 必改 2（空輪、後補 verdict）→「沒有新別名的 verdict 不開新輪」。我拿 autofinish 的累積寫法實測沒問題 ✅。逐別名閘改成從該輪結束行起算，舊寫法也照樣過 ✅
- p1 必改 3（未結束的一輪沒有 skipped）→ AC2(a) ✅。p1 這個修法之後又在 AC4(a) 加了「全員有結論時拒派」，兩邊互相一致 ✅
- p1 必改 4（結論前綴比對）→ autofinish 四份報告的結論行都是裸字 `要改 N 處`，比對沒問題 ✅
- p2 必改 1（回退值只認 `要改 N`）→ 副作用：第 1 輪 reviewer 沒交報告、verdict 寫 `可以開工`，等於零有效輪而放行。這跟直接寫 skipped 一樣，是 brief 明說沿用的既有洞，AC6 也要求文件註明。不算新問題 ✅
- p2 必改 2（over-cap 寫入時機、閘的順序）→ AC2/AC3 已寫死，也有測試 ✅
- p1 Minor 3 的修法（池用完時加一句提示）就是本輪必改 2 的來源：它和 AC4(b) 自己寫的「`dk_review_aliases` 不變」衝突，也沒處理到繼承下來的 skipped 建議。

## 結論
要改 2 處
