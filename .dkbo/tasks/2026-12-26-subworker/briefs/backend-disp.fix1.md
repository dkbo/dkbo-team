# backend-disp 補修（交件前）
- `.dkbo/bin/dk-wave-open:21`：shellcheck SC2013，CI 會紅。`for a in $(awk …)` 改成 while read（用 process substitution 或 here-string，別讓迴圈進 subshell，`names` 要留得住）。
- 本機有 shellcheck 0.12.0，不在 PATH。驗證：
  `PATH="$PATH:/tmp/claude-0/s/296130041058/scratchpad/sc/bin" tests/run.sh tests/unit/37_shellcheck.bats`
- 重跑 `tests/unit/18_wave_open.bats`。兩者結果寫進 report 的 `## 測試`。
