# backend-docs（波 2）
依據：/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/qa.report.md 的「疑慮」與小例子表。照實測改，不多寫。
1. .dkbo/SUBAGENTS.md:10 與 changes/2026-12-26-subworker.md:6 的「尚未驗證」→ 2026-12-26 用 2.1.358 端到端跑成；要寫清楚範圍：單波、一位 dev、沒有 qa 員工。
2. SUBAGENTS.md:88、:113 的 TaskStop「未實測」→ 已實測；25_docs_subworker.bats:168-172 的斷言一起改。
3. SUBAGENTS.md:95 附近補：claude -p 沒有人答權限詢問會直接拒絕，無人值守用 auto。
4. 換 session 後還沒 dk-resume 就跑其他 dk-*，會看到 not running inside herdr，其實要先 dk-resume <短名>：在換 session 那段補一句。
5. changes 小檔的測試條數：照波 1 commit 相對 c6764e3 實際增加的 @test 數（用 git 數，不用手加；你這波若增減也算進去）。
可改檔只有你切片列的。跑 25_docs_*、04_docs、21、35（LC_ALL=C.UTF-8，可分份同時跑），report 開新段「波 2」含 ## 測試，state 改 done，回 [DONE]。
