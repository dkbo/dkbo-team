status: done
wave: 1
current: 返工 1（輸出上限含換行）已修好，47、35、37 全綠
touched:
  - .dkbo/hooks/dk-session
  - .dkbo/hooks/claude-leader.settings.json
  - .dkbo/bin/dk-leader
  - .dkbo/bin/dk-resume
  - .dkbo/kinds/agy.sh
  - .dkbo/kinds/claude.sh
  - .dkbo/kinds/codex.sh
  - .dkbo/install.sh
  - .dkbo/settings.env
  - .dkbo/templates/seed/settings.seed.env
  - .github/workflows/ci.yml
  - tests/unit/03_kinds.bats
  - tests/unit/10_resume.bats
  - tests/unit/13_leader.bats
  - tests/unit/14_install.bats
  - tests/unit/23_leader_kind.bats
  - tests/unit/37_shellcheck.bats
  - tests/unit/46_title.bats
  - tests/unit/47_session_hook.bats
todo: []
report: state/backend-session.report.md
notes: |
  真的 /clear 與真的 hook 觸發沒有驗，只用假 herdr 與手寫的 hook 輸入 JSON。
  hook 的記錄在 .sessions/session-hook/（ctx.<session id>、clear.<pane>.<session id>）。
