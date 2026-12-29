status: done
wave: 1
current: fix3 返工完成，交件
touched:
  - .dkbo/lib/workers.sh
  - .dkbo/lib/prompt.sh
  - .dkbo/lib/review.sh
  - .dkbo/bin/dk-spawn
  - .dkbo/bin/dk-msg
  - .dkbo/bin/dk-watch
  - .dkbo/bin/dk-wave-open
  - .dkbo/bin/dk-wave-close
  - .dkbo/bin/dk-brief-review
  - .dkbo/hooks/dk-guard
  - tests/unit/06_msg.bats
  - tests/unit/07_spawn.bats
  - tests/unit/08_wave_close.bats
  - tests/unit/09_watch.bats
  - tests/unit/18_wave_open.bats
  - tests/unit/20_review.bats
  - tests/unit/28_brief_review.bats
  - tests/unit/40_guard.bats
todo: []
report: state/backend-disp.report.md
notes: 本機仍紅而 base 也紅的測試：12「沒有 flock」、45 pushurl、26「兩條都收」、39_procs 三條；見報告
