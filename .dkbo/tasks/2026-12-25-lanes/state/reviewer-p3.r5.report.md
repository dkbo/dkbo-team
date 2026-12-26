# lanes-reviewer-p3 報告（計畫審查第 5 輪）

## 需求覆蓋
沒有漏掉的需求，必改 0。
- 提案 1（自動分小中大、一句話講級別與原因、人可以改、拿不準選高）→ AC1、AC7、AC10 與「級別的判斷規則」。
- 提案 2（grill 六點，佇列與 BOSS 不啟用）→ AC11。
- 提案 3（每條驗收標準寫檢查方法、能用數字就用數字）→ AC2、範本。
- 提案 4（預設審 1 次、第 2 次只複查改過的、第 3 次預設省略）→ AC4、AC5、AC6、AC12。
- 「還沒定」六項：第 2 輪仍有必改的收尾 → AC6、AC12；級別寫哪、誰守、改級別怎麼記 → AC1、AC7、AC10；佇列與 BOSS 不變鬆 → 全域約束、AC5、AC6；舊任務與統計 → AC3、全域約束；缺檢查方法是擋或警告 → AC2；行數與越短越好 → AC13。
- 2026-12-26 的 8 點：1、8 → 全域約束；2 → 判斷規則第 1、2 條與 AC8、AC10；3 → AC13；4 → 「測試閘」段（退回選定的組並寫了原因，符合該點的但書）；5 → 本輪；6 → 名詞段、AC3、AC14；7 → AC10。

## 驗收標準可驗證性
AC1–AC16 都有明確的過或不過，必改 0。對照程式碼查過的前提：
- AC1：`dk_brief_finish` 是切到「三個連續空白」為止（`.dkbo/lib/brief.sh:25`），同一切法不會把 `中（人指定）` 切掉。
- AC3：`dk-metrics` 的 `level`／`S_level` 確實已被審查等級占用，brief 的提醒正確。
- AC6：放行時序與現有閘相容；「有效輪」用現有的 `dk_brief_tally`，沒有另立定義。
- AC7：`level` 記在 `gate1-auto`、`over-cap`、`gate1 approved` 之前，不會打斷既有測試查的相鄰順序（`05_task_new.bats:377`、`44_queue.bats:234`）。
- AC13：三檔現在合計實測 18089 bytes，與上限相同；要加的字得靠刪減換，做不到有 ESCALATE 出口。

## 檔案所有權
三位的可改檔沒有重疊，每條 AC 要動的檔都有人擁有，獨佔資源不需要填。必改 0。
- 移走的六個詞由 `25_docs_clearchore.bats` 斷言，已劃給 backend-docs。
- 其他斷言 plan、brain、LEADER 文字而不在任何人名下的檔（`25_docs_autoq`、`25_docs_parallel`、`25_docs_wsrepo`、`25_docs_shipci`、`25_docs_prflow`、`25_docs_boss`、`25_docs_tier`），驗的都不是本任務要改掉的規則，見 Minor 2。

## 波次切法
1 波 3 位合理，必改 0。backend-gate 等的只有 `dk_brief_level`，契約已定形狀並要求先交；`level` 行與 `settled` 行也有擁有者與固定形狀，backend-check 可以照形狀先寫測試。backend-docs 最後要等另兩位的測試條數，AC14 已寫明怎麼通知。

前幾輪必改核對：
| 必改 | 現在的 brief | 判定 |
|---|---|---|
| r1-1 中的簡短計畫沒有 AC | AC10 | 解決 |
| r1-2 與「人指定」衝突 | AC1 只 WARN、AC8 只進 Minor，一致 | 解決 |
| r1-3 佇列不帶 `--auto` 的漏洞 | AC6 以 `dk_queue_dir` 判，兩種跑法各一條測試 | 解決 |
| r1-4 改動大小漏級別與約束 | 腳本判定依使用者決定拿掉；AC12 有領導的判斷依據，級別改動在關卡①給人看 | 由人決定，不重提 |
| r1-5 改用有效輪 | 名詞段、AC5、AC6 (1) | 解決 |
| r3-1 `25_docs_clearchore.bats` 沒人擁有 | 所有權表已列，AC10 寫明改到 `LEADER.md` 驗 | 解決；r4 的用字問題也已拆成兩個詞 |

這次因接上 `beta` 而改的地方（引用 `dk-tier`、改稱流程級別、AC13 上限、測試閘、交付方式）沒有引出新的必改。

## Minor
1. AC8（給 backend-gate）：`28_brief_review.bats:233` 把第 1 輪切片跟「用固定幾個鍵 render 範本」的結果逐字比對，而 `dk_render` 會原樣留下沒給值的 `{{…}}`。在 `brief-reviewer-plan.md` 加新的占位符，這條既有測試就會紅，又不准改斷言。級別那句要在 render 之後由腳本插入，不要放進範本。
2. AC10、AC12（給 backend-docs）：`25_docs_autoq`、`25_docs_parallel`、`28_brief_review.bats:99` 等不歸他的檔，釘住了 plan 篇與 `LEADER.md` 的一些字句（例如「不互相自動跳轉」那行要含「佇列任務」、「WARN 並跑」、「接主分支後測試一次就綠」、第 4、5 步的編號）。為 AC13 刪字時要保留它們；測試閘涵蓋這幾個檔，刪錯會當場紅。
3. AC5（給 backend-gate）：`dk_render` 依序逐鍵取代，先放進去的 diff 若含 `{{REPORT}}` 這類字樣會被後面的鍵再換掉。diff 那個鍵放最後一個傳。
4. AC14：`.dkbo/README.md:137` 說雜務「派一位員工或給你三選一」，`.dkbo/README.md:196` 另抄了一份「原因清楚、同一模組、三處以內」。判成小就直接派之後，前一句過時；後一句是 `LEADER.md` 之外的第二份規則。建議 AC14 的改寫範圍加上這兩句。
5. AC13：現在就剛好在上限，LEADER 要放判斷規則、plan 要放 grill 與收尾，ESCALATE 的機會高。領導先想好可放寬多少，免得 backend-docs 停下來等。

## 測試
不適用：計畫審查，沒有改程式，也沒有跑 bats。唯讀對照程式碼與測試斷言，並用 `wc -c` 量三個規則檔（18089）。Minor 1 的「會紅」是讀斷言與 `dk_render` 推得，不是實跑。測試閘段「會選到 51 個檔」「11_chore 未改動就紅」沒有重驗。

## 結論
可以開工
