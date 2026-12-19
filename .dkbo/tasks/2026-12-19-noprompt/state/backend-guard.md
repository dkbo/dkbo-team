status: done
wave: 1
current: 已修審查 I2（_paren_end 認引號與 heredoc）、I3（剝保留字與包裝指令）、Minor 3（檔頭）；40 補 3 條
touched:
  - .dkbo/hooks/dk-guard
  - .dkbo/hooks/LICENSE-mattpocock-skills
  - .dkbo/settings.env
  - .dkbo/templates/seed/settings.seed.env
  - tests/unit/40_guard.bats
  - tests/unit/37_shellcheck.bats
  - tests/unit/23_leader_kind.bats
  - tests/unit/34_kind_down.bats
todo:
report: state/backend-guard.report.md
notes: 修正後完整測試 861/861 ok
notes: guard 拒絕 exit 2、stderr 一行；放行 exit 0 無輸出；LC_ALL=C＋引號內整段搬，23KB 指令 0.015s
