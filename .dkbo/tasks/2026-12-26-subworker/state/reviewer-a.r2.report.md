Important 0 條

# subworker-reviewer-a 第 2 輪報告（波 1 返工）
## 規格合規
- ✅ 上一輪 Important 1（dk-session 認錯角色）：已修，`.dkbo/hooks/dk-session:136` 也認整行的 `handoff run-leader subagents`。重跑上輪的重現，`compact`、`resume`、`clear` 三種都印「執行領導」並指向 run 篇。測試在 `tests/unit/47_session_hook.bats`，含自由文字提到同樣字樣不算。
- ✅ AC8 新條文，`--run` 中途被砍後重跑：`.dkbo/bin/dk-leader` 的 `sub_ready`／`sub_clear`。`13_leader.bats` 有七條，涵蓋鉤子跑到一半被砍後重跑並 `dk-wave-open 1` 成功、多 repo 切到一半、有未 commit 的變更、分支上有新 commit、前一次還在跑、已結案、忽略旗標。另外自己試了 `--no-worktree` 的任務，連跑兩次都正常。
- ✅ AC8 新條文，dk-session：同第一條。
- ✅ AC10 新條文：`.dkbo/hooks/dk-guard` 的 `_sub_dk`。條文列的 11 支指令加上沒給 `DK_AGENT` 的 dk-msg 都有擋，`40_guard.bats` 逐一斷言；帶了環境變數照擋；`dk-pending list`、`dk-process`、`dk-review-pack` 放行。繞法由另一位看。
- ✅ 多窗格行為不變：
  - guard：沒有 agent_id 時，拿 base 版與現在的 dk-guard 比對 94 條指令，各跑有、沒有 `DK_AGENT` 兩種，共 188 次；退出碼與輸出全部相同。
  - 返工動到共用腳本的地方都有子代理判斷，多窗格走原本的字串與流程。例外是 `dk-task-close` 會多清綁著本任務的 `.sessions/none`，沒有輸出，也不動別的任務的綁定。
  - 既有測試被改的斷言仍只有上一輪列的那幾處；不准改的六支腳本、CHANGELOG、VERSION 都沒有 diff。
- ✅ 我上一輪的 Minor 1、3、4、5、6 都修了。Minor 1 重跑重現，現在會提醒叫 qa。Minor 2（dk-pending 叫 herdr）已裁定延後。
- ✅ changes 小檔的 +98 與括號內加總相符。沒有越界檔。

## Important
無。

## Minor
1. `.dkbo/SUBAGENTS.md:84`、`:104`：文件寫用 `TaskStop` 停掉子代理，但 brief 的「子代理的事實」沒有這一項，而全域約束說沒列的不寫成事實。這是照返工單寫的，不是成員自己加的。建議波 2 真跑時驗一次 TaskStop 收不收 agentId，再把結果補進 brief 的事實段；`.dkbo/lib/workers.sh:19` 印給領導的也是同一句。

## 測試
都在 `/tmp` 的副本跑，跑完比對過 `bin/`、`lib/`、`hooks/`、`tests/unit/` 與 worktree 一致。
- 17 個受影響的測試檔整檔跑：06、07、08、10、12、13、18、20、21、25_docs_subworker、28、35、37_shellcheck、40、42、47、59。只紅 1 條：12「沒有 flock」，在已知清單裡。37_shellcheck 8/8，沒有 skip。
- 自寫的探測 3 條（上輪兩個重現、`--no-worktree` 重跑）與上面的 guard 比對。
- 沒有跑整套測試，也沒有起真的子代理。
