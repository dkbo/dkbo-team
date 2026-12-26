status: working
wave: 1
current: AC1–AC3 完成，跑測試閘（AC15）
touched:
  - .dkbo/lib/brief.sh
  - .dkbo/bin/dk-brief-check
  - .dkbo/bin/dk-metrics
  - .dkbo/templates/brief.md
  - tests/unit/15_brief_lib.bats
  - tests/unit/16_brief_check.bats
  - tests/unit/41_metrics.bats
todo:
  - 測試閘、report、通知 backend-docs 新增條數
report: state/backend-check.report.md
notes: 相關三檔綠（15+16 共 86、41 共 43）；舊紀錄輸出與 HEAD 版一致
