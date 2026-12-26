# backend-docs 報告（波 1）
## 做了什麼
- AC10：`LEADER.md` 新增「流程級別」段（唯一一份判斷規則）；brain、plan 只引用。「不互相自動跳轉」與 plan 篇 description 的「不派工」補上判成小的例外。brain 篇判成小、沒撞在線成員的檔 → 講一句就派雜務，三選一拿掉。plan 篇加先判級、人改級別的記法、中的簡短計畫。
- AC11：plan 篇第 2 步加 grill 規則（9 點）。
- AC12：plan 篇第 6、7 步改寫（第 1 輪 0 就過、中可收尾、大至少 2 輪、只複查改過的地方、自行再開的依據、settled 寫法、不採納另記 ruling、關卡① 多交級別與沒複審的必改）；佇列任務段寫明仍審到 0、不收尾。
- AC13：三檔合計 18038 bytes（上限 18089）；行數 LEADER 28、brain 37、plan 25。
- AC14：三份 README 改寫；`.dkbo/README.md` 加「流程級別」條、收尾與窄版複查、dk-metrics 的未分級、雜務段改指向 `LEADER.md`；`changes/2026-12-25-lanes.md`（測試行 +65：backend-check 18、backend-gate 37、本人 10，與 diff 新增的 `@test` 數一致）。
- 為了壓位元組刪掉的既有文字（沒有測試釘住，請 reviewer 看有沒有刪到規則）：`LEADER.md` 的 settings.env 逐鍵清單（改指向該檔註解）、三階段表格併成一段、kind 熔斷的 exact/guess 標記；brain 篇雜務回話、漏收、`dk-chore-tidy`、雜務故障的解釋性句子；plan 篇開任務的 `.task.env` 欄位、qa 占位 glob 的理由、WARN 的長列舉、「你不得自己判斷夠了」（收尾之後由 `--gate1` 判）。

### 舊斷言 → 新斷言（`25_docs_clearchore.bats`「brain 篇講何時用雜務」）
- 舊（對 brain 篇）：`'原因清楚' '同一模組' '三處以內' 'guard' '授權' '合併這類安全閘'`
- 新（對 `LEADER.md`）：`'原因清楚' '同一模組' '三處以內' 'guard' '授權' '安全閘' '合併'`；對 brain 篇的其餘斷言不動。

## 測試
### 紅
`tests/run.sh tests/unit/25_docs_lanes.bats`（改文件之前）
`not ok 1 lanes AC10: LEADER.md 有唯一一份級別判斷規則…` / `# …/.dkbo/LEADER.md 缺 ## 流程級別`；AC10–AC12、AC14 共 10 條 not ok（唯一 ok 的是當時還在的位元組上限那條，之後移除）。
### 綠
`tests/run.sh tests/unit/25_docs_lanes.bats`（改文件之後）
`1..10`，`ok 1` … `ok 10`，exit 0。
### 測試閘（AC15）
`tests/run.sh --version && ls tests/unit/{04,05,10,15,16,18,24,25,28,29,30,35,36,37,41,44,46,47}_*.bats | LC_ALL=C.UTF-8 xargs -P4 -I{} tests/run.sh {}`
exit 0；612 ok、0 not ok（其中 11 條 skip）。跑的當下 backend-check 還是 `working`，以結波那次為準。
AC13：`cat .dkbo/LEADER.md .dkbo/skills/{brain,plan}/SKILL.md | wc -c` → 18038。
## 自我審查
- `25_docs_lanes.bats` 沒有放 AC13 的位元組上限測試：18089 是本任務開工前的大小，常駐測試會擋到之後的任務。
- 收尾條件、窄版複查五條件、`dk-metrics` 三行、`level` 行的敘述已對過 backend-check、backend-gate 在 worktree 的實作。
- brain 篇原本的三選一與「人說照建議就直接做」隨 AC10 一起拿掉。
## 疑慮
- shellcheck：這台沒裝，沒在本機跑，由 GitHub CI 判。
- plan 篇寫「第 2 輪只複查改過的地方」是簡寫；腳本要五條件成立才給窄版切片（完整條件在 `.dkbo/README.md`）。
- `LEADER.md` 不再逐鍵列 `settings.env`。`dk-ws upgrade` 不換下游的 `settings.env`，舊安裝的該檔若缺註解，領導要靠 `.dkbo/README.md` 查。

## 複審修正（leader 的 BUG，reviewer-a M1–M5、AC6 新增收尾條件）
### 做了什麼
- M1 `LEADER.md` 補回「任務結束前」。根因：壓字時把時間條件當贅字刪掉。
- M2 `.dkbo/README.md`：大「有必改時」至少審 2 輪。
- M3 plan 篇：「新的一輪照同一套規則」（原句是「照樣要收斂」，現在有收尾，改用 README 同一句）。
- M4 plan 篇：「過關前」→「審查沒過時」。
- M5 brain 篇：`git clean -xdf` 後雜務本身沒事，先救出成果再 `--abandon`。
- AC6：三份 README 的收尾條件加「由大改中仍要 2 輪」「佇列任務移出佇列後仍不收尾」，`.dkbo/README.md` 另加「照抄範例不算」與完整快照條件。
- 省字（只刪解釋、沒刪規則）：plan 篇第 7 步「只給 brief，人看不出…」的理由、第 2 步 `--from` 那句縮短。三檔合計 18075（≤18089）。
- plan 篇沒寫「由大改中要 2 輪」：AC12 文字沒改，`--gate1` 擋下時訊息會講。
### 紅
`tests/run.sh tests/unit/25_docs_lanes.bats`（改文件之前，新增兩條）
`not ok 11 lanes 複審修正: 三檔沒把仍有效的規則刪掉或改反`（`LEADER.md 缺 任務結束前那個 tab 不用手動關`）、`not ok 12 lanes 複審修正: 三份 README 的收尾條件`。
### 綠
`tests/run.sh tests/unit/25_docs_lanes.bats`
`1..12` 全 ok，exit 0。
### 測試閘（修正後）
`tests/run.sh --version && ls tests/unit/{04,05,10,15,16,18,24,25,28,29,30,35,36,37,41,44,46,47}_*.bats | LC_ALL=C.UTF-8 xargs -P4 -I{} tests/run.sh {}`
exit 0；622 ok、0 not ok（11 skip）。跑的時候 backend-check、backend-gate 都已收工。
- `changes/2026-12-25-lanes.md` 測試行改成 +73（05 23、15 2、16 10、25_docs_lanes 12、28 16、41 6、44 4），與 diff 一致；收尾那句補上由大改中與移出佇列兩點。
- 收尾敘述已對過 `dk-task-new` 的 `settle_check`、`.task.env` 的 `DK_QUEUED` 與 `dk_brief_settled`。
