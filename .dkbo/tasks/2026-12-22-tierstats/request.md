# 檔位首次通過率統計 — 需求原文

## 人的原話（2026-12-22，依序）

> 目前已經有 https://github.com/stablyai/orca 這種工具，我覺得我們 dkbo-team 好像有點弱勢?? 是否應該縮減角色?? 是否應該用 sdd-go-leo 等 結合

session 建議讓 dk-metrics 按模型檔位統計首次通過率，用數據決定 S／M 檔，並問要不要整理成需求草稿。人回：

> 擬草稿

人沒有講過細節。以下都是 session 的提案，關卡①要請人確認。

開任務時人給的指示（隨需求全文一起貼來）：

> /dkbo-plan 開任務 tierstats，顯示名「檔位首次通過率統計」。以下是需求全文，沒有其他檔案。「人的原話」逐字抄進 request.md，其餘各節整段貼在後面當外部文件。走到關卡①停下來等我確認。

計畫進行中人補的一句（晚於上面那句，蓋過「停下來等我確認」）：

> 可以的話幫我一次跑到完，我要睡了

---

# 外部文件（需求全文其餘各節，原樣貼上）

## 目標

看得出「哪個模型／effort 做的工作，第一次交付就過審的比例是多少」，讓 S／M／L 對應哪個模型由實跑數據決定。

## 現況

2026-12-22 在另一台機器試算，範圍是本倉加兩個下游專案共 30 個任務。下游專案的紀錄不在這台機器上，下表無法在這裡完整重驗，只當背景。一位 dev 在一波算一席，不含 reviewer、qa、resume、handoff；「有返工」＝該波期間收過 [BUG] 或送過 [FIXED]。

| 派工時間 | 檔位 | 席次 | 有返工 |
|---|---|---|---|
| 2026-10-04 前 | S | 9 | 4 |
| 2026-10-04 前 | M | 54 | 14 |
| 2026-10-04 前 | L | 37 | 21 |
| 2026-10-04 起 | S | 0 | — |
| 2026-10-04 起 | M | 55 | 22 |
| 2026-10-04 起 | L | 22 | 16 |

這張表不能拿來下結論，原因就是這個任務要補的缺口：
1. process 只記 `spawn <agent> (claude M)`，不知道實際模型；各專案的 M 檔設定不同，角色檔也改過。
2. [BUG] 不分 Important 與 Minor。
3. 有 24 席只有 [FIXED]、找不到對應的 [BUG]。
4. `review N verdict a: important 2` 只到波，多人波無法歸屬到人。
5. L 本來就派給難的工作，返工多不代表模型差。
另外，S 檔改成 haiku 後一次都沒派過，haiku 目前完全沒有資料。

## 提案範圍

1. 派工時記下實際模型：dk-spawn 成功後多記一行 process，含 agent、kind、檔位、實際 model 與 effort；--model／--effort 覆寫、--resume、--handoff 都以實際值為準。既有 `spawn …` 行一字不改。
2. 返工記到人、分來源：審查 Important、審查 Minor、qa、結波測試紅。
3. dk-metrics 顯示：單一任務多一節，列每席的模型與返工；--all 彙總多一張表，按 kind／檔位／model／effort 列席次、首次通過數、通過率。

首次通過的定義（提案）：一席在該波結束前，沒有因審查 Important、qa 的 BUG 或結波測試紅而被退回。只被要求改 Minor 仍算通過，Minor 另列一欄。

## 驗收標準草案

- AC1：以預設檔位、--model／--effort 覆寫、--resume、--handoff 派工，process 都記到實際的 model 與 effort；既有 spawn 行格式不變。
- AC2：派工失敗不記模型行；resume 不會讓同一席被算成兩席。
- AC3：一波多人、只有一人被退回時，只有那一人算沒通過。
- AC4：四種返工來源可分辨，只有 Minor 的席次仍算首次通過。
- AC5：dk-metrics <任務> 與 --all 印出上述表格，--all 可跨專案合計。
- AC6：舊任務沒有模型行時，模型欄印「未記錄」並單獨成列，不用現在的角色檔回推，也不混進有紀錄的通過率。
- AC7：通過率旁一定印席次；席次少於門檻（提案 20）標「樣本不足」。
- AC8：dk-metrics 仍是唯讀、零 token、不叫 herdr；既有各節與總表 24 欄不變。
- AC9：README、run SKILL、changes/ 小檔同步，新行為有先紅後綠的測試。

## 不做

- 不改任何角色的 S／M／L 對應，不自動調檔位。
- 不刪、不合併角色；不搬 sdd-go-leo 的程式碼。
- 不算 token 或金額。

## 需要裁定的設計題（關卡①請人確認）

1. 返工怎麼記到人？
   - A（建議）：領導轉退回時記一行固定格式的 process，例如 `rework <波> <成員> important|minor|qa|tests`；qa 直接送給 dev 的 [BUG] 不經過領導，由 dk-msg 自動記。準確，但領導多一個動作，可能漏記。
   - B：規定 [BUG] 內文開頭的寫法，由 dk-msg 解析後自動記。不必多一個動作，但依賴自由文字。
   - C：只從現有 [BUG]／[FIXED] 推算。不改流程，但分不出輕重。
2. 首次通過的定義與「樣本不足」門檻 20 是否同意。
3. 整枝評議的 Important 要不要算到原本那一席。提案：不算，只另列總數。
4. handoff 換人後的席次怎麼算。提案：原席次算沒通過，接手者另列、不進首次通過率。

## 寫 brief 時要知道的事

- 可能改到：.dkbo/bin/dk-spawn、dk-msg（選 A 或 B 時）、dk-metrics、.dkbo/skills/run/SKILL.md、三份 README、tests/unit/07_spawn.bats、41_metrics.bats、changes/<任務資料夾名>.md。請讀程式確認。
- 新的 process 行要檢查 dk-resume、dk-timeline、dk-status、dk-watch、dk-wave-close、dk-task-close 會不會誤認。
- run SKILL 已有手動的 `trial:` 行。決定新機制取代它還是並存，不要留兩套口徑。
- dkbo 改自己：全域約束寫明「成員可改 .dkbo/ 規則檔」的例外並記 ruling。
- 本倉公開：出貨碼、測試、CHANGELOG 不寫下游專案名稱，用「下游專案 A／B」。
- 跑這個任務用的是主樹的舊腳本，新紀錄要到下一個任務才會出現，本任務結案時不會有真實數據。
