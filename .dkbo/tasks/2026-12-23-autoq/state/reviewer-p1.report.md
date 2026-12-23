# reviewer-p1 報告（計畫審查）
標【必改】的才算進結論的條數。除了兩份指定文件，另外唯讀查了現行腳本，用來確認 brief 引用的既有行為；沒有跑測試。

## 需求覆蓋
已接住：一批接一批、失敗就停（AC5）；低風險由腳本判斷且預設關閉（AC7）；編號清單、「1A 3B」、授權只收原話（AC1、AC2）；結案方式開工時定案（AC8）；不停工記一條（AC8 run 篇）。CEO 層與第 2、3 項明列不做，符合 request。

1. 【必改】**有幾種「停下來等人」不會進待決清單**（request「要人決定的都進同一份清單，人一次回完」；brief AC7、AC5、AC8 plan 篇）
   - AC7 只在「既有的閘全部過了」之後才產生 `gate1-held`。但計畫審查沒收斂時，既有的閘會先 exit 1（`.dkbo/bin/dk-task-new:67-81`）；到 4 輪上限還有必改時，現行規則是停下來由人決定（`.dkbo/lib/review.sh:215-220`）。佇列任務走到這裡沒有 `gate1-held`、沒有待決項，執行器會等到 6 小時逾時，再停掉整個佇列。(c) 的「必改 0」也因此幾乎永遠不會是 held 的原因。
   - 執行階段同類：`dk-task-close --auto` 的 exit 4、exit 5（主樹有會被覆蓋的本地變更）不寫 `auto-declined:`（`.dkbo/bin/dk-task-close:487,514`）；run 篇「brief 壞到只能猜」停在關卡③也沒有記號。AC5 一樣只能等逾時。
   - 建議：AC7 寫明「佇列任務到達審查上限仍未收斂」由 `--gate1 --auto` 記 `gate1-held`、建待決項、exit 6（未到上限仍 exit 1，叫領導續審）；並寫明人 grant 後走 `--gate1 --over-cap "<原話>"`，因為不帶旗標的 `--gate1` 在這情況過不了。AC5 的 `stopped` 條件加上 `task-close merge-failed`、`task-close local-changes`。AC8 run 篇寫明佇列任務停在關卡③前要先 `dk-pending add`。

2. 【必改】**人答覆之後的動作沒有寫完，「不同意」沒有路**（request 第 2 節「分送回各領導」；brief AC2、AC5、AC8）
   - `drop` 只說「撤掉一項」，沒有 process 行，也不通知領導。auth 項不收代號，所以人要拒絕只能 `drop`；結果 held 的規劃領導永遠不知道，tab 一直留著。
   - `auto-declined` 的 auth 項被 `grant` 後，沒有一處寫領導該做什麼（重跑不帶 `--auto` 的 `dk-task-close`？）。AC7 只寫了關卡①那一種。
   - 建議：AC2 寫明 `drop` 對未結案任務也記 process 並通知領導（全域約束的 token 清單與共用契約要同步加）；AC8 用一張小表寫清 held／auto-declined 各自在 grant、drop 後跑哪個指令。

3. 【必改】**佇列這一側沒有守住授權**（request「人事先授權的批次」「agent 之間的訊息一律不算授權」；brief AC4、AC5、AC7(b)）
   - AC2 擋了員工 pane 執行 `answer`／`grant`／`drop`，但 `dk-queue start "<原話>"` 才是自動過關卡①與自動合併的授權來源，AC4、AC5 都沒擋 `DK_AGENT` 非空的呼叫者。
   - AC7(b) 只要求「佇列有人的原話」。`start` 之後才 `add` 的項目也吃同一句話，任何 agent 都能把題目塞進已授權的佇列。
   - 建議：`dk-queue add`／`remove`／`start`／`stop` 在 `DK_AGENT` 非空時 exit 2；(b) 改成「該項在最近一次 `start` 時已在佇列裡」，之後加入的要再 `start` 一次才算授權（執行器已在跑時也要更新原話與涵蓋範圍，現在寫的是印出來就 exit 0）。若刻意讓後加的沿用，請記 ruling。

4. 【必改】**人的那句話叫不起這個 skill**（request 第一句「例如我會說，開始自動修 issue」；brief AC8）
   - AC8 要求 frontmatter「比照其他篇」，而其他篇的 description 是「只在使用者明確要求啟動 dkbo 團隊流程（或明確指名本篇）時使用」；`ENTRY.md` 又叫一般 session 不要自己讀規範檔。照抄的話，人說「開始自動修 issue」會被當成一般請求。
   - 建議：AC8 寫明 description 要列出「開始自動修 issue」這類說法，`ENTRY.md` 加 `/dkbo-auto` 一行與同樣的說法，`25_docs_autoq` 斷言兩處都有。

## 驗收標準可驗證性
AC1、AC3、AC4、AC6、AC7、AC10 可以明確判定。

