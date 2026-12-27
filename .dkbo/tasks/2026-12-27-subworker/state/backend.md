status: done
wave: 1
current: 波 1 審查退回的項目修完，等複看
touched:
  - .dkbo/PROTOCOL.md
  - .dkbo/bin/dk-brief-review
  - .dkbo/bin/dk-leader
  - .dkbo/bin/dk-msg
  - .dkbo/bin/dk-resume
  - .dkbo/bin/dk-review
  - .dkbo/bin/dk-spawn
  - .dkbo/bin/dk-task-close
  - .dkbo/bin/dk-task-new
  - .dkbo/bin/dk-watch
  - .dkbo/bin/dk-wave-close
  - .dkbo/bin/dk-wave-open
  - .dkbo/install.sh
  - .dkbo/lib/common.sh
  - .dkbo/lib/kinds.sh
  - .dkbo/lib/review.sh
  - .dkbo/lib/subagent.sh
  - .dkbo/settings.env
  - .dkbo/templates/seed/settings.seed.env
  - .dkbo/templates/task.env
  - tests/helpers.bash
  - tests/unit/23_leader_kind.bats
  - tests/unit/59_subagents.bats
  - changes/2026-12-27-subworker.md
report: state/backend.report.md
notes: 子代理模式的共用函式都在 lib/subagent.sh；登記的 id 與 session 放 .sessions/sub/<任務>/（不進版控）。--changed 有 8 條紅在乾淨版本也紅，清單見報告。
