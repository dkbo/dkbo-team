# metrics 計畫審查 — reviewer-p1（第 2 輪複看）

request.md、brief.md 整份從頭重讀（行號照 `cat -n brief.md`），並核對第 1 輪修法有沒有引出新問題。

## 需求覆蓋
request「背景」七組問題（一次跑到完、noprompt、autofinish、計畫審查、審查與修復、時間、跨任務彙總）與「寫 brief 時要知道的事」各條，都有對應的全域約束、名詞或 AC，判斷同第 1 輪 ✅。上一輪唯一的缺口是第四組（計畫審查收斂得多快）沒有斷言，現在已由 brief.md:39 的名詞定義與 AC2（brief.md:44）的 round／報告 heredoc 接住 ✅。「不要求重現 6／28／47」與 guard 紀錄點的範圍，仍照 ruling 留給關卡①由人確認。

## 驗收標準可驗證性
- 第 1 輪必改 1：AC1 已改成讀 `highfix-messages.log`，所有權表（brief.md:54）也加了這個檔 ✅。來源檔我第 1 輪看過，不含下游專案名。
- 第 1 輪必改 2：AC2 的 heredoc 斷言 `1 4 p1`、`2 0 p1`、走勢逐字、總表 `計畫審查輪`＝2、`必改走勢` 去前綴；沒有 brief-review 行的任務這兩欄印 `—` ✅。我對照過 brloop brief 的名詞與 AC1：round 2 必改 0 仍算有效輪，有效輪數是 2；`必改數走勢：第1輪 4 → 第2輪 0` 這個字串與 brloop 契約逐字一致；報告「`## 結論` 下一行 `要改 4 處`」也在 brloop 的前綴比對範圍內。斷言與 brloop 的計法沒有衝突。
- 第 1 輪必改 3：改寫成「逐波 verdict 共 2／6 條，另有 `review task verdict` 1 條列在整枝評議那一列」，與真實紀錄相符，只剩一種讀法 ✅。
- Minor 2（AC3 改成 `時長` 欄）、Minor 3（AC4 唯讀目錄在 root 下 skip）、Minor 4 與 6（AC6 指定讀主樹、註明結案欄全空的原因）、Minor 5（AC5 加「送不到」會被墊高的說明）都已落實。AC6 寫的 `DK_ROOT=<主樹>/.dkbo`，與 `lib/common.sh:4` 的 DK_ROOT 指 `.dkbo` 目錄一致。`bin/*` 用 `dirname BASH_SOURCE` 載入同一棵樹的 lib，所以用 worktree 的腳本搭主樹的 DK_ROOT 不會混到兩棵樹的程式碼。
- 修法沒有引出必須改的新問題。有三處小瑕疵，列在 Minor 1–3。

## 檔案所有權
三位成員的可改欄仍沒有重疊。新加的 `tests/fixtures/highfix-messages.log` 在 backend-metrics 的可改欄，夾具目錄的只讀欄也涵蓋它 ✅。AC2 新增的 heredoc 任務與報告檔都在測試的暫存目錄裡造，不碰任何受版控的檔。獨佔資源欄 `—` 仍然合理。

## 波次切法
與第 1 輪相同：三人並行合理，三個契約都有擁有者，backend-docs 等另兩位的兩則 `[DONE]` 才跑全套 ✅。r1 Minor 1（brloop 函式名進共用契約）已記 ruling，改由執行領導在 brloop 合併後、`dk-wave-open` 之前補契約列並 `--refresh`，我接受。

## Minor
1. 波次表第 1 列（brief.md:70）仍寫「三個新夾具」，但所有權表現在有四個（tasktab-process、autofinish-process、flowgap-messages、highfix-messages）。順手改成「四個」，免得 dev 漏建 highfix 那份。
2. AC4（brief.md:46）把「`DK_TASK_DIR` 指向一個普通檔案」歸成「寫入失敗」，可是同一條 AC 前面已規定「不是目錄就不寫」：這個情況根本走不到寫入，測不到「寫失敗一律吞掉」那條路。唯讀目錄那條在 root 下 skip 之後，root 身分就完全沒測到吞錯。建議再加一個 root 也會真的寫失敗的情況：`DK_TASK_DIR` 是可寫目錄，但裡面預先 `mkdir guard.log`，讓 guard.log 本身是目錄，追加就會失敗。斷言照舊：exit 2，stderr 只有原本那一行。
3. 計畫審查的邊界情況：
   - (a) 有 brief-review 行、卻一個有效輪都沒有的任務（例如舊制只有 `p1: ok` 而報告不在），依 brief.md:39，`計畫審查輪` 會印 `0`。但 AC5 的文件句寫「升級前的任務一律算一輪」，兩者在這種情況下不一致。建議文件句改成「升級前的任務沿用 brloop 的舊制，整份算第 1 輪（該輪略過時記 0 個有效輪）」。
   - (b) AC3 彙總的「有效輪數分布」沒說 `—` 與 `0` 的任務要不要列進去，建議明寫（例如另起一行 `無計畫審查：<k> 個任務`）。
   - (c) AC1 `## 計畫審查` 遇到沒有 brief-review 行的任務要印什麼沒有寫，建議印一行 `—`。

## 結論
可以開工

## 測試
計畫審查不跑測試。本輪只讀核對了這些：重讀 brief 全文；比對 brloop brief 的名詞與 AC1，確認走勢字串與有效輪的定義；看 `lib/common.sh:4` 與 `bin/dk-timeline:4` 載入 lib 的方式，確認 AC6 的呼叫法；grep 舊任務的 `brief-review verdict` 行，確認舊制資料的形狀。
