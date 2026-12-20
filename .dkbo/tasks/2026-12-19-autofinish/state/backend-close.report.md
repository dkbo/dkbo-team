# backend-close 報告（波 1）
## 做了什麼
- `.dkbo/bin/dk-task-close`
  - 參數改成迴圈解析：`--auto`、`--abandon "<原因>"`；兩個同時給 → `dk_die`（exit 1，先於任何副作用）。檔頭退出碼註解加上 6，並註明 3 只在不帶 `--auto` 時出現。
  - AC3 十個條件：`auto_check_scope`（①②；② 不成立直接退回、不再往下判）與 `auto_check_rest`（③–⑧、⑩）；⑨ 併在既有的合併預檢迴圈裡判。process.md 一律錨定 `^[^ ]+ <token>`；「段是 ok」由 `verdict_all_ok` 依 `/` 切段、每段要 `<別名>:` 且其後 `^ok([^A-Za-z0-9]|$)`。④ 取最後一條 `review task(\([^)]*\))? (verdict|skipped:)`，skipped 只認 `修復波` 開頭，或 `單波` 開頭且 wave-open 恰好一個波號。⑧ 用 `git rev-list --count DK_BASE..HEAD -- . ':(exclude)<rel>/tasks' ':(exclude)<rel>/decisions.md'`（空 commit 不算變動；legacy／沒有 DK_BASE 不成立）。⑩ 比最後一條 `commit <sha> wave N` 與 `git rev-parse DK_BRANCH` 的前綴；沒有這種行就要求 `DK_BASE..DK_BRANCH` 為 0。原因全部列出、以「；」分隔。
  - 執行順序：前置（report、pane、.repos、worktree 乾淨）→ fill_timeline／commit_memory（照舊，預檢需要記憶先進 git）→ ①② → ③–⑧⑩ → 合併預檢：本地變更照舊 exit 5（優先於所有退回原因、不寫 report、不記 auto-declined）；衝突加入 ⑨ → 有任何原因就退回。
  - AC4 `auto_decline`：記 `auto-declined: <原因>`（⑨ 時另記既有格式的 `merge-conflict <分支> repos: main`）、report 標題行下寫／取代 `⚠ 未自動合併：<原因>`、`herdr notification show "dkbo: <顯示名> 等你拍板" --body "<原因>"`（失敗不擋）、commit 記憶、stdout `auto-declined: <原因>`、exit 6。不合併、不刪 worktree／分支、不清 .sessions。
  - AC5 `set_summary_line`：每次合併成功（merged 與 in-tree，帶不帶 --auto）在 `結果：` 下一行寫 `摘要：<merged|in-tree> <sha>・自主裁定 N 條・遺留 M 條`；既有 `摘要：` 行先拿掉；沒有 `結果：` 行整份不動。成功時同時拿掉 `⚠ 未自動合併` 行。`--abandon` 路徑不碰。
  - AC6：`--auto` 合併成功發 `dkbo: <顯示名> 已自動合併 <sha>`；`DK_FINISH=merge-close` 且 `DK_TASK_TAB` 非空時，在最後一次 commit_memory 之前記 `task tab close scheduled <tab>`，stdout 印完後 `auto_close_tab` 用 setsid（沒有就 nohup）起 `sh -c 'sleep; herdr tab close'`，三條串流都導 /dev/null；這種情況 finish_note 不印。exit 4／5 走不到這裡。
- `.dkbo/templates/report.md`：`結果：` 行下加 `摘要：（由 dk-task-close 填入，不要手填）`。
- `tests/unit/12_task_close.bats`：新增 43 條（31→74）：會合併的 5 條＋⑦⑧反面各 1、會退回的照 AC4 逐條、⑨ 回 6、本地變更回 5、三條同時列出、退回後不帶 --auto 重跑合併且 ⚠ 消失、--auto＋--abandon、檔頭有 6、AC5 六條、AC6 五條（DELAY=0 輪詢 stub log；DELAY=2 斷言 <2 秒返回、之後才出現 tab close）。

