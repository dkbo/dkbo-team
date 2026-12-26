status: done
wave: 1
current: AC4–AC9 完成，自己的三個測試檔全綠
touched:
  - .dkbo/lib/review.sh
  - .dkbo/bin/dk-brief-review
  - .dkbo/bin/dk-task-new
  - .dkbo/templates/brief-reviewer-diff.md
  - tests/unit/05_task_new.bats
  - tests/unit/28_brief_review.bats
  - tests/unit/44_queue.bats
todo: []
report: state/backend-gate.report.md
notes: 測試閘 612 ok、1 紅（25_docs_lanes AC14，等 backend-docs 補 changes 測試行；條數已送出），以結波那次為準。shellcheck 沒在本機跑。
