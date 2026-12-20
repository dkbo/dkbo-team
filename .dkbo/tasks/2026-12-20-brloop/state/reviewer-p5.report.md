# brief-review p5（新設計第 1 輪）— 計畫審查「計畫審查改成收斂迴圈」

除了 request.md 與 brief.md，我也抽查了現況程式碼，用來核對 brief 的前提：`dk-task-new` 的 `--gate1` 段、`dk-brief-review`、`lib/review.sh`、`dk-watch` 的 reviewer 逾時段、`05_task_new` 的 gate1 測試、`dk-wave-open:25`，以及 plan SKILL 的現行版本。autofinish 還沒合併進 master，所以 autofinish 改過之後的樣子沒辦法實地核對。

## 需求覆蓋
request 裡人要的每一件事都有對應：
- 「要改」才觸發、「可以開工」直接過 → 名詞「收斂」、AC2(b) ✅
- 整份 brief 重讀，不只看改過的段落 → AC4(c) ✅
- 某一輪必改為 0 才算通過 → 名詞「收斂」、AC2(b) ✅
- 上限 4 輪 → AC2(b)、AC4(b) ✅
- 到上限還有必改，就停下來把走勢給人看、由人決定 → AC2(b) 上限訊息、AC3、AC4(d)、AC5 ✅
- 領導不能提前喊停，`--gate1` 用機械方式擋 → AC2 ✅。但有一條繞過的路，見下面「波次切法／契約」的必改 2
- 只有領導能改 brief、不做雜湊 → 目標的「不做」✅
- 同一位續看或派新人，要在 brief 裡裁定並記 ruling → 00:27 的 ruling，加上目標寫的「同一位續看、pane 不在才替補」✅
- 關卡①時告訴人要等 autofinish 合併 → 全域約束最後一條加上 ruling ✅（這是領導要做的動作，不需要 AC）

漏接（Minor 1）：00:27 人說「改成同一位續看」的那段原話不在 request.md 裡，只在 ruling 裡被轉述。request 是比對的基準，下一輪的 reviewer 只讀 request 的話，看不出「續看」是人親口要的。

## 驗收標準可驗證性
- AC1：可判定。「輪內補派（round 1 名單 p1 → p1 p2）仍是一輪」沒有寫出期望輸出，建議補成「印出的行只有一條以 `1 ` 開頭，別名欄是 `p1 p2`」（Minor 2）。
- AC2、AC3：測試清單具體，可判定。
- **AC4「第 1 輪切片與用 git HEAD 舊版 `dk-brief-review` 產的逐字相同（`cmp`）」會變成空測試（必改 3）**：wave-close commit 之後，HEAD 就是新版 `dk-brief-review`。合併進 master 以後，這條測試永遠是拿新版跟自己比，守不住任何東西。另外，舊版腳本會 source 已經被改過的 `lib/review.sh`，在測試的暫存專案裡去哪裡取 HEAD 也沒講清楚。改寫建議：測試裡直接用 `dk_render "$DK_ROOT/templates/brief-reviewer-plan.md"`，帶同一組 DISPLAY／REQUEST／BRIEF／CONSTRAINTS／REPORT 產出期望檔，再 `cmp`。「範本不動」交給波審查看 diff 確認（範本是唯一的輸入，範本沒變、呼叫參數也沒變，就等於切片逐字相同）。
- AC5、AC6：屬於文件改寫，由波審查判斷。25 的斷言有寫清楚，夠用。
- AC7：可判定。

## 檔案所有權
- 兩位的可改欄沒有重疊。AC 要動的檔都有擁有者：`dk-timeline` 只讀驗證，`dk_review_aliases` 不動，池在呼叫端算，所以 `review.sh` 給 backend-loop 是對的。
- 我 grep 過引用 `gate1` 的測試：05、12、13、30、38、04。12 和 38 只用 `gate1 approved` 字面，13 和 30 只走 `brief-review skipped:`，05 原有的 6 條 gate1 測試都沒有報告檔，照「名詞」的定義全都是無有效輪＝收斂，或照舊被逐別名閘擋下。照新定義推一次結果不變，沒有無主的紅。
- `dk-wave-open:25` 的錯誤訊息寫死「見 plan SKILL 第 6 步」（關 pane 的規則），沒有人擁有這個檔。AC5 改寫第 5、6 步時，「收斂後逐個關 pane」要留在第 6 步，否則這個指路會錯（Minor 3）。
- 獨佔資源：純腳本加 stub，留空沒問題。

## 波次切法
同一波兩人，backend-docs 等 backend-loop 的 `[DONE]` 再跑全套，這點已經寫進全域約束；契約有擁有者，切法合理。以下兩條是契約或規則本身的洞，兩位員工照著寫會寫出錯的行為：

