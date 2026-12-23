# CI 在 Ubuntu 26 修綠 結案
結果：merged 9ff3298   分支：dk/cifix   波數：1
摘要：merged 9ff3298・自主裁定 3 條・遺留 5 條
## 完成
- `dk-guard` 遇到壞的 `DK_GUARD_DENY_RE` 時，在 bash 5.3 放行不再往 stderr 印 `invalid regular expression`；擋與放行、退出碼、訊息都沒動（AC1）。
- CI 的 `bats` 步驟紅的時候，把失敗的測試名稱印成公開註記 `::error::`（最多 10 條），不必登入就看得到；退出碼照傳，全綠時輸出不變（AC2）。
- 新增 3 條測試（`37_shellcheck`），從 `ci.yml` 取出步驟腳本、用與 CI 相同的旗標實跑；`changes/2026-12-23-cifix.md` 已寫（AC3）。
- 途中發現：Ubuntu 26 的 uutils `tee` 0.8.0 會截掉分批到達的輸出（backend 與 reviewer 各自在本機重現，GNU `tee` 不會），所以 CI 步驟改用 `awk` 轉印。
## 未完成 / 遺留
- **CI 是否轉綠尚未確認，要等人 push。** 只能說本機用 Ubuntu 26 的 bash 5.3 是綠的；本機用的是 Ubuntu 26 的使用者空間指令，不是真的 runner。
- 改動後在 bash 5.3 下只跑了 `40_guard` 與 `37_shellcheck`；完整測試是用系統 bash 5.2.21 跑的。開任務前領導在 5.3 重跑過 1160 條，只紅 AC1 那一條。
- Minor 1（不修，尚未記進 BACKLOG）：`.github/workflows/ci.yml:29` runner 的 mawk 會讓即時記錄晚一塊出現（backend 實測）；步驟被取消或逾時的時候看不到註記（讀碼推論，未實測）。
- Minor 2（不修，尚未記進 BACKLOG）：`tests/unit/37_shellcheck.bats:113` 紅 11 條以上那條只斷言數量，沒斷言是前 10 條與順序；兩條紅的測試沒比對原輸出完整轉印。reviewer 讀碼與實跑確認目前行為正確。
- 沒有未經審查的波。
## 驗證
- AC1：bash 5.3 跑「壞的 ERE」那條，改前紅、改後綠；系統 bash 前後都綠（backend）。reviewer 換回舊寫法重跑，一樣是紅的。
- AC2：改 `ci.yml` 前，3 條新測試紅 2 條（全綠那條本來就綠，是防退化）；改後全綠。reviewer 做 4 個變異，每個都被抓到；另用真的 bats（一紅一綠）配 bash 5.3 與 mawk 跑，恰有一行註記、退出碼 1。
- `40_guard`＋`37_shellcheck`：系統 bash 與 bash 5.3 都是 43/43（backend 與 reviewer 各跑過）。
- 完整 `tests/run.sh`（系統 bash）：backend 第一次 1162/1163，紅的是 `35_test_hygiene`（新測試的寫法不合規），改掉後 1163/1163、0 skip；`dk-wave-close` 再跑一次通過。
- 審查：reviewer-a（claude L 檔、effort high）Important 0、Minor 2；單波任務，此次審查即整枝評議。審查後沒有人再改過檔（`review-covered 1`）。
- 取紅紀錄在 `state/backend.report.md`、`state/reviewer-a.report.md`。
## 自主裁定（待你複核）
- 2026-12-23T23:19 代人過關卡① — 人的原話「自動修issue」「按照建議全部做到好」 — 若錯：人事後複核，合併可退回
- 2026-12-23T23:19 採納計畫審查第 2 輪 Minor 1，AC2 測試加斷言 `%` 跳脫與行首錨定 — AC2 已規定這兩個行為但沒要求測 — 若錯：多一個斷言，無害
- 2026-12-24T00:08 審查的兩條 Minor 都不修，寫進上面的遺留段 — 晚一塊的前提是 backend 實測、取消時看不到註記是讀碼推論，兩者都不影響 AC2 要的「步驟失敗」情境；測試那條 reviewer 已實跑確認行為正確 — 若錯：逾時或被取消的 CI 仍要登入看記錄
## 重要決策
- 2026-12-23T23:17 小修正一路跑到結束，收斂後由領導代過關卡①，自動合併並關 tab，不 push — 人的原話「自動修issue」「按照建議全部做到好」「之後不需要看畫面了」 — 若錯：report.md 複核，合併可 git revert
- 2026-12-23T23:17 本任務成員可修改 `.dkbo/hooks/dk-guard`，但只能改所有權表劃給自己的檔；brief-check 的所有權 WARN 照舊 — dkbo 改自己，行為不變 — 若錯：越界由 wave-close 擋下
- 2026-12-23T23:19 採納 p1 必改 1 與 Minor 1–6 — 測試要用 CI 相同的 shell 旗標，否則假綠 — 若錯：無
## 給下次的話（≤3 行）
- Ubuntu 26 的 `tee` 會截輸出，CI 步驟與腳本的管線不要用它。
- 完整測試約 20 分鐘，一波至少跑兩次；守望推閒置 20 分鐘或整波 60 分鐘時，先看測試行程有沒有在前進。
## 時間
任務 2026-12-23-cifix
| 階段 | 開始 | 結束 | 時長 | dev | 審查 |
|---|---|---|---|---|---|
| 任務 | 2026-12-23T23:17 | 2026-12-24T00:29 | 72m | — | — |
| 計畫 | 2026-12-23T23:17 | 2026-12-23T23:19 | 2m | — | — |
| 波 1 | 2026-12-23T23:19 | 2026-12-24T00:28 | 69m | 47m | 2m |
| 結案 | 2026-12-24T00:28 | 2026-12-24T00:29 | 1m | — | — |
