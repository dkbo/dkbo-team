# 整枝評議第 2 輪複看（a、b 都看；同時算波 2 的最終複看）
- 只看增量 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/waves/2.r1-r2.diff；完整包 task.diff、2.diff 已重產。
- b：重跑你的重現（子代理 dk-resume <別的任務>，HERDR_PANE_ID 有／沒有、guard 沒跑），再找有沒有別的放行指令會寫到領導的綁定或別的任務的檔。
- a：AC8、AC10 新條文；領導與多窗格員工的 dk-resume 行為不變；文件與測試條數（+117）相符。
- 領導正在跑整套，不要跑整套。
- report 寫 state/reviewer-<a|b>.task2.report.md，第一行寫 Important 幾條；state 的 report 欄指過去、寫 done 再送 [DONE]。
