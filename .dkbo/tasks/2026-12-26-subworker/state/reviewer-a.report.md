# subworker-reviewer-a 報告（整枝評議 task）

結論：Important 0 條，新的 Minor 1 條。累積 Minor 18 條：沒有必須在 merge 前修的。
分工是照驗收標準逐條核對。舊報告另存 `reviewer-a.w1／r2／w2.report.md`。

## 做了什麼
讀完 `waves/task.diff`（60 檔，含未 commit 的 3 檔），對照完整 brief。延後的 Minor 在暫存夾具重現，相關測試在 `/tmp` 副本整檔跑。
行號是 worktree 現況；跑完後比過，副本與 worktree 的內容一致。

## 規格合規
- ✅ AC1 選擇與凍結：`.dkbo/bin/dk-task-new:255`、`.dkbo/templates/task.env:11`、`.dkbo/lib/common.sh:112`。測試在 05、01。
- ✅ AC2 佇列固定 panes：`.dkbo/bin/dk-task-new:260`。05 測了印一行說明與明寫旗標 exit 1 兩種。
- ✅ AC3 只支援 Claude：(a) `.dkbo/bin/dk-task-new:264`；(b) `.dkbo/bin/dk-spawn:37`；(c) `.dkbo/lib/workers.sh:41`，由 `.dkbo/lib/review.sh:21` 與 `.dkbo/bin/dk-brief-review:21` 呼叫；(d) `.dkbo/bin/dk-brief-check:140`。測試在 05、07、20、28、16，有斷言沒寫 `.panes`、沒有 spawned 行。
- ✅ AC4 派工：`.dkbo/bin/dk-spawn:136`、`:213`。07 有沒裝 herdr 與各旗標的測試。
- ✅ AC5 派工檔自足：`.dkbo/lib/prompt.sh:18`、`:43`。07 照檔裡的環境變數真跑 dk-whoami 與 dk-msg。
- ✅ AC6 通訊：`.dkbo/bin/dk-msg:108`、`:110`、`:156`、`:286`。06 有同時交件只記一次、返工後再記一次。
- ✅ AC7 波與審查：`.dkbo/bin/dk-wave-open:22`、`:95`，`.dkbo/bin/dk-wave-close:116`，`.dkbo/bin/dk-watch:70`。測試在 08、09、18、20、28，含多 repo 與主樹三種檔。
- ✅ AC8 任務頭尾：`.dkbo/lib/common.sh:117`、`.dkbo/bin/dk-leader:121`、`:128`、`:143`，`.dkbo/bin/dk-resume:12`、`:61`，`.dkbo/bin/dk-task-close:636`、`.dkbo/bin/dk-status:100`、`.dkbo/hooks/dk-session:136`。測試在 05、10、12、13、38、47、59。
- ✅ AC9 安裝：`.dkbo/install.sh:7`、`:29`。測試在 14；48_ws 沒改，全過。
- ✅ AC10 guard：`.dkbo/agents/dkbo-worker.md`、`.dkbo/hooks/dk-guard:55`、`:174`、`:208`。40 測了兩種綁定鍵、員工名、擋的名單，以及 `bin/` 每一支都要分類。
- ✅ AC11 文件：條文列的檔與限制都找得到，25_docs_subworker 19 條全過；run 篇剛好 60 行、plan 篇剛好 25 行，沒超過上限。
- ✅ AC12 真跑：跑成。原始紀錄我在波 2 核過，這次沒有重核。範圍是單波、一位 dev、沒有 qa，文件有寫明。
- ✅ 共用契約：模式判斷與綁定的函式、`.panes` 六欄、`agent-id` 行、定義檔路徑與 name 都照形狀。
- ✅ 全域約束：
  - 不准改的六支、CHANGELOG、VERSION 沒有 diff；改的檔都有主。
  - 既有測試被改的斷言只有 21、23、38 三處，都在 brief 准的例外內。另有 `tests/helpers.bash` 夾具兩行。
  - 多窗格：首段提示 32 種參數組合、guard 22 條指令各跑有無 `DK_AGENT`（44 次），與基底 c6764e3 的輸出全部相同。
  - diff 新增行沒有 email、session 連結、本機帳號路徑。任務資料夾的 md 檔也掃過 email、session 連結與 UUID，沒有。

## Important
無。

