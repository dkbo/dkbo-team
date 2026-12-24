# titlerc-reviewer-p1 報告（計畫審查）
標「必改 n」的是開工前要改的；其餘是建議。除了 request 與 brief，另外唯讀看了現行腳本，用來核對 brief 對現況的描述；標「查證」的是讀碼所得，沒有實跑。

## 需求覆蓋
| request 的要求 | brief | 判定 |
|---|---|---|
| tab 改名、「產品・任務・狀態」、自動更新 | AC1、AC2 | 任務 tab ✅；規劃 tab ❌（必改 1） |
| session 標題與 RC 名稱一致 | AC4、AC5 | ✅ 少了狀態，原因與裁定在 request「領導查到的事實」與 process.md |
| 手動改過的不覆蓋 | AC2、AC3 | ⚠ 有寫，但判定法會誤判（必改 3） |
| 註冊名 `leader-<短名>` 不動 | 全域約束 | ✅ |
| 可以直接 rename | AC3 | ✅ |
| 執行中的 lead 開 RC；規劃 lead 與員工不開 | AC5 | ✅ |
| 每個產品有開關、預設開 | AC5 | ✅ 新裝預設開；升級的既有專案預設關，與原話有出入，已有裁定 |
| BOSS 開 RC | 「不做」段 | ✅ 屬第 4 個任務 |

**必改 1：規劃 tab 永遠停在「計畫中」，等人時也不變（AC2 最後一句、名詞段「狀態」）。**
- 名詞段把 `gate1-held` 列為「等你決定」，但那時還沒交棒、`DK_TASK_TAB` 是空的，AC2 只更新 `DK_TASK_TAB`。所以關卡①停下等人時，沒有任何 tab 會顯示「等你決定」，而這正是人最需要看到的時刻。
- 查證：佇列任務的規劃 tab id 已經存在佇列裡（`.dkbo/bin/dk-leader:210` 的 `dk_queue_set "$short" tab`），守望在 `dk-task-new` 就啟動了（`.dkbo/bin/dk-task-new:236`），做得到。
- 建議改寫 AC2：「未交棒時，佇列裡有規劃 tab id 的任務，守望用同一套規則更新那個 tab；`gate1-held` 後下一輪標題變成 `<產品>・<任務>・等你決定`，附測試。沒有記 id 的規劃 tab（非佇列）只在建立時命名，README 寫明。」若決定不做，要寫進「不做」段並告訴人。

## 驗收標準可驗證性
- AC1：狀態規則有漏洞（必改 2）。截短與淨化可驗證。
- AC2：「沒變不呼叫」「改過不覆蓋」可驗證，判定法要補（必改 3）。
- AC3：可驗證。
- AC4：可驗證，以參數個數與內容斷言，寫得好。
- AC5：帶不帶旗標可驗證；失敗訊息的觸發條件不夠（必改 4）。
- AC6、AC7：可驗證。

**必改 2：狀態推導有幾種情況會顯示錯的狀態（名詞段「狀態」、AC1）。**
- `auto-declined:` 之後「沒有合併」就一直是「等你決定」。人決定開修復波後，整個修復波仍顯示「等你決定」，看不到 `波<N>`。應改成「之後沒有合併、也沒有新的 `wave-open`」。
- 「依 process 的 `task-close` 行」太寬。查證：同一個行首還有 `task-close merge-failed`（`.dkbo/bin/dk-task-close:514`）與 `task-close local-changes:`（同檔 :487），兩者都沒有完成合併。應寫明只有 `merged`、`in-tree` 算已完成，`abandoned:` 算已放棄；`merge-failed`、`local-changes`、`merge-conflict` 之後沒有成功結案的，建議算「等你決定」。
- 審查只等 `verdict`，漏了 `review <N> skipped:`。派出後改記 skipped 的波，會一直顯示「審查」。
- 「已交棒」沒寫看哪個事實。建議指定 process 的 `handoff run-leader` 行（`.dkbo/bin/dk-leader:198`）。
- 建議 AC1 加一句：「上列每一種各有一條測試，含『退回後又開修復波 → `波<N>`』與『merge-failed 不是已完成』。」

