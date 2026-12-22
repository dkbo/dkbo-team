status: done
wave: 1
current: AC1、AC2、AC7 完成；完整測試只紅 backend-docs 的 25_docs_tierstats 一條
touched:
  - .dkbo/bin/dk-spawn
  - .dkbo/bin/dk-msg
  - .dkbo/bin/dk-process
  - tests/unit/07_spawn.bats
  - tests/unit/06_msg.bats
  - tests/unit/36_process.bats
report: state/backend-record.report.md
notes: 本機沒裝 shellcheck（37_shellcheck skip）；本波新增測試 24 條（07:12、36:6、06:6）
