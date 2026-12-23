status: done
wave: 1
current: 返工完成（I1 M3 M4 M6 M7）；完整測試 1228/1228、0 skip
touched:
  - .dkbo/bin/dk-queue
  - .dkbo/bin/dk-leader
  - .dkbo/bin/dk-task-new
  - .dkbo/lib/common.sh
  - .dkbo/settings.env
  - .dkbo/templates/seed/settings.seed.env
  - tests/stub/herdr
  - tests/unit/44_queue.bats
  - tests/unit/23_leader_kind.bats
todo:
report: state/backend-queue.report.md
notes: 佇列項放 .sessions/queue/<短名>/ 一鍵一檔；讀寫函式在 lib/common.sh
