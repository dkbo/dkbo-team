# brief-review p5 第 2 輪複看 — 計畫審查「計畫審查改成收斂迴圈」

整份 request.md 與 brief.md 從頭重讀，再核對第 1 輪的報告。這輪另外抽查了 `tests/unit/25_docs_policy.bats`、`tests/unit/04_docs.bats`，以及 `dk-msg` 等對方閒置的那段（`herdr agent wait --timeout ${DK_MSG_WAIT_MS:-300000}`）。

## 需求覆蓋
- 人在 00:27 的兩句原話（「一直關掉 tab 再重開 tab……效率還差」、「要改就醫次改好啊」）已經逐字補在 request.md 末段。brief 的目標「同一位 reviewer 續看、pane 不在才替補」接得住 ✅
- 其餘需求跟第 1 輪一樣都有對應：要改才觸發、整份重讀、必改為 0 才過、上限 4 輪、到上限給人看走勢由人決定、領導不能提前喊停而且用機械方式擋。上一輪指出的舊制繞過路線，已經由名詞「舊制」一節和 AC2 的新測試堵住 ✅
- 沒有漏接。

## 驗收標準可驗證性
- AC1：輪內補派、舊制的期望輸出已經補上。不過「舊制 `要改 2` 之後記 `round 2 p1` → 印出 `1 2 p1` 與 `2 … p1`」第二行的必改欄還是 `…`。照名詞的定義，沒有 r2 報告也沒有 verdict 時是 `2 skip p1`，建議直接寫死（Minor 1）。
- AC2、AC3：可判定。第 1 輪必改 2 對應的新測試（舊制加 `--recheck` 再 skipped 仍擋，走勢含 `第1輪 2`）已經進來 ✅
- AC4：上一輪必改 3 改成 `dk_render` 範本 `cmp` 之後，合併後不會變成空測試 ✅。新出現的問題見下面的必改 2。
- **AC5 跟既有測試衝突（必改 1）**：`tests/unit/25_docs_policy.bats:125-128` 那條 `@test "計畫審查達法定人數就送關卡①，不等晚到的 reviewer"` 斷言 plan SKILL 含有 `不等晚到的 reviewer` 和 `skipped (關卡①時未回)`。AC5 要把這段改寫掉，改成「晚到的算在它被派的那一輪，有必改就沒收斂」，等於把這條測試的語意整個反過來。全域約束卻寫「既有測試語意不變：不刪、不放寬」，所以 backend-docs 照約束只能 `[ESCALATE]`，或者硬留一句帶這兩個字串的句子去滿足 grep，那樣 SKILL 就自相矛盾了。
  同一段還有 `DK_REVIEW_MIN` 的定位要裁：現行第 6 步是「收齊（達 `DK_REVIEW_MIN` 位、或所有人都回覆了）後裁定」。在迴圈裡，達法定人數就記 verdict 的話，晚到的 reviewer 還在跑，`--recheck` 的對象又是「最後一輪全體成員」，對它送 `[TASK]` 時 dk-msg 會等它閒置，最多等 5 分鐘然後失敗。
  改法：在全域約束或 AC5 明寫一個例外，說 25 的這條測試改寫成新語意，例如測試名改成「晚到的 reviewer 算在它的那一輪」，斷言改成 SKILL 含「晚到」、「那一輪」，再用 refute_grep 斷言不含 `skipped (關卡①時未回)`，並記 ruling。同時裁定 `DK_REVIEW_MIN` 在迴圈裡的意思，二選一：「每一輪都等該輪全員交報告，`DK_REVIEW_MIN` 只決定第 1 輪最少派幾位」；或「達法定人數可記 verdict，晚到者照算進那一輪，`--recheck` 前要等它交」。寫進 AC5。
- AC6、AC7：可判定。

## 檔案所有權
- 跟第 1 輪一樣沒有重疊。`25_docs_policy.bats` 歸 backend-docs，所以上面的必改 1 不需要動所有權，缺的只是「准許改寫既有斷言」的明文和 ruling。
- `dk-wave-open:25` 指向「plan SKILL 第 6 步」的問題，AC5 已經寫明保留 ✅
- 獨佔資源留空沒問題。

