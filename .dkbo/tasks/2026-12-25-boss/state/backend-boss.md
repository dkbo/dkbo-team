status: done
wave: 1
current: fix-1 五項修完，50_boss 50 條與相關檔全綠
touched:
  - .dkbo/bin/dk-boss
  - tests/unit/50_boss.bats
  - tests/unit/48_ws.bats
todo: []
report: state/backend-boss.report.md
notes: 狀態集中在 .boss/state/boss.json，jq 改、flock 保護；dk-ws 不用改（*/.dkbo 掃不到點開頭），只加測試
