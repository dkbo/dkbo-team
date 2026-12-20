# metrics 計畫審查 — reviewer-p1（第 1 輪）

依據：request.md、brief.md（行號照 `cat -n brief.md`）。抽驗時唯讀看過真實 process.md／messages.log、`bin/dk-watch` 等寫紀錄行的程式、`hooks/dk-guard`、`dk-timeline` 的輸出、brloop brief，用來核對 brief 寫死的式子與夾具數字。

## 需求覆蓋
request「背景」的七組問題逐條對照：
- **一次跑到完**（`[BLOCKED]`、`block self-cleared`、`[LIMIT]`、`[TIMEOUT]`、`undelivered`、`watch died`、`herdr-degraded`）→ 名詞「中斷事件／三大類」＋共用契約「中斷事件」＋AC1／AC2 ✅。契約九種式子我拿 `bin/dk-watch:165,190,218,357,396,416,459`、`lib/herdr.sh:16`、`bin/dk-watch:77,93` 寫紀錄的地方逐一比過，形狀相符。「要能重現 6／28／47」改成「分類對得上，附實跑輸出」，這點已記 ruling（process 17:56 第 4 條），並寫明關卡①請人確認，可以接受。
- **noprompt 有沒有效**（guard 擋下、自解、仍推 BLOCKED）→ AC4 補紀錄點＋AC1 中斷節 ✅（範圍已記 ruling，關卡①請人確認）。
- **autofinish 該不該放寬**（auto-declined 各原因次數、選自動合併的有幾成真的合併）→ AC1 結案節、AC3 彙總 ✅。補充：我查過本倉 15 個任務都**還沒有任何** `finish`／`auto-declined:` 行，這部分只有 AC2 的 heredoc 驗得到，見 Minor 4。
- **計畫審查收斂得多快**（每任務幾輪、每輪必改數）→ 名目上有 AC1 `## 計畫審查`、AC3 彙總，但**沒有任何一條斷言**，見「可驗證性」第 2 條（必改）。
- **審查與修復**（每波輪數、Important、review-drift、測試紅、`ruling: [自主]`、修復波）→ AC1 波審查節／結案節、AC2 ✅。
- **時間**（重用 dk-timeline）→ 全域約束「不重寫時間表」、AC1 `## 時間`、AC3 時長欄 ✅。
- **跨任務彙總**→ AC3 ✅（明確給路徑、不自動探索，已記 ruling）。
- 「寫 brief 時要知道的事」：排隊（全域約束最後兩條＋ruling）✅；唯讀、錨定 ✅；dkbo 改自己的例外（brief.md:24–27）✅；public／不升版 ✅；計數斷言 grep（brief.md:15）✅——我另外 grep 過，沒有測試在數 README 指令表的列數或 `bin/*` 的檔數，只有 `37_shellcheck` 會自動掃到新檔，沒有漏。

## 驗收標準可驗證性
1. **（必改）AC1 highfix 的「送不到 1」沒有對應的夾具。** 送不到要讀 messages.log，但所有權表（brief.md:53）只新增 `tests/fixtures/flowgap-messages.log`，沒有 highfix 的 messages.log（`tests/fixtures/` 現在只有三份 process.md）。只靠 `highfix-process.md`，這個數字只能是 0 或 `—`，AC1 這句不可能過。兩種改法擇一：所有權表與 AC1 加 `tests/fixtures/highfix-messages.log`（從 `.dkbo/tasks/2026-09-19-highfix/messages.log` 原樣複製，我看過，不含下游專案名，確實有 1 條 `[UNDELIVERED]`）；或者把 highfix 的「送不到 1」從 AC1 拿掉。這一條同時屬於「檔案所有權」。
2. **（必改）計畫審查這一面沒有斷言，總表欄位的定義也沒寫。** AC1 `## 計畫審查`（brief.md:42）、AC3 彙總的「有效輪數分布」、總表的 `計畫審查輪`／`必改走勢` 欄（brief.md:63），`41_metrics` 都沒有任何一條斷言。這是 request 明列的第四組問題，照現在寫，dk-metrics 把這一節整個印錯，測試仍然全綠。另外 `計畫審查輪` 指的是全部輪數還是有效輪數，沒有寫；一條 `brief-review` 行都沒有的任務印 `—` 還是 `1`，也沒有寫（brloop 的舊制規則是「整份算第 1 輪」，但前提是至少有 spawned 行）。可驗證的改寫：AC2 加一個 heredoc 任務，寫 `brief-review round 1 p1`＋`state/reviewer-p1.report.md` 結論 `要改 4 處`，再寫 `brief-review round 2 p1`＋`state/reviewer-p1.r2.report.md` 結論 `可以開工`，斷言 `## 計畫審查` 有兩列 `1 4 p1`、`2 0 p1`，走勢行逐字是 `必改數走勢：第1輪 4 → 第2輪 0`，`--all` 那一列的 `計畫審查輪` 是 `2`；再加一個完全沒有 brief-review 行的任務，斷言該欄印 `—`。名詞節補一句「計畫審查輪＝brloop 函式印出的有效輪數」。
3. **（必改）AC1「波審查 verdict 共 N 條」可以有兩種讀法。** highfix 的 process 其實有 3 條 verdict 行（`review 1`、`review task`、`review 2`），flowgap 有 7 條（逐波 6 條＋`review task` 1 條）；brief 寫的 2／6 是**不含整枝評議**的數字。照字面算的 dev 會得到 3／7，然後以為 README 的人手數字錯了。改寫：「逐波 verdict 共 2 條（另有 `review task verdict` 1 條，列在整枝評議那一列）」，flowgap 同樣寫成「6＋1」。
- 其餘數字我逐一核過，都對：highfix limit 2、波 2 個；flowgap limit 2、`timeout wave 1 (60min)` 1、測試紅 1、`-> qa [UNDELIVERED]` 2、波 4 個；tasktab limit 1、`timeout … → kind … down` 2（含一條 `(quota?)`）、逾時 0、`wave-open` 去重後 4 個（多 repo 的 `wave-open N repo main …` 行要靠去重，名詞節「去重」已涵蓋）；autofinish 兩條同為 10:07 的 `watch died`、`ruling: [自主]` 5 條、波 1 審查 2 輪且 Important 1、process 第 18 行 ruling 裡的 `auto-declined` 不算。
- AC2、AC4、AC5 的每一句都能明確判定過或不過。