**必改 3：「與上次設的不同就視為人改過」會誤判，而且誤判後永久停止更新（AC2）。**
- 兩個寫入者：守望、`dk-task-close`、`dk-title` 都會改名並寫 `.sessions/title/`。一方已 rename、還沒寫記錄時，另一方讀到的 label 就「不同」。`dk-task-close` 的 cleanup 也會直接 kill 守望（同檔 :333），可能正好停在 rename 與寫記錄之間，最後一次「已完成」就不會更新。
- 沒有記錄時怎麼判沒寫。升級當下已在跑的任務，tab 是舊的 `dk/<短名>`，沒有記錄檔。
- herdr 若正規化 label（去空白、截長），讀回值會與送出值不同，第二次更新就被當成人改過。這點未實測。
- 建議改寫：「讀 label、rename、寫記錄在同一把鎖內完成；rename 前先記下將要設的值，目前 label 等於上次值或將設值都算 dkbo 設的；rename 失敗不得判為人改過。沒有記錄時，label 是 `dk/<短名>` 就接手，其他視為人改過。」並附三條測試：rename 後未完成記錄就中斷、沒有記錄、rename 失敗後下一輪重試。

**必改 4：RC 讓 lead 起不來時，提示不一定印得出來（AC5「啟動失敗」一句）。**
- 查證：`dk-leader --run` 有兩個失敗出口，`herdr agent start` 失敗（:194）與首段提示逾時（:199）。AC5 沒說是哪一個。CLI 起來後才因旗標退出，或卡在第一次的 RC 確認對話框時，較可能走第二個。
- 對話框這件事 request 已指出會「擋住啟動」，但 brief 只在 AC6 用文件提醒。seed 預設開，新機器第一次交棒就可能碰到，也與全域約束「RC 不得讓任務停下」相衝。
- 建議改寫：「有帶 RC 旗標時，`agent start` 失敗與首段提示失敗兩個出口都多印一句：可能是 CLI 不支援或卡在第一次的 RC 確認；先在這台機器手動打一次 `/rc`，或把 `DK_RC` 改成 0 再重跑。兩個出口各有測試，沒帶 RC 時不印。」並在約束裡註明：第一次確認對話框是已知例外。

## 檔案所有權
- 兩人沒有重疊；每條 AC 要動的檔都有人擁有；沒有獨佔資源要補。
- 會因 label 與 `--name` 改變而變紅的測試，搜尋到的是 13、23、44，加上 03 的 kind 介面，都在 backend-title 名下。
- `dk_utf8_trunc` 在 `.dkbo/lib/kinds.sh`，沒有人擁有；只是呼叫，不必改檔，不成問題。
- `dk-spawn`、`dk-chore` 也用 `kind_session_args`，但不在所有權內。見 Minor 1。

## 波次切法
- 一波兩人合理：docs 靠共用契約先寫，收到 title 的 `[DONE]` 才核對並跑完整測試，約束段有寫。
- 三個契約都有擁有者，形狀足夠 docs 先動筆。
- backend-title 一人包 AC1–AC5，量偏重；但都集中在 `dk-leader` 與同一支 lib，拆開會搶檔，維持即可。

## Minor
1. AC4：寫明 `kind_session_args` 的輸出要與現在相容，或規定 `dk-leader` 怎麼把它變成陣列；`dk-spawn`、`dk-chore` 仍以字串接上再斷詞（`.dkbo/bin/dk-spawn:81`、`.dkbo/bin/dk-chore:24`）。
2. AC1／AC2／AC4：`dk_title_make` 只收任務資料夾，但規劃領導的 tab 與 session 是在 `dk-task-new` 建資料夾之前命名的。要補一個只收產品與任務名的形式。
3. AC2：「以及 `--auto` 退回時……（那時守望會退出）」與現況不符，退回時不會 cleanup，守望還在（`.dkbo/bin/dk-task-close:186`）。當場更新一次無妨，理由要改。
4. AC2：補一句「`DK_TASK_TAB` 是空的就不呼叫 herdr」。
5. AC3 寫 `dk-title`（不帶參數），契約表寫 `dk-title [<短名>]`，兩處統一。
6. AC1：產品名加狀態本身就超過 60 字元時怎麼辦沒寫，建議任務名至少留 1 個字元加 `…`，允許超長。
7. 兩個與人原話的出入（狀態只在 tab、升級的專案 RC 預設關）請寫進結案 report.md，因為關卡①由領導代過，人不會先看到 brief。

## 結論
要改 4 處

## 測試
不適用：計畫審查，沒有改程式，也沒有跑測試；只用唯讀的 `cat`、`grep`、`sed -n` 核對。
