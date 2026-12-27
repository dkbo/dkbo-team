status: done
wave: 1
current: reviewer-a Important 1 修好（dk_settings --project-tests 先清動態鍵）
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
todo: []
report: state/backend-subs.report.md
notes: |
  AC11 已由領導實測；只剩「自己開著背景指令就停下」沒實測，SUBAGENTS.md 有寫。
  shellcheck 已驗到零警告。