## Minor
### 累積 Minor 的判定
1. 共用 `.sessions/none`（`.dkbo/lib/common.sh:120`）：可留。仍在（重現：後開的蓋掉前一個）；AC8 明定有 none，結案會清掉綁本任務的那個。
2. 主樹警告不記 HEAD：已修（`.dkbo/lib/workers.sh:210`），08 有測。
3. dev 被 `--agent` 移出後不記 dev-done（`.dkbo/lib/workers.sh:131`）：可留。這次實測確認：叫 qa 的提醒也會一起沒有。不擋結波；多窗格的 `--agent` 也把那位的交付作廢。
4. 「開 tab 並交棒」：已修（`.dkbo/bin/dk-wave-open:14`），18 有測。
5. `dk_waiting_qa` 不看 `.spawn`：已修（`.dkbo/lib/workers.sh:145`），06 有測。
6. dk-pending 叫 herdr、記 undelivered（`.dkbo/bin/dk-pending:65`）：可留。仍在（兩種都重現）；決定本身有寫進 process，檔不在本任務所有權。
7. `check herdr`：已修（`.dkbo/bin/dk-brief-review:152`），28 有測。
8. 不叫 herdr 的斷言抓不到回歸：已修（`tests/unit/07_spawn.bats:598`，假 herdr 還在 PATH）。
9. `--run` 收下旗標不提示：已修（`.dkbo/bin/dk-leader:185`），13 有測。
10. sub_clear 刪掉 ignored 檔：已修，改名成 `.kept-N` 留著（`.dkbo/bin/dk-leader:164`），13 有測。
11. sub_clear 不核對分支：已修（`.dkbo/bin/dk-leader:149`），13 有測。
12. 常駐程式拿著鎖：可留。行為照舊，但訊息會教人用 `fuser` 找（`.dkbo/bin/dk-leader:192`），文件也寫了。
13. nice、setsid、前置重導向：已修（`.dkbo/hooks/dk-guard:247`），只對子代理生效，40 有測。
14. TaskStop 未實測：已解決，qa 實測過，文件已改（`.dkbo/SUBAGENTS.md:88`）。
15. here-string 被當成 heredoc（`.dkbo/hooks/dk-guard`）：可留、進 BACKLOG。仍在（重現：`cat <<< x` 的下一行 `git push` 放行）；基底就有，改它會動到多窗格判定。
16. worktree 不在時不看分支（`.dkbo/bin/dk-leader:172`）：可留、進 BACKLOG。要三件事湊在一起，檔案與分支都不會丟（reviewer-b 實測，我沒重跑）。
17. 「連 bash 都跑不了」寫太寬：已修（`.dkbo/SUBAGENTS.md:96`）。
18. 測試禁止整份文件出現「未實測」（`tests/unit/25_docs_subworker.bats:169`）：可留。只影響以後改文件的人；波 2 還開著，要順手改就只檢查含 `TaskStop` 的行。

### 新的
1. `.dkbo/bin/dk-task-close:636`：在 herdr 裡開的子代理任務，之後從 herdr 外的 session 結案，原本那個 pane 的 `.sessions/<pane id>` 會留著、指向已結案的任務（已重現）。AC8 只要求清 `cc-*`，所以不算缺漏；可進 BACKLOG。

## 測試
不適用紅綠：reviewer 不寫程式。
在 `/tmp` 的副本跑（974a5f4 加未 commit 的 3 檔），`LC_ALL=C.UTF-8`、HERDR_* 清掉，25 個檔整檔跑：
    tests/run.sh tests/unit/<檔>.bats   01 04 05 06 07 08 09 10 12 13 14 16 18 20 21 23 25_docs_subworker 28 35 37 38 40 47 48 59
    1081 條：ok 1080（含 skip 2）、not ok 1
- 紅的是 12「queue AC3: 沒有 flock」，在領導裁定的既有紅燈清單裡；我沒有在基底重跑它。
- 37_shellcheck 用領導裝的 shellcheck，8 條都跑了，沒有 skip。
- 沒有跑整套，也沒有起真的子代理。

## 自我審查
- 延後項的探測有 8 條，只印現況、不當成通過或失敗的測試。
- 寫報告前我在 messages.log 看到 reviewer-b 的 Important（子代理跑 `dk-resume <別的任務>` 會改掉領導的綁定）。我沒有查證，也沒有算進上面的數字；`dk-resume` 在 guard 分類表是放行。請以那份報告為準裁定。

## 疑慮
- 波 1 是 `tests failed (…, forced)` 結波的。`dk-task-close --auto` 會把它算成「波 1 測試紅過」而退回（exit 6），brief 寫的自動合併走不通，要先想好怎麼結案。
