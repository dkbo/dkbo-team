# tierstats-reviewer-p1 報告（計畫審查第 2 輪）
request 與 brief 整份重讀；另唯讀查了 `lib/brief.sh`、`dk-metrics` 開頭與 `tests/unit/` 檔名。

## 需求覆蓋
無必改項。request 逐條對照：
- 草案 AC1、AC2（記實際模型、失敗不記、resume 不重複算席）→ brief AC1、AC3
- 草案 AC3、AC4（歸屬到人、四種來源、只有 Minor 仍算通過）→ AC2、AC3
- 草案 AC5–AC7（表格、跨專案合計、未記錄單獨成列、席次與樣本不足）→ AC3、AC4、AC5
- 草案 AC8、AC9（唯讀、24 欄不變、文件、先紅後綠）→ 全域約束、AC6、AC8、AC10
- 設計題 1–4 與 `trial:` 取捨 → 已記 ruling，brief 內容與 ruling 一致

## 驗收標準可驗證性
無必改項。AC1–AC10 都能判定過或不過。AC5 的未記錄列已寫明只數已結波、四欄印 `—`，並有「一波已結一波未結」的測試；AC9 寫明實跑哪些指令、斷言什麼，且不得手寫新行。

## 檔案所有權
無必改項。可改欄沒有重疊，AC 要動的檔都有擁有者；AC6 新增的 `tests/fixtures/README.md` 歸 backend-metrics，AC9 的測試檔歸 backend-docs。獨佔資源無漏。

## 波次切法
無必改項。單波並行可行，四個契約都有擁有者。backend-docs 的 AC9 要等另外兩人，等待順序在全域約束與 AC9 都寫明，發現對不上也有 `[BUG]` 的去處；文件部分不必等。

## 第 1 輪必改逐條核對（前四段寫完後才讀）
1. 待命不成席：已修（名詞「席次」、AC3 測試）。被排除者的返工行歸到「對不上席次」，沒有引出新問題。
2. pm：已修（名詞、AC2、AC3、AC5 一致）。
3. AC5 計數：已修，與 AC4、契約「席次表」「通過率表」不衝突。
4. 端到端：已修（AC9）。原 AC9 改號為 AC10，波次表的引用已同步。
第 1 輪 6 條 Minor 也都已採納。

## Minor
1. 名詞「席次」：`dk_brief_wave_standby` 在 brief 不存在時會回非零並往 stderr 印 `dk: no brief at …`，而 `dk-metrics` 是 `set -euo pipefail`，四份夾具也不一定有 brief。實作時要吞掉錯誤與 stderr；建議 AC3 的測試順帶斷言沒有 brief 時照常印表、stderr 乾淨。
2. AC5「升級到一半」：原席只有舊 `spawn` 行、之後才有 `handoff` 模型行時，原席的模型沒有定義。建議補一句「原席印未記錄，接手席照模型行」。
3. AC10：backend-record、backend-metrics 跑完整測試時，backend-docs 的 `25_docs_tierstats.bats` 可能還在取紅而假紅。建議註明該檔的紅由 backend-docs 收尾，另兩人在 report 照實列出即可。

## 測試
不適用: 計畫審查，唯讀，沒有跑測試。

## 結論
可以開工