## 檔案所有權
- 三位成員的可改欄沒有重疊；每條 AC 要動的檔，除了上面第 1 條缺的 `highfix-messages.log` 以外，都有人擁有。
- `25_docs_policy`、`21_version`（CHANGELOG 測試條數）、`04_docs` 都在 backend-docs；`37_shellcheck` 用 glob 自動掃到，不用改；`03_kinds`／`14_install` 只引用 dk-guard 的路徑，ruling 已說明。我 grep 過，`install.sh` 只做 `chmod +x .dkbo/bin/*`，加新指令不必改它。
- 獨佔資源欄填 `—` 合理：三人都只跑 bats，不起服務。

## 波次切法
- 三位同在一波並行是合理的：guard.log 的形狀寫死在契約裡，backend-metrics 的測試自己造 guard.log，不必等 backend-guard；backend-docs 照契約逐字抄，只有最後的完整測試要等另外兩位，brief.md:29 已規定兩則 `[DONE]` 都要轉給它。
- 三個契約都有擁有者與消費者。唯一的外部依賴（brloop 的輪計算函式）沒有寫進契約表，只在全域約束指路要 dev 自己去 brloop 的 report 找名字，見 Minor 1。

## Minor
1. 開波前（brloop 合併之後、`dk-wave-open` 之前），建議領導把 brloop 的兩個函式名與輸出形狀（`<N> <必改數或 skip> <別名…>`、走勢字串）補成共用契約的一列：擁有者寫「brloop（外部，已合併）」，消費者寫 backend-metrics，然後 `--refresh` 切片。現在要靠 dev 去翻另一個任務的 report。
2. AC3「`dk-timeline` 的『任務』『計畫』兩列第 4 欄」：markdown 表以 `|` 切開時第一段是空字串，「第 4 欄」會被讀成 `結束` 或 `時長` 兩種。直接寫「`時長` 欄」。
3. AC4「`DK_TASK_DIR` 指向唯讀目錄」這條在 root 身分下跑會假紅，因為 root 寫得進唯讀目錄。建議測試在 `[ "$(id -u)" = 0 ]` 時 skip，或改用不存在的父目錄來造寫入失敗。
4. 本倉目前沒有任何任務有 `finish`／`auto-declined:` 行，`dk-metrics --all` 的實跑輸出（AC6）在結案這一面會全是 `—`／0。建議 report 註明這一點，免得領導拿它對照時誤讀成「沒有退回」。
5. 本倉的 `[UNDELIVERED]` 全是 dev 送 `-> qa`、而那一波根本沒有 qa 的情形，屬於結構性誤送，不是真的中斷。「送不到」這一欄會被它們墊高。建議在 `.dkbo/README.md` 的定義段加半句提醒（只是文件，不改計法）。
6. AC6「在本倉跑 `dk-metrics --all`」：worktree 裡的 `.dkbo/tasks/` 是 base commit 的追蹤版本，主樹另有未追蹤的進行中任務，兩邊跑出來的列數會不同。建議寫明讀哪一棵樹（例如 `DK_ROOT=<主樹>/.dkbo <worktree>/.dkbo/bin/dk-metrics --all`，只讀，不違反「`$DK_ROOT` 不當編輯路徑」）。

## 結論
要改 3 處

## 測試
計畫審查不跑測試。只讀抽驗做了這些：`grep -E` 錨定掃過 highfix／flowgap／tasktab／autofinish 的 process.md 與 messages.log，核對 AC1 的數字；grep `bin/dk-watch`、`lib/herdr.sh`、`bin/dk-wave-close` 寫 process 行的地方，比對契約式子；跑了一次 `dk-timeline 2026-09-19-highfix`（唯讀）看輸出欄位；grep `tests/unit/*.bats` 有沒有寫死計數的斷言；grep 三份夾具來源有沒有下游專案名，結果為 0。
