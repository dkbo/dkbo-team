# CI 在 Ubuntu 26 修綠 — 需求原文

## 人的原話（2026-12-23，依序）

> 自動修issue

> push 吧，順便確認 CI

推上去後 `shellcheck` 綠、`bats` 仍紅。領導說明會找出原因、另開小任務修好；之後人回：

> 按照建議全部做到好

## 領導查到的現況（不是人的話）

- `ubuntu-latest` 自 2026-10-19 起換成 Ubuntu 26.04（bash 5.3.9、uutils coreutils 0.8.0、grep 3.12、mawk）。
- 用 Ubuntu 26.04 官方映像的 bash 5.3.9 等程式在暫存目錄重跑 1160 條，只紅 1 條：`40_guard.bats`「AC3 DK_GUARD_DENY_RE 是壞的 ERE 時失敗放行（內建清單照常）」。
- 原因：`.dkbo/hooks/dk-guard:397` 的 `[[ x =~ $GUARD_RE ]]` 遇到壞的 ERE，bash 5.3 會往 stderr 印 `invalid regular expression …`，5.2 不印；guard 放行時不該印任何東西。
- 已實測 `{ [[ x =~ $GUARD_RE ]]; } 2>/dev/null` 在 bash 5.2 與 5.3 都不印、回傳碼仍是 2，正常的 ERE 照樣命中。
- 查這個花了很久，因為 GitHub 的記錄檔要登入才看得到，公開註記只有「Process completed with exit code 1」。
- 可用的 bash 5.3.9：`/tmp/claude-1001/s/086729622234/scratchpad/u26/bin1/bash`（同目錄有整套 Ubuntu 26 的指令，可放在 PATH 最前面跑測試）。
