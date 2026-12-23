# 波 1 修復（review Important 1）
依據：/home/ubuntu/dkbo-team/.dkbo/tasks/2026-12-23-minorfix3/state/reviewer-a.report.md 的「Important」第 1 條。
- 修 `.dkbo/bin/dk-watch` 的 `handle_block`：建立標記改成不覆寫（照報告建議用 `set -C`）。
- 補一條測試：用替身固定交錯順序，對現在的碼必紅、改後綠。
- `changes/2026-12-23-minorfix3.md` 的測試條數同步更新。
- Minor 1、2 不修（領導會記 BACKLOG）。
- 只跑 09_watch、26_watch_events、37_shellcheck；完整測試由 wave-close 跑。
- report 補上這次的紅與綠，並更正疑慮第三點；state 改回 done 後送 [FIXED]。
