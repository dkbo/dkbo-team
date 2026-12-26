# backend-docs 報告（波 1）
## 做了什麼
- AC10：`LEADER.md` 新增「流程級別」段（唯一一份判斷規則）；brain、plan 只引用。「不互相自動跳轉」與 plan 篇 description 的「不派工」補上判成小的例外。brain 篇判成小、沒撞在線成員的檔 → 講一句就派雜務，三選一拿掉。plan 篇加先判級、人改級別的記法、中的簡短計畫。
- AC11：plan 篇第 2 步加 grill 規則（9 點）。
- AC12：plan 篇第 6、7 步改寫（第 1 輪 0 就過、中可收尾、大至少 2 輪、只複查改過的地方、自行再開的依據、settled 寫法、不採納另記 ruling、關卡① 多交級別與沒複審的必改）；佇列任務段寫明仍審到 0、不收尾。
- AC13：三檔合計 18038 bytes（上限 18089）；行數 LEADER 28、brain 37、plan 25。
- AC14：三份 README 改寫；`.dkbo/README.md` 加「流程級別」條、收尾與窄版複查、dk-metrics 的未分級、雜務段改指向 `LEADER.md`；`changes/2026-12-25-lanes.md`。
- 為了壓位元組刪掉的既有文字（沒有測試釘住，請 reviewer 看有沒有刪到規則）：`LEADER.md` 的 settings.env 逐鍵清單（改指向該檔註解）、三階段表格併成一段、kind 熔斷的 exact/guess 標記；brain 篇雜務回話、漏收、`dk-chore-tidy`、雜務故障的解釋性句子；plan 篇開任務的 `.task.env` 欄位、qa 占位 glob 的理由、WARN 的長列舉、「你不得自己判斷夠了」（收尾之後由 `--gate1` 判）。

### 舊斷言 → 新斷言（`25_docs_clearchore.bats`「brain 篇講何時用雜務」）
- 舊（對 brain 篇）：`'原因清楚' '同一模組' '三處以內' 'guard' '授權' '合併這類安全閘'`
- 新（對 `LEADER.md`）：`'原因清楚' '同一模組' '三處以內' 'guard' '授權' '安全閘' '合併'`；對 brain 篇的其餘斷言不動。

## 測試
### 紅
`tests/run.sh tests/unit/25_docs_lanes.bats`（改文件之前）
`not ok 1 lanes AC10: LEADER.md 有唯一一份級別判斷規則…` / `# …/.dkbo/LEADER.md 缺 ## 流程級別`；AC10–AC12、AC14 共 10 條 not ok（唯一 ok 的是當時還在的位元組上限那條，之後移除）。
### 綠
（待補）
## 自我審查
- `25_docs_lanes.bats` 沒有放 AC13 的位元組上限測試：18089 是本任務開工前的大小，常駐測試會擋到之後的任務。
## 疑慮
- shellcheck：這台沒裝，沒在本機跑，由 GitHub CI 判。
