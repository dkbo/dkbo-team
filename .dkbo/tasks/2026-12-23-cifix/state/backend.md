status: done
wave: 1
current: AC1–AC3 完成，完整測試 1163/1163（系統 bash），5.3 下 37+40 為 43/43
touched:
  - .dkbo/hooks/dk-guard
  - .github/workflows/ci.yml
  - tests/unit/37_shellcheck.bats
  - changes/2026-12-23-cifix.md
todo: []
report: state/backend.report.md
notes: ci.yml 不可用 tee（Ubuntu 26 uutils tee 0.8.0 會截輸出）；CI 是否轉綠要等人 push 才知道
