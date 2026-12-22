status: done
wave: 1
current: 完成；已送 DONE
touched:
  - tools/changelog-release
  - changes/README.md
  - tests/unit/42_changelog_release.bats
  - tests/unit/37_shellcheck.bats
todo:
report: state/backend-release.report.md
notes: 42(21 條)/37/21 全過、shellcheck 零警告；完整 tests/run.sh 留給 backend-docs。契約外加三個 exit 1，見 report 疑慮