## 波次切法
切法、契約擁有者都合理，backend-docs 等 backend-loop 的 `[DONE]` 再跑全套的交接也寫明了。上一輪必改 1 的修法本身是對的（對象改成最後一輪全體成員，替補可以帶 `--kinds`），但新加進 AC4(b) 的句子之間互相矛盾：

**必改 2：`--recheck` 部分送達時的行為前後矛盾，會留下沒記錄的一輪**（AC4(b)、共用契約的 `--recheck`）
(b) 同時寫了「`dk-msg` 回非零 → 不替補，`dk_die`」和「全都送不出也派不了 → `dk_die`」，另外還有「成功後記 `round <N+1> …`」。一輪有兩位以上成員、p1 已經送出 `[TASK]`、p2 的 dk-msg 失敗時，照第一句要 die。die 在 round 行寫下之前發生，p1 已經在做第 N+1 輪，process.md 卻沒有這一輪。領導照提示 `dk-wave-close --agent p2` 之後重跑，p1 會收到第二則 `[TASK]`，切片也會被重寫。如果領導沒有重跑，p1 的 `.r<N+1>.report.md` 不屬於任何一輪，白做了。上面必改 1 講的「達法定人數就裁定」情況，正好會讓晚到、還在忙的 reviewer 撞上這條路。
改法（擇一寫死，再補一條 28 測試）：
- (i) 先檢查、後送出：所有 pane 在的成員都先確認可送（或者改成只要有一位 dk-msg 失敗就整輪不送、什麼都不寫再 die）。
- (ii) 已送出和已替補的照記 `round <N+1> <那些別名>` 再 die，提示關掉失敗的 pane 之後用不帶 `--recheck` 的輪內補派補人。

(ii) 跟既有的輪內補派機制接得上，比較順。

## Minor
1. AC1 舊制測試第二行的必改欄寫死為 `2 skip p1`（見上）。
2. AC4(b) 沒寫 `--recheck --kinds <k>` 在不需要替補（全員 pane 都在）時要怎麼辦，忽略還是 die。建議寫成忽略並印一行警告，免得領導以為改了 kind。
3. AC4(a) 說「舊制的任務不帶 `--recheck` 照舊當補派」，但沒寫這時要不要記 round 行。依名詞「輪內補派記一條同 N 的行」，應該記 `round 1 <舊名單＋新別名>`，建議明寫，並在 28 補一條測試。這條會成為該任務的第一條 round 行，第 1 輪成員以它為準。
4. 替補要派多位同 kind 時（例如三位 claude 都關了 pane），kinds 清單是 `claude claude claude`。`dk_review_kinds` 有沒有去重、會不會濾成一位，要由 backend-loop 確認。建議在 AC4(b) 的測試補一條「兩位同 kind 都要替補 → 派兩位」。
5. 第 1 輪 Minor 5（pane 閘的訊息）、6（替補 kind 取逗號之前）、7（送不出就提示 `dk-wave-close`）、8（`report:` 欄）、9（CHANGELOG 條數）都已經落在 brief 裡，核對無誤 ✅

## 測試
本角色只讀，沒有跑測試套件。用過的唯讀指令：
- `grep -n "plan/SKILL" tests/unit/04_docs.bats tests/unit/25_docs_policy.bats`：找到 `25:126-127` 斷言 `不等晚到的 reviewer`、`skipped (關卡①時未回)`，這是必改 1 的依據
- `sed -n 118,130p tests/unit/25_docs_policy.bats`
- 在三份 README 與 tests 裡 grep「晚到」和計畫審查相關字樣：除了 25 那條，沒有其他斷言
- `grep -n "idle|timeout|wait" .dkbo/bin/dk-msg`：送訊息前會等對方閒置，預設最多 300 秒，這是必改 2 的依據
- `grep -n "續看" request.md`：確認 00:27 的原話已經補上

## 結論
要改 2 處
