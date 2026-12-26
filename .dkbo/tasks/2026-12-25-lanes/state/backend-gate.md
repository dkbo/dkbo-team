status: done
wave: 1
current: reviewer-b Important 1、2 與 settled 範例 Minor 已修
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
notes: 測試閘 exit 0（622 ok）。佇列記號是 .task.env 的 DK_QUEUED="1"。新增測試共 43 條。shellcheck 沒在本機跑。