## 測試
### 紅
實作前先寫完 43 條新測試，原本的 dk-task-close 下跑：
```
$ tests/run.sh tests/unit/12_task_close.bats
not ok 32 autofinish 合併: 單波（複看後 ok、整枝評議被單波取代）
not ok 33 autofinish 合併: 兩波、整枝評議一次全 ok
not ok 51 autofinish 退回⑥: tests skipped (no DK_TEST_CMD)
not ok 72 AC6: DK_FINISH=merge 不關 tab，照印那一句
1..74，39 條 not ok
```
沒有紅的 4 條是刻意的回歸守衛（舊碼本來就符合）：59「本地變更 → exit 5 不寫 report」、67「沒有結果：行不寫摘要」、68「--abandon 不寫摘要」、73「不帶 --auto 不關 tab」。74（exit 4 不關 tab）在初版紅，是夾具錯（commit-msg hook 連記憶 commit 都擋、暫存區讓預檢報本地變更 → exit 5）；改成只擋 `^task login` 訊息後，它也歸為守衛。
### 綠
```
$ tests/run.sh tests/unit/12_task_close.bats
ok 32 autofinish 合併: 單波（複看後 ok、整枝評議被單波取代）
ok 51 autofinish 退回⑥: tests skipped (no DK_TEST_CMD)
ok 60 autofinish 退回: 三條同時不成立時三條都列出、以；分隔
ok 71 AC6: 延遲關 tab 不卡呼叫端：DK_TAB_CLOSE_DELAY=2 時 2 秒內就返回
1..74，0 條 not ok
$ shellcheck .dkbo/bin/dk-task-close   → 無輸出（零警告）
$ tests/run.sh                          → 1..913，913 ok、0 not ok、0 skip（含 35_test_hygiene、37_shellcheck 實跑）
```
（完整測試跑的是共用 worktree 當下狀態，含 backend-brief／backend-docs 尚未結波的改動。輸出裡的 `sh: 0: getcwd() failed` 雜訊在改動前的紅燈輸出就有，不是這次引入的。）

## 自我審查
- 中途踩到一個 bug：④ 的 sed 把 `verdict`／`skipped:` 一起剝掉，導致合併路徑全部被判「沒有通過的整枝評議」；改成只剝 `review task(…)? ` 前綴後修好。
- `verdict_all_ok` 的 `local IFS=/` 只在函式裡生效；ok 後面的說明文字若自己含 `/`（例如 `ok (a/b)`）會被切成沒有別名的一段而判不 ok —— 按 AC 字面「依 / 切段」，屬從嚴方向。
- set -e 底下 auto_check_rest 每個可能非零的指令都有 `|| …` 收住，空 process.md／沒有 brief 都不會讓腳本中途死掉。
- 退回時照舊先跑 fill_timeline：report 的「## 時間」會填一份到退回當下的表，之後重跑合併會整段重算，不會留舊值。
- 本任務自己的結案仍是等人；新行為在本任務內不會生效（領導跑主樹腳本）。

## 疑慮
- ⑧ 用 `${DK_ROOT#"$DK_PROJECT_ROOT"/}` 算 .dkbo 相對路徑；若兩者一個走 symlink、一個走實體路徑，排除條件會失效（變成 .dkbo/tasks 的 commit 也算變動 → 從嚴退回，不會誤合併）。
- `herdr notification show` 的 `已自動合併` 沒有帶 `--body`；AC6 原文沒要求 body，照字面做。

## 修復輪 1（leader.fix1.md：Minor 1、2、4、7）
### 做了什麼
- Minor 1：`verdict_all_ok` 在段首 `<別名>: ok` 之後，再用 `(^|[^A-Za-z0-9_-])[A-Za-z0-9_-]+[[:space:]]*:` 檢查同段剩下的文字；又出現 `<別名>:` 就不算 ok（`a: ok, b: important 2`、`a: ok；b: important 2`）。從嚴方向：ok 後的說明文字若含 `x:` 這種寫法也會退回等人。
- Minor 2：參數迴圈的 `*)` 改成 `dk_die`（exit 1、訊息帶參數本身），在任何副作用之前。已 grep bin／lib／skills／文件／tests，沒有其他呼叫點帶別的參數。
- Minor 4：`dk_task_env` 之前 `unset DK_FINISH`，註解寫明理由（舊任務沒有這個鍵時不能吃環境繼承的值）。
- Minor 7：檔頭測試改比對 `6 --auto 退回等人` 全字樣；延遲測試改成 `DK_TAB_CLOSE_DELAY=8`、返回門檻 5 秒、`wait_stub` 加秒數參數，最多等 15 秒。
- 12_task_close 從 74 條增加到 77 條（+3）。
### 測試
#### 紅
```
$ tests/run.sh tests/unit/12_task_close.bats
not ok 75 Minor 1: 同一段 ok 之後又出現 <別名>: 就不是 ok（逗號、全形分號都算）
not ok 76 Minor 2: 未知參數 dk_die，不合併
not ok 77 Minor 4: .task.env 沒有 DK_FINISH 時不吃環境繼承的值
1..77
```
Minor 7 兩條是改寫測試本身，舊實作下就是綠的（行為沒變，只是斷言改成更硬、不受負載影響）。
#### 綠
```
$ tests/run.sh tests/unit/12_task_close.bats   → 1..77，0 not ok（含 ok 71 延遲測試、ok 75–77）
$ shellcheck .dkbo/bin/dk-task-close            → 零警告
$ tests/run.sh                                  → 1..916，0 not ok、0 skip
```
### 根因
- Minor 1：段只按 `/` 切開，段首符合 `ok` 就放行，沒有看同段後面還有沒有別的 reviewer。
- Minor 2：參數迴圈把不認得的參數直接 shift 掉。
- Minor 4：`dk_task_env` 是 source `.task.env`，鍵不存在時保留呼叫端環境的值。
