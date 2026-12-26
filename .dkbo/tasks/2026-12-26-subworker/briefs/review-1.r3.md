# 波 1 第 3 輪複看（reviewer-b）
- 只看增量：/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/waves/1.r2-r3.diff；完整包 /home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/waves/1.diff 已重產。
- 重跑你第 2 輪的 Important（guard 名單）與 Minor 1–3（sub_clear、鎖）的重現步驟；看分類表有沒有分錯類、改名留存的流程會不會弄壞 git 登記或弄丟檔案。
- 沒有 agent_id 時 guard 判定要仍與基底相同（reviewer-a 上輪比過 94 條指令；這輪改了參數解析，請抽樣再比）。
- 已知不必再報：檔頭列的三種擋不到的寫法、dk-boss 無參數被擋、.kept-N 不自動刪。
- 不跑整套。report 寫 state/reviewer-b.r3.report.md，第一行寫 Important 幾條；state 寫 done 再送 [DONE]。
