status: done
wave: 2
current: 波 2 修復完成（Important 1、Minor 1/3/4/7）；28 全過、完整 tests/run.sh 973 全綠
touched:
  - .dkbo/bin/dk-brief-review
  - .dkbo/lib/review.sh
  - .dkbo/templates/brief-reviewer-recheck.md
  - tests/unit/28_brief_review.bats
todo:
report: state/backend-loop.report.md
notes: 已收斂 --recheck 放行並印「已收斂，這一輪是收斂後的再審」；已收斂帶 --over-cap 仍擋
notes2: Minor 1 比 brief 多一條件（被替補者人數 ≥ 新增人數），理由見 report 疑慮
