## 規格合規
由另一位核對。

## 前次 Important 複核
- I1 舊 `status: done` 被當本次交件：已解決（`.dkbo/bin/dk-sub:29`、`.dkbo/bin/dk-msg` 子代理分支重寫快照並記 `reassign`）。原重現步驟現在 exit 1「沒有改過」。
- I2 `--run` 中斷卡死：已解決（`.dkbo/bin/dk-leader:122` 起改看 DK_WORKTREE＋DK_BASE，照 `.repos` 接上）。重現步驟：第二次 `--run` 實體化成功，`dk-wave-open 1` 開得起來。
- I3 `--no-worktree` 派工單矛盾：已解決（`.dkbo/lib/prompt.sh` 的 `main_rule`）。
- 前次 minor：pm 記 tab 0 不擋開波、兩個 `dk-task-new` 並跑只過一個、`[BUG]` 有 rework 提示，重現步驟都已不成立。

驗證：scratchpad 副本跑 `tests/unit/58_submode.bats` 22/22 ok；前次的暫時重現檔重跑，R1 的「失敗」即為現在正確拒絕。原樹未動。

## Important
（無）

## Minor
本任務累積的 Minor：切片沒有列出條目，無可判定。以下都可留，不必在 merge 前修。
- `.dkbo/bin/dk-sub:30` 快照比對會誤擋兩種正常情況：員工已交件、領導在跑 `dk-sub done` 之前又送 `[TASK]`（快照變成完成版）；或返工後 state 內容改寫得一字不差。訊息有指路，請它改 `current` 即可；reviewer／qa 沒有「先改寫 state」的尾註（`delivered_note` 只給 dev），複看時較容易碰到。
- `.dkbo/bin/dk-leader:128` 接續路徑對既有 worktree 只做 `checkout -q`，不驗工作樹完整；檢出中途被 SIGKILL 的殘留不自動修（backend 報告已寫明）。多半會因殘留 `index.lock` 失敗而停下（推論，未實測）。
- 前次 Minor 仍在：主樹快照只看主 repo（`.dkbo/lib/submode.sh:15`）、設 `DK_PR_BASE` 時結案交付仍可能呼叫 `herdr notification`。前者建議在 AC9 的限制文件寫明。
