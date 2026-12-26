# backend-flow 返工（波 1 第 3 輪複看）
原文與重現：/home/user/dkbo-team/.dkbo/tasks/2026-12-26-subworker/state/reviewer-b.r3.report.md（Important 1）。只動 .dkbo/bin/dk-leader 的 sub_clear 與它的測試，不順手改別的。
1. 【重要】專案路徑經過 symlink 時，改名留存後登記收不掉，--run 永遠 exit 1。登記一律用真實路徑比與收。
   - 建議取法：上層資料夾的 pwd -P 加上 basename，這樣 $rwt 已經不在時也算得出來。
   - 不用 git worktree prune（會連人自己暫時不在的登記一起清）。
2. 測試兩條，專案都放在 symlink 路徑下：
   - 被砍、有 ignored 檔 → 重跑 exit 0、.kept-1 在、dk-wave-open 1 成功。
   - $rwt 已不在但登記還在（就是這個 bug 留下的現場）→ 重跑也要好。
   再確認人自己另一個「資料夾暫時不在」的 worktree 登記還留著。
## 交件
state 先改回 working。只跑 13、59、37、35；LC_ALL=C.UTF-8。report 補「返工 3」段，state 改 done，再回 [FIXED]。
