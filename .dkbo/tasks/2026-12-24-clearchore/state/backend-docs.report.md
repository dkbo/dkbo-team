# backend-docs 報告（波 1）
## 做了什麼
- AC7 文件：`.dkbo/README.md` 新增「清對話自動恢復」「雜務測試關卡」兩節並更新日常使用、疑難排解、guard 段與目錄表；兩份頂層 README 的記憶外置、雜務、指令表、設定清單；`skills/brain/SKILL.md` 程式雜務關卡；`LEADER.md`「自己上下文吃緊」；`PROJECT.md` shellcheck 集合；BACKLOG 刪「已結案任務跑 dk-resume」一列；`changes/2026-12-24-clearchore.md`。
- 新測試 `tests/unit/25_docs_clearchore.bats`（10 條）。
- `skills/run/SKILL.md`、`skills/plan/SKILL.md` 沒有提到清對話的句子，清對話部分未改（run 篇只依 review Minor 15 補半句）。
## 測試
### 紅
`timeout 600 tests/run.sh tests/unit/25_docs_clearchore.bats`（文件改寫前）
`not ok 1 clearchore AC7: .dkbo/README.md 講 /clear 自動恢復…  # 清對話自動恢復段缺 \`/clear\``（1–7 紅，8 因小檔未寫而 skip）
### 綠
`timeout 600 tests/run.sh tests/unit/25_docs_clearchore.bats tests/unit/04_docs.bats tests/unit/25_docs_policy.bats tests/unit/25_docs_titlerc.bats`
`1..53`，exit 0，沒有 `not ok`（clearchore 8 條全 ok）
### 追加（backend-session 的 QUESTION：頂層 README 的 shellcheck 行）
紅：`tests/run.sh tests/unit/25_docs_clearchore.bats` → `not ok 6 … README.md 的 shellcheck 指令缺 hooks/dk-session`
綠：兩份 README 加 `.dkbo/hooks/dk-session` 後同一指令 → exit 0、8 條全 ok
### 追加（review Minor 4：`kinds/` 列缺 `kind_leader_args`）
紅：`tests/run.sh -f 'kinds/ 列' tests/unit/25_docs_clearchore.bats` → `not ok 1 … kinds/ 列缺 kind_leader_args`
綠：`tests/run.sh tests/unit/{25_docs_clearchore,25_docs_policy,04_docs}.bats` → exit 0、47 條全 ok
### 追加（雜務關卡的審查修正行為寫進文件）
紅：`tests/run.sh tests/unit/25_docs_clearchore.bats` → `not ok 3／5／8`（缺「合併成功才關 pane」「主樹有未 commit 改動」）
綠：`tests/run.sh tests/unit/{25_docs_clearchore,25_docs_policy,04_docs}.bats` → exit 0、47 條全 ok
### 追加（chore 第二輪修正：只合併測過的 sha、主樹做到一半的 git 操作）
紅：`tests/run.sh tests/unit/25_docs_clearchore.bats` → `not ok 3／5／8`（缺「分支有新 commit 或已追蹤檔被改」「只合併測過的那個 commit」）
綠：`tests/run.sh tests/unit/{04_docs,11_chore,25_*,35_*,37_*}.bats` → exit 0、`1..179` 全 ok、0 skip
### 追加（chore 第三輪修正：已追蹤檔乾淨、detached HEAD、找不到 worktree）
紅：`tests/run.sh tests/unit/25_docs_clearchore.bats` → `not ok 3／5／8`（缺「前 20」「detached HEAD」「依賴鉤子或測試會改已追蹤檔」）
綠：見下方「指定重跑」
### 追加（review Important 5、Minor 15、16）
紅（reviewer 指出、指定重跑也看得到）：`tests/run.sh tests/unit/{04_docs,11_chore,25_*,35_*,37_*}.bats` → `not ok 102／104`（25_docs_clearchore 的 README、brain 斷言找的是改寫前字串）
紅（修斷言並加 Minor 15、16 的斷言後）：`tests/run.sh tests/unit/25_docs_clearchore.bats` → `not ok 3／5`
綠：`tests/run.sh tests/unit/{04_docs,25_*,29_*,35_*,37_*}.bats` → exit 0、`1..110` 全 ok、0 skip
`11_chore`：上面那次指定重跑停掉前已跑完（81 條無 not ok），之後沒改過它或 dk-chore-close
### 完整測試
`tests/run.sh`（兩位第一次 `[DONE]` 之後開跑，20:01 結束）→ exit 1，`1..1428`，ok 1427、not ok 1、skip 0（`37_shellcheck` 沒有 skip）。
- 紅的是 `831 clearchore AC7: .dkbo/README.md 講雜務測試關卡`：它執行途中我依第二輪修正改寫了 README，舊斷言字串找不到。定稿後的同一條已在上面 110 條那次通過。
- **這次不是定稿快照**：開跑後還有審查修正（`dk-session`、`dk-chore-close`、文件、測試），現在共 1443 條。定稿狀態沒有整套跑過，要靠 wave-close 的完整測試把關。
- 開跑後改動過的部分都有指定重跑且全綠：`04`、`25_*`、`29`、`35`、`37`（本人，最後一版）、`11`（chore 最後一版之後）、`47`／`35`／`37`（session 修正）。
## 自我審查
- 文件逐項對照過 `dk-session`、`dk-resume`、`dk-chore-close` 定稿；reviewer-a 最終複看 Important 0、AC7 過。
- 出過一次錯：第三輪改寫文件後沒重跑斷言就開背景測試，還先把那條紅判成改檔時機；reviewer 指出是真紅（Important 5），已改斷言並重跑。
- 條數核對：base 1367 條 + 76 = 現在 1443 條。
- BACKLOG：刪 AC7 指定的一列；另依領導交辦在表尾加兩列（reviewer-a Minor 14、Minor 6），既有列一字未動。
- 頂層 README 的 shellcheck 指令依 backend-session 的 QUESTION 加了 `hooks/dk-session`。
## 疑慮
- 真的 `/clear`、真的 hook 觸發沒有驗（AC8 要求結案 report.md 寫明）。
- 文件沒寫 Minor 12 的例外（herdr 開的舊式雜務、目錄已不在且分支沒有 commit 時照舊關閉）：只影響 0.5.0 之前的雜務。
