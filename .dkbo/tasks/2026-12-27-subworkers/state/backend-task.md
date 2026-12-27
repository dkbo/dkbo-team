status: done
wave: 1
current: 已交件
touched:
  - .dkbo/lib/workers.sh
  - .dkbo/lib/common.sh
  - .dkbo/lib/title.sh
  - .dkbo/settings.env
  - .dkbo/templates/seed/settings.seed.env
  - .dkbo/templates/task.env
  - .dkbo/install.sh
  - .dkbo/bin/dk-pending
  - .dkbo/bin/dk-task-new
  - .dkbo/bin/dk-leader
  - .dkbo/bin/dk-task-close
  - .dkbo/bin/dk-watch
  - .dkbo/bin/dk-resume
  - .dkbo/bin/dk-brief-check
  - tests/unit/59_workers_task.bats
  - tests/unit/23_leader_kind.bats
report: state/backend-task.report.md
notes: 閘剩 8 條紅，起點同樣紅，清單見 report
