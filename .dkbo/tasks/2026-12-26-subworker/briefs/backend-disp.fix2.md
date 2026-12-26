# backend-disp 返工（波 1 審查）
原文與重現步驟：/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-b.report.md（Important 2、3，Minor 2、4）、/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-a.report.md（Minor 1、4、5）。先寫會紅的測試再改。
1. 【重要】子代理不帶身分就能做只准人或領導做的事。在 dk-guard 擋，判準是 hook 輸入有 agent_id（一定是子代理），不看 DK_AGENT：
   - 擋 dk-pending answer|grant|drop、dk-ship、dk-queue、dk-task-new、dk-task-close、dk-wave-open、dk-wave-close、dk-spawn、dk-leader（含絕對路徑、bash <路徑>、前面有 export 或 cd 的寫法）。
   - dk-msg：指令裡沒有給 DK_AGENT 就擋，訊息叫他貼派工檔那段 export。
   - 不誤擋：指令只是在引號文字、grep、cat 裡提到這些名字；帶身分的 dk-msg；dk-whoami、dk-resume。
   - 沒有 agent_id（多窗格員工、領導）判定完全不變，要有測試。guard.log 照記員工名。
2. 【重要】--handoff／--resume 重派時，有舊的 agent-id 就在 stderr 參數段之前印「先用 TaskStop 停掉舊的 <id>，確認停了再派」；子代理模式不要記 closed old pane subagent 這種不實的行，改記照實的。dk-wave-close --force 清名單時對仍在名單上的子代理印同一句。多窗格輸出與紀錄不變。
3. 【次要】主樹快照多記 HEAD（多 repo 每個 repo 各記），結波時不同就警告並列出那些 commit 動到的檔，.dkbo/tasks/ 照舊不算。
4. 【次要】dk_waiting_qa 也要比對 .blocked/<agent>.spawn，不把上一波的 done 當成這波交了。
5. 【次要】文字：dk-wave-open:14 子代理任務不說「開 tab」；dk-brief-review:152 子代理模式不說 check herdr。
6. 【次要】補一條「假 herdr 還在 PATH 時，派工＋傳訊＋結波的 herdr 紀錄是空的」測試，現有的斷言抓不到回歸。
訊息定稿後告訴 backend-docs（dk-msg，一句）。
## 交件
把 state 先改回 working。只跑受影響的測試檔與 37_shellcheck（整套由結波跑，三人同時跑整套會拖垮機器）；互不相依的檔可同時跑。語系設 LC_ALL=C.UTF-8。report 補「返工」段（紅、綠都貼），state 改 done，再 dk-msg leader "[FIXED] …"。
