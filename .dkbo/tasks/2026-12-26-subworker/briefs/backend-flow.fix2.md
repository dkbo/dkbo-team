# backend-flow 返工（波 1 審查）
原文與重現步驟：/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-b.report.md（Important 1、Minor 1）、/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-a.report.md（Important 1、Minor 6）。先寫會紅的測試再改。
1. 【重要】dk-leader --run 中斷後重跑假裝成功：捷徑要驗 DK_WORKTREE 非空，且 .repos 每一列的 worktree 都在。不成立就接著補完或收掉半成品重切，最後要真的能 dk-wave-open；收之前確認 worktree 沒有未 commit 的變更，有就報錯寫明怎麼處理，不刪。多窗格路徑行為不變。測「鉤子跑到一半被砍 → 重跑 → wave-open 成功」。
2. 【重要】.dkbo/hooks/dk-session:136 只認 `handoff run-leader pane `：改成也認整行的 `handoff run-leader subagents`。這檔與 tests/unit/47_session_hook.bats 已劃給你，補一條測試。
3. 【次要】結案時若 .sessions/none 綁的是這個任務就一起清；綁別的任務不動。
4. 【次要】子代理任務的 dk-leader --run 帶了 --kind／--model／--effort：印一行「用不到，已忽略」。
## 交件
把 state 先改回 working。只跑受影響的測試檔與 37_shellcheck（整套由結波跑，三人同時跑整套會拖垮機器）；互不相依的檔可同時跑。語系設 LC_ALL=C.UTF-8。report 補「返工」段（紅、綠都貼），state 改 done，再 dk-msg leader "[FIXED] …"。
