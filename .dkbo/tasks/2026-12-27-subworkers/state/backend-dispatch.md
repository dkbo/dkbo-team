status: done
wave: 1
current: 複看 R1 已修，等複看
touched:
  - .dkbo/bin/dk-spawn
  - .dkbo/bin/dk-msg
  - .dkbo/bin/dk-wave-open
  - .dkbo/bin/dk-wave-close
  - .dkbo/bin/dk-review
  - .dkbo/bin/dk-brief-review
  - .dkbo/lib/review.sh
  - .dkbo/lib/prompt.sh
  - tests/unit/60_workers_dispatch.bats
todo: []
report: state/backend-dispatch.report.md
notes: 修復輪動了 dk-wave-close、dk-msg、dk-spawn 與 60_workers_dispatch.bats