**必改 1：`--recheck` 只取「上一輪非略過的別名」，會把領導卡死**（AC4(b) 與共用契約的 `--recheck` 那一格）
情境：第 N 輪續看的 p1 逾時或撞額度，沒交報告，領導照 SKILL「收齊後記 verdict」寫了 `verdict p1: skipped (逾時)`。這時第 N 輪不是有效輪，最後一個有效輪（N−1）沒收斂，`--gate1` 依 AC2(b) 叫他跑 `--recheck`。可是 `--recheck` 的對象是「上一輪非略過的別名」，結果是空的，於是「全都送不出也派不了」→ `dk_die`。不帶 `--recheck` 補派，又會被「最後一輪已有 verdict」擋下。兩道訊息互相指來指去，領導只剩 `--abandon` 一條路。同一條路上還有另一個問題：`--recheck` 不能加 `--kinds`，原本的 kind 一熔斷，連替補也派不出來。
改法（擇一寫死）：`--recheck` 的對象改成「最後一個有效輪」的成員（或最後一輪的全體成員，略過的也算，pane 不在就替補）；替補的 kind 熔斷時，允許 `--recheck --kinds <k>`，只用在替補上。另外 AC5 要補一句：reviewer 沒交就失敗時，先在輪內補派，不要先記 skipped 的 verdict。28 補一條測試：上一輪唯一的 reviewer 被 skipped 時，`--recheck` 仍然送得出或派得出去。

**必改 2：舊制任務升級後跑 `--recheck`，第 1 輪會從計算裡消失，`--gate1` 可以被 skipped 繞過**（名詞「輪」的舊制定義、AC4(a)(b)、AC6 的升級提醒）
「名詞」對舊制的定義是「一條 round 行都沒有」。AC6 的升級提醒叫進行中、已有 `要改` verdict 的任務去跑 `--recheck`，這會寫下第一條 `round 2 …` 行，從這一刻起任務就不算舊制了。依「verdict 屬於它之前最後一條 round 行的那一輪」，round 行之前的 spawned、verdict 和第 1 輪報告都不屬於任何一輪，第 1 輪的 `要改` 就從計算裡消失。
後果：領導在第 2 輪記一條 `p<k>: skipped (…)`，有效輪變成 0 個，被當成「收斂」，`--gate1` 放行。這正是人要用機械擋住的「提前喊停」。就算沒人故意繞，走勢也會少掉第 1 輪，上限變成實際 5 輪。
改法：在「名詞」寫死「第一條 round 行之前的 brief-review 行一律算第 1 輪，成員取第一條 round 行之前最後一條 spawned 名單」，`--recheck` 在舊制任務上就接著開第 2 輪。05 或 28 補一條測試：舊制 `要改 2` 加 `--recheck` 寫出 round 2，再記 round 2 的 skipped verdict，`--gate1` 仍然要擋，而且走勢含「第1輪 2」。

## Minor
1. 把 00:27 人改成「同一位續看」的原話（為什麼改、效率理由）逐字補進 request.md。
2. AC1 的輪內補派測試補上期望輸出（見上）。
3. AC5 改寫後，「收斂後逐個關 pane」維持在第 6 步，跟 `dk-wave-open:25` 的指路對得上。或者在 AC5 寫明保留步驟號。
4. 名詞的 verdict 錨定「行首 `verdict ` 之後或 ` / ` 之後」比現在的子字串比對嚴，前後都要有空白。實際資料裡有 `（全部採納）/ p2:` 這種斜線前沒有空白的寫法（全形括號後面直接接 `/`），會被判成「沒交代」。閘會擋下所以不會誤放行，但會讓領導白跑一次。建議錨定改成 `/ *` 或 ` */ *`，05 加一條這種寫法照樣通過的測試。
5. AC2 的閘順序把「pane 已關」放在收斂檢查之前。未收斂時領導如果先試跑 `--gate1`，會先被叫去關 pane，一關續看就斷了（下一輪只能派替補）。建議 pane 閘的 die 訊息加一句：未收斂時不要關，先 `--recheck`。或者在 AC5 寫明「收斂前不要試跑 `--gate1`」。順序是契約內容，要改的話照「動它要先 ESCALATE」走。
6. AC4(b) 的替補 kind「取自 spawned 行的 `(<kind>)`」：token 可能是 `(claude,prompt-failed)`，要寫明取逗號前的部分。
7. AC4(b) 沒寫 pane 在 `.panes` 裡、`dk-msg` 卻送不出（agent 已經退出）的情況，該改派替補還是 die，並提示先 `dk-wave-close --agent`？建議寫明是後者。
8. 續看 reviewer 的 state 檔 `report:` 欄還指著第 1 輪的報告路徑。建議複看範本要求每輪把 `report:` 改成 `.r<N>.report.md`，接手的人才找得到。
9. CHANGELOG 的測試條數由 backend-docs 在第 1 波填，之後如果開修復波加了測試就會過期。建議在 backend-docs 的完成條件或結案時重填一次。

## 測試
本角色只讀、不跑會寫入的指令，所以沒有跑測試套件。核對靠以下唯讀指令：`grep -n gate1 .dkbo/bin/dk-task-new`、`cat .dkbo/bin/dk-brief-review`、`sed -n 30,86p .dkbo/lib/review.sh`、`grep -ln gate1 tests/unit/*.bats` 加上逐檔 grep brief-review 與 gate1、`sed -n 150,195p tests/unit/05_task_new.bats`、`grep -n 'TIMEOUT|status: done' .dkbo/bin/dk-watch`、`grep -rn '第 6 步' …`。結果都寫在上面各段（例如 05 的 6 條 gate1 測試照新定義推一次結果不變；dk-watch 對已經 done 的 reviewer 會跳過，`[TASK]` 送到時會重新武裝逾時，所以續看期間閒置不會被誤判逾時）。

## 結論
要改 3 處