5. 【必改】**AC5 的狀態機在執行器結束後自相矛盾**
   - 結束條件是「沒有 `queued` 也沒有在跑的」，held 不算在內。最常見的情況是整批跑完、剩 held 等人，執行器已結束；人之後才 grant，就沒有人把它更新成 `merged`，AC6 的「交棒後關規劃 tab」也沒有人做。
   - held 被放行時若另一項正在 `running`，兩項就同時跑，與「同時只跑一項」衝突。AC5 只管「放行後不開新的」，沒說這種重疊允不允許。
   - `stopped` 之後再 `start` 怎麼辦沒寫：跳過它取下一個 `queued`，還是要先處理？人事後合併了 `stopped` 的任務，狀態更不更新？
   - 可驗證的改寫：「①`dk-queue list` 與 `start` 執行時，先依 process.md 對帳 `held`／`stopped` 項，已合併的改成 `merged`，不需要執行器在跑；②held 放行後狀態改成 `running`，逾時從放行起算；當下另有一項在跑時〈允許重疊／等它合併才交棒，擇一〉；③規劃 tab 由〈誰〉關，執行器不在時也要成立；④有 `stopped` 項時 `start` 〈跳過它續跑／拒絕並印原因，擇一〉。」AC9 加一段：執行器已結束後才 grant 並合併，斷言最後是 `merged`。

- AC8（不列必改）：多數內容只能靠人讀。建議列出 `25_docs_autoq` 至少要斷言的字串，否則「AC8 過」沒有共同判準。

## 檔案所有權
- 三位的可改範圍沒有重疊。AC1–AC9 要新增或修改的檔都有擁有者；settings 鍵數的斷言在 `23_leader_kind.bats`，已劃給 backend-queue。
- `dk-brief-check` 列出的「引用了但沒人擁有」都是 WARN；新增設定鍵與函式照理不影響它們，碰到再 ESCALATE 即可。若採納第 1 點，靠 process 既有的行就能判斷，不必動 `dk-task-close`。
- 獨佔資源留空可接受：測試用假 herdr。真正互搶的是 CPU，見下段。

## 波次切法
6. 【必改】**backend-queue 要等 backend-pending，但交接沒寫**（波次表第 1、2 列；AC9；全域約束最後一條）
   - AC9 明寫 `dk-pending` 用真的腳本、不用替身，AC7 也要呼叫它，所以 backend-queue 在 `dk-pending` 完成前過不了 AC9。全域約束只叫兩位通知 backend-docs，沒有叫 backend-pending 通知 backend-queue。
   - 建議：寫明 backend-pending 交件後也前景送 `[DONE]` 給 backend-queue，後者收到才跑 AC9 與完整測試；在那之前可照共用契約用替身開發。
   - 同時寫明 backend-docs 的 `25_docs_autoq.bats` 未完成時，另兩位的完整測試會看到它紅，這種紅怎麼處理。否則兩位因 AC10 交不了件，backend-docs 又在等他們，會互等。

- 單波本身合理，契約都有擁有者。工作量不均已有 ruling，不再提。

## Minor
- AC2 通知領導：`dk-msg` 內文上限 200 字元，超過直接 exit 2（`.dkbo/bin/dk-msg`）。題目加原話很容易超過，背景執行又看不到錯。寫明通知只帶編號與「見 process.md」。
- AC7 本倉的 `DK_GATE1_HOLD` 仍含 `.dkbo/roles/**`，與 request「改規則檔就停要排除 dkbo 自己這個倉」不完全一致；若是刻意保守，補一條 ruling。
- AC7(f) 的 `dk_glob_overlap` 只認字面相等與 `/**` 前綴（`.dkbo/lib/ownership.sh:39-48`），`.dkbo/P*.md` 對 `.dkbo/PROTOCOL.md` 判成不重疊。建議可改 glob 含 `/**` 以外的萬用字元時一律 held。
- AC7 重跑 `--gate1 --auto` 仍不成立時會再建一條待決項；寫明同一任務已有未決的就不重建。
- AC5「開不起領導」時任務資料夾可能還沒建，`dk-pending add --task` 要的資料夾名不存在；寫明記 `-`、題目帶短名。
- AC2 擋不住領導 pane 自己 grant（領導的 `DK_AGENT` 是空的），只能靠文件；AC8 ⑤ 建議點名「規劃與執行領導不得自己 grant」。
- `LEADER.md` 寫三個階段「不互相自動跳轉」、plan 篇寫「不要自己接著」；佇列任務是例外，AC8 應要求兩處都改，免得規則互相打架。
- request 說的是「同一任務連兩次 review 失敗」，AC8 寫成「同一 bug 熔斷時」。範圍較窄，建議照 run 篇熔斷器的三種情況全部記。

## 測試
不適用: 計畫審查，沒有程式改動。只唯讀讀碼並跑了一次 `dk-brief-check`（輸出只看了末 20 行，都是 WARN）。

## 結論
要改 6 處
