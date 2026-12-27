status: working
wave: 1
current: 實作與文件已寫，跑完成條件的測試
touched:
  - .dkbo/bin/dk-review
  - .dkbo/bin/dk-brief-review
  - .dkbo/bin/dk-spawn
  - .dkbo/lib/review.sh
  - .dkbo/lib/workers.sh
  - .dkbo/lib/common.sh
  - .dkbo/agents/dkbo-worker.md
  - .dkbo/hooks/dk-subagent-mark
  - .dkbo/install.sh
  - .dkbo/SUBAGENTS.md
  - tests/unit/62_subagents_gap.bats
  - tests/unit/20_review.bats
  - tests/unit/28_brief_review.bats
  - tests/unit/14_install.bats
  - tests/unit/25_docs_subworker.bats
todo:
  - AC9 dk-review／dk-brief-review 的 --model/--effort
  - AC10 超時提醒
  - AC11 停下標記 hook
  - SUBAGENTS.md
report: state/backend-subs.report.md
