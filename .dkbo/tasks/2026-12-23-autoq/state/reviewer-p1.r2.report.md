# reviewer-p1 第 2 輪報告（計畫審查）
標【必改】的才算進結論的條數。我與第 1 輪是同一位，前一輪的意見還在上下文裡，所以做不到「寫完前四段才讀舊報告」；request 與 brief 有整份重讀。

## 需求覆蓋
request 的每一件事都有對應的 AC：一批接一批、失敗就停（AC5）；待決清單、「1A 3B」、授權只收原話（AC1、AC2）；低風險自動過關卡①（AC7）；「開始自動修 issue」叫得起 skill（AC8）；兩次 review 失敗記一條不停工（AC8 run 篇熔斷器）；規則檔對本倉的例外（AC7 設定＋ruling）。

1. 【必改】**`stopped` 的 choice 項回答之後沒有人執行**（request「人回『1A 3B』就分送回各領導」；brief AC5「其餘用 choice：A 看過原因後移除、B 保留」、AC2、AC8 答覆對照）
   - 這類項目的成因是領導不見了、開不起領導、逾時、放棄。前兩種沒有領導可以通知，結果是 `undelivered`，或任務記 `-`、不送任何人。逾時的領導收得到，但 AC8 的對照只寫了「關卡①停下」與「自動合併退回」，沒有這一種。
   - 人回了 `1A` 之後佇列項仍是 `stopped`，而 AC5 規定有 `stopped` 就拒絕 `start` 與 `resume`，所以整個佇列一直停著。人以為已經處理了。
   - 建議一句話補上：「`stopped` 的 choice 由轉達答覆的 session 執行：A → `dk-queue remove <短名>`，再 `dk-queue resume`；B → 不動，告訴人佇列維持停住」，寫進 AC8 ⑤，`25_docs_autoq` 斷言 auto 篇含 `dk-queue remove` 與 `dk-queue resume`。

## 驗收標準可驗證性
AC1–AC4、AC6–AC10 可以明確判定；AC8 現在有具體字串可斷言。

2. 【必改】**執行器結束後才放行的 held 任務，沒有人看著**（AC5 結束條件、名詞「對帳」、AC6、AC8 答覆對照）
   - 執行器在「沒有已涵蓋的 `queued`、也沒有在跑的」時結束，held 不算在內，所以「整批跑完、剩 held 等人」是常態結局。人之後 grant，領導照 AC8 跑 `--gate1`、`dk-leader --run`，任務開始跑，但執行器不在，也沒有任何步驟把它叫回來。
   - 對帳只在有人跑 `list`／`start`／`resume` 時更新狀態，而且只涵蓋「已合併」與「held 被放行」。這個任務若之後 `auto-declined`、領導死掉或逾時，不會變 `stopped`、不會建待決項、不會通知，違反 AC5「每次 `stopped` 都要有一條待決項」。
   - AC6 也受影響：「佇列任務」的定義是短名與某個 `running` 項相同，但沒有人對帳時該項還是 `held`，`dk-leader --run` 會判成非佇列任務，規劃 tab 不關。
   - 可驗證的改寫：AC8 的「關卡①停下＋`pending-grant`」改成 `--gate1` → `dk-queue resume` → `dk-leader --run`，AC5 寫明 `resume` 先對帳，有 `running` 項就起執行器看著它（已在跑則不重起）。但 `resume` 在有 `stopped` 項時會拒絕，要另寫明：此時仍起執行器看 `running` 項、只是不取新的。AC9 加一條：執行器結束後放行第二項、再寫 `auto-declined:`，斷言它變 `stopped` 且多一條 `--auth` 待決項。

## 檔案所有權
沒有重疊，也沒有遺漏。新增的行為（延遲關規劃 tab、`pending-drop`、`resume`）都落在既有擁有者的檔內。獨佔資源留空可接受。

## 波次切法
合理。backend-pending → backend-queue → backend-docs 的交接、替身開發與他人新測試檔未完成時的處理都寫明了，不會互等。契約都有擁有者，`pending-drop` 與 `resume` 已同步進契約表。

## 前一輪必改的核對
- 1（停等沒進清單）：審查上限、merge-failed、local-changes、關卡③都已接住。
- 2（答覆後動作、拒絕）：關卡①與自動合併退回已接住；新加的 choice 項沒接住，見本輪第 1 條。
- 3（佇列授權）：已接住，`DK_AGENT` 檢查與「涵蓋」定義清楚。
- 4（叫得起 skill）：已接住，且有斷言。
- 5（狀態機）：合併後的對帳、重疊、`stopped` 後再 `start` 都已定義；放行後失敗的那一半沒接住，見本輪第 2 條。
- 6（同波交接）：已接住。

## Minor
- AC8「關卡①停下＋`pending-drop`」是先 `--abandon` 再 `dk-queue remove`。AC5 又寫 `task-close abandoned` → `stopped` 並停下整個佇列；兩步之間若執行器剛好輪到，實作可能誤停整批。建議對調順序，或寫明 `held` 項看到 `abandoned` 不算 `stopped`。
- AC8「自動合併退回＋`pending-drop`」停在原地後，該項仍是 `stopped`，佇列不能續跑。補一句：要續跑其他題就先 `dk-queue remove <短名>`（不影響分支與 worktree）再 `resume`。
- AC7 審查上限的放行要把 grant 的原話交給 `--over-cap`，但它拒收 `"`、`$`、反引號、反斜線（`.dkbo/lib/review.sh:208-213`），而 AC2 的 `grant` 收這些字元。寫明遇到時請人換一句話，領導不得自行改寫原話。
- AC2 對任務 `-` 的項目也印「任務已結案：要改就排進佇列」，對「開不起領導」或 issue 來源的提問會誤導；建議 `-` 另用一句。
- 全域約束容許的紅只列三個新測試檔；同波未完成的 `dk-pending`／`dk-queue` 也可能讓 `37_shellcheck` 紅，建議一併列入。

## 測試
不適用: 計畫審查，沒有程式改動。只唯讀查了 `.dkbo/lib/review.sh` 與 `.dkbo/bin/dk-task-close` 的相關段落。

## 結論
要改 2 處
