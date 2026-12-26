# 波 1 第 2 輪複看
- 只看這輪返工：/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/waves/1.r1-r2.diff（上一版→現在的增量）。完整差異包 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/waves/1.diff 已重產。
- 返工單：/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/briefs/backend-flow.fix2.md、backend-disp.fix2.md、backend-docs.fix2.md。AC8、AC10 在 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/brief.md 有補條文。
- 每位都要：逐條判自己上一輪的 Important 修好沒（重跑自己的重現步驟），再看返工有沒有帶進新問題。
- reviewer-b 另看：dk-leader 的 sub_clear 會不會刪到人的東西、鎖會不會卡死；dk-guard 的 agent_id 名單有沒有誤擋或好繞的寫法。
- reviewer-a 另看：AC8、AC10 新條文，以及多窗格行為是否仍不變。
- 已知：guard 不處理 $( … ) 與括號子殼是原本就寫明的限制；延後的 Minor 兩件（--agent 移出後不記 dev-done、dk-pending 叫 herdr）不必再報。本機既有紅燈：12「沒有 flock」、45「pushurl」、26「兩條都收」、39 三條。
- 不跑整套測試。report 寫到 state/reviewer-<a|b>.r2.report.md，第一行寫 Important 幾條；state 寫 done 再送 [DONE]。
