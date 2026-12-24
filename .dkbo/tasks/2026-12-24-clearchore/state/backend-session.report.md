# clearchore-backend-session 報告（波 1）
## 做了什麼
- AC1 `bin/dk-resume`：任務沒有 `.panes`（已結案）時照印看板，不改綁定、不叫守望、不寫任何檔，守望那行印 `watch: 已結案`。帶不帶參數都適用。進行中的任務走原路。
- AC2 `hooks/dk-session`＋`hooks/claude-leader.settings.json`：掛 `SessionStart`、`Stop`。三個 kind 新增 `kind_leader_args`（codex、agy 回空），`dk-leader` 對規劃與執行領導都帶。
  - 看板超過 9000 字元：先把 brief 換成路徑；仍超過就只留倉庫、本波、最後 3 條裁定、最後 8 則未處理訊息、各 state 的 status 行，並寫明用 `dk-resume` 看全文。
  - 看板最多等 1.5 秒，逾時連子行程一起收掉，改印身分、規範與「自己先跑 dk-resume」。不依賴 `timeout` 指令。
- AC3：`clear` 之後由脫離的背景行程等 pane 閒下來再送一則；以 session id 去重；等的時候又清一次，舊的那則不送；送不到記進 `.sessions/<任務>.watch.log`。
- AC4：讀對話檔尾端 256 KB（找不到才讀 4 MB）最後一則有用量的 assistant。每多 100000 是從上次提醒時的長度起算。
- 設定鍵 `DK_CTX_WARN="150000"`（本倉與 seed）、`install.sh` 補執行權限、shellcheck 清單（`37` 與 `ci.yml`）。

## 測試
### 紅
AC2–AC4，實作前在 worktree：
```
$ tests/run.sh tests/unit/47_session_hook.bats
not ok 1 … not ok 21（21 條全紅；47_session_hook.bats: line 15: …/.dkbo/hooks/dk-session: No such file or directory）
```
AC1，實作前：
```
$ tests/run.sh tests/unit/10_resume.bats
not ok 22 clearchore AC1: 已結案任務照印看板，不寫任何檔、不改綁定、不叫回守望
#   `printf '%s\n' "$output" | grep -qx 'watch: 已結案'' failed
```
接線與設定（事後補取紅：`git archive f2e7b39` 解到 scratchpad，只換上新的測試檔）：
```
$ tests/run.sh tests/unit/03_kinds.bats tests/unit/14_install.bats tests/unit/23_leader_kind.bats
not ok 28 kind_leader_args …（command not found）、not ok 43 install.sh 的 chmod …、not ok 47 dk-leader --kind …、not ok 50 settings.env …、not ok 54 DK_CTX_WARN …
$ tests/run.sh tests/unit/13_leader.bats tests/unit/46_title.bats tests/unit/10_resume.bats
not ok 1、7（13_leader 的 agent start 參數）、not ok 74（46_title 的 argv）、not ok 102（AC1）
```
### 綠
```
$ tests/run.sh tests/unit/47_session_hook.bats
1..21，21 條全 ok
$ tests/run.sh tests/unit/{03_kinds,14_install,23_leader_kind,10_resume,37_shellcheck}.bats
86 條全 ok（37 沒有 skip）
$ tests/run.sh tests/unit/{13_leader,46_title,44_queue,40_guard}.bats
108 條全 ok
```
### 完整測試
`tests/run.sh` 全部 55 個檔分三份並行跑（每檔恰好一次），共 1421 條：1420 ok、1 紅、0 skip。
- 紅的是 `35_test_hygiene`「沒有 ! 開頭的否定述句」，原因是我在 `47_session_hook.bats` 的等待迴圈寫了 `! grep`。改成 `until` 後重跑 `35`（5／5）與 `47`（21／21）全綠。
- 這次修正只動那一行測試，沒有再重跑整套；修正後的全套由 backend-docs 與 wave-close 跑。

### 返工 1（reviewer-a Minor 3：輸出含換行可能 9001 字元）
根因：上限比的是補換行之前的長度，`printf '%s\n'` 再加 1。`MAX` 改成 8999，留 1 個給結尾換行；沒截與硬截兩條路都涵蓋。
紅：`tests/run.sh -f '9000 的上限' tests/unit/47_session_hook.bats` → `not ok 1 …（line 118，9001 字元沒有被截）`
綠：同一條指令 → `ok 1`。照指示只重跑 `47`（22／22）、`35`（5／5）、`37`（8／8，沒有 skip），沒有跑完整測試。

## 自我審查
- 既有測試改了 4 處逐字比對的領導啟動參數（加 `--settings …`）與 `settings.env` 的鍵數 17→18，都是跟著新行為更新，沒有刪或放寬。
- hook 只取事件名、source、session id、對話檔路徑與用量數字；測試確認對話內容不在 `.sessions/` 與 herdr 呼叫裡。session id 先過字元白名單才當檔名。
- 記不下提醒紀錄（`.sessions/` 不能寫）或沒有 session id 時就不提醒，避免每一輪都跳。
- 沒有做：README 兩份的 shellcheck 清單由 backend-docs 改（已改好）。

## 疑慮
- 真的 `/clear`、真的 hook 觸發沒有驗，只用假 herdr 與手寫的輸入 JSON。升級前就在跑的領導要重新起過才有這個 hook。
- 看板逾時被中止時，若 `dk-watch --ensure` 剛好起了守望、還沒把 pid 寫進 `.task.env`，會多一隻守望。窗口很短，沒有特別處理。
- 還沒交棒的任務，`dk-resume` 看板第二行仍寫「執行規範是 run 篇」（既有行為，沒動）；hook 自己印的規範是 plan 篇，在它前面。
- 壓縮（compact）之後對話變短、session id 若不變，要再比上次提醒多 100000 才會再提醒，這是照 AC 字面做的。
