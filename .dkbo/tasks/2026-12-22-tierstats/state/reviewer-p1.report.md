# tierstats-reviewer-p1 報告（計畫審查）
除切片指定的兩份外，為了不寫猜測，唯讀查過 `dk-spawn`、`dk-msg`、`dk-process`、`lib/brief.sh`、`roles/`、`templates/brief.md`、四份夾具與 process.md 的 ruling。標 **[必改]** 的計入結論。

## 需求覆蓋
request 的 AC1–AC9 與提案範圍 1–3 在 brief 都有對應；四個設計題與 `trial:` 的取捨已由領導代決並記 ruling，與人「一次跑到完」的指示相容。沒有整段漏接，但席次定義有兩個洞會讓通過率失真：

1. **[必改] 「待命」成員沒有處理（名詞「席次」「首次通過」、AC2 的 dk-msg、AC3、AC4）**
   - brief 的席次是「group=dev 的成員在一波裡算一席」，全文沒提型態 `待命`（波次表說明寫「只修 qa 回報的 BUG」）。待命成員沒有首次交付，照現在的定義：qa 沒找到問題 → 算一席「首次通過」，灌高通過率；qa 找到問題 → 算「沒通過」，扣在沒做那份工作的席次上，模型與檔位也可能不同。
   - 建議改寫：「席次不含該波型態為 `待命` 的成員；`dk-metrics` 用任務 `brief.md` 的波次表判斷（`lib/brief.sh` 已有 `dk_brief_wave_standby`），brief 讀不到就當沒有待命。待命成員的 `rework` 照記，歸入『對不上席次的返工行』。」AC3 補一條：同波一位實作、一位待命，待命者有 `rework N x qa` → 表裡只有實作那一席。
   - 全域約束只禁止讀角色檔與 kinds，讀 brief 不牴觸。

2. **[必改] pm 的排除條件和契約對不上（名詞「席次」、AC2、契約「模型行」）**
   - 名詞段寫「不含 pm」，但 `roles/pm.md` 是 `group: dev`，模型行也會記 `dev`；AC5 只替舊任務按名字濾 pm。照字面做，有模型行的 pm 會被算成一席。
   - 建議改寫：「席次＝模型行 group 是 `dev`，且成員名不是 `pm`、不以 `pm-` 開頭；舊任務同一條名字規則。」AC5 的濾名清單補 `pm-`；AC3 補一條有模型行的 pm 不成列。AC2 寫明 qa→pm 的 `[BUG]` 記不記（建議不記）。

## 驗收標準可驗證性
- AC1：可驗證。`agent start` 失敗與 `prompt-failed` 兩條路徑和現況 `dk-spawn` 相符。
- AC2：可驗證，除上面 pm 那點。
- AC3、AC4：可驗證，除上面席次定義。
- **[必改] AC5：未記錄模型的席次怎麼進 `--all`，寫法互相矛盾**
  - AC4 與名詞段的席次限「已結波、有模型行」，AC5 說未記錄的「席次照數」，沒說未結波算不算。契約「席次表」判定順序又是 未記錄 → 進行中，單一任務表看不出未結波。這些列的「只改 Minor」「待歸屬」兩欄印什麼也沒寫。兩種實作都能宣稱通過；AC6 的四份夾具全是已結波，抓不出差別。
  - 建議改寫：「未記錄的席次在 `--all` 只數已結波的；首次通過、通過率、只改 Minor、待歸屬四欄一律印 `—`；席次 < 20 時備註仍只印 `未記錄模型`。」再補一條 heredoc：舊格式、未結波 → `--all` 不計。
- AC6：可驗證。我照夾具的 spawn、wave-open、wave-close 行重數，四份人數都與 brief 相同（highfix L1/M1、flowgap L1/M3、tasktab M7、autofinish L1/M2）。
- AC7：可驗證（逐支列比對式＋一條實測）。
- AC8：斷言偏弱，見 Minor 3。
- AC9：可驗證。

## 檔案所有權
無必改項。
- 三人的可改欄沒有重疊；AC 點名要改的檔都有擁有者；獨佔資源欄留空合理。
- `trial:` 在 `.dkbo`（tasks 除外）、tests、頂層 README 只出現在 run SKILL 與 `kinds/claude.sh`（三處），都歸 backend-docs，沒有既有測試引用它。

## 波次切法
單波、三人並行可行：兩端靠行格式契約隔開，契約都有擁有者；backend-docs 只有最後跑完整測試與填條數要等另外兩人，全域約束已寫明交接方式。

- **[必改] 沒有任何一條 AC 把記錄端與統計端接起來（波 1 的 backend-record／backend-metrics 兩列、AC6）**
  - backend-record 測自己寫出的行，backend-metrics 用 heredoc 測自己讀的行，兩邊各綠也可能對不上（欄序、行尾 `resume`／`handoff`、agent 前綴）。全域約束又寫明本任務不會有真實數據，結案時不會有人發現；下一個任務才會看到席次全是「未記錄」。
  - 建議：AC9 或新的一條加「端到端：用假 herdr 實際跑 `dk-spawn`、`dk-process "rework …"`、qa 的 `dk-msg "[BUG] …"`，再跑 `dk-metrics`，斷言模型、來源欄與結果」。擁有者給 backend-docs（本來就等兩人 `[DONE]`，可放 `25_docs_tierstats.bats`），不必多開一波。

## Minor
1. 名詞「待歸屬」(a)：該波只要有一條 `rework N … important` 就全部解除。兩位成員各有 Important、領導只記了一位時，另一位仍是假的「通過」。brief 說「不讓漏記變成假的通過」，實際只擋得住整波全漏；建議在 AC8 的定義裡照實寫出這個限制。
2. 名詞「待歸屬」：同一波裡「沒通過」的席次留在分母，其餘移出，漏記多時通過率會偏低。表上有待歸屬欄看得出來，建議 `.dkbo/README.md` 補一句「待歸屬 > 0 時先補記再看比率」。
3. AC8：run SKILL 的斷言只查 `rework`、`待歸屬`、`首次通過率`，只寫一處也會過。建議加查「故障」段的 `tests`，以及第 4 步的 `important`、`minor`、`none`。
4. 名詞「席次的模型」與契約「席次表」的返工分配都看 process 的行序，而 AC8 允許結案前補記 `rework`。補記的行排在 resume／handoff 之後，模型會取到換過的那個，返工會分到接手席。建議註明「補記的行以寫入順序為準」是已知限制。
5. 契約「模型行」波號為 `-` 時：沒寫 `dk-metrics` 怎麼處理。建議名詞段補「波號 `-` 的行不成席」。
6. 所有權表給了 backend-metrics `tests/fixtures/README.md`，但沒有 AC 說要改什麼；建議 AC6 補一句「席次人數補進該表」。

## 測試
不適用: 計畫審查，唯讀；沒有跑任何測試，只做了 grep 與讀檔。

## 結論
要改 4 處
