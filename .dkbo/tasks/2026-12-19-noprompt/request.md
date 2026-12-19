# 消除審批停頓 — 需求原文

把人講的原話**逐字**抄在下面。不要摘要、不要改寫、不要先做技術轉換 ——
brief 才是轉換的產物，這一份是用來比對「brief 有沒有漏掉人要的東西」的基準。
外部文件（spec、issue、對話紀錄）請把相關段落整段貼進來，不要只留連結：
連結會死，而這個檔案要活到任務歸檔之後還有人讀得懂。

---

（原文從這裡開始）

## 人的原話（2026-12-18～19，同一段對話，依序）

> 另外的目標是執行任務可以一次跑到完，而不是中途有某些agent 都要停在需要核可

領導（當時是一般 session）查完三個專案的實跑紀錄後提出六項做法，並問「第 1 項範圍小、互不相干，適合當一個任務。要我叫 `/dkbo-plan` 開這個任務嗎？」，人回：

> ok

## 人點頭的那一項（領導當時的提案原文）

**A. 消除審批停頓（小改動，效果直接）**
1. 修正 `PROTOCOL.md` 那句過期的 acceptEdits，並改寫成正面指示：scratchpad 不用清；worktree 裡要刪檔就用 `rm -r <一個寫明的路徑>`，不用萬用字元、不用 `$(...)`。
2. 給 claude 員工加 PreToolUse hook，照 `git-guardrails` 的做法擴充：遇到已知會跳審批的樣式直接拒絕，並附上替代做法。停頓從 30 秒到 2 分鐘變成 0，leader 也不會被叫醒。hook 用 `--settings` 只掛在員工的 session 上（目前 `dk-spawn` 沒有傳這個參數），不影響你自己的 Claude Code。
3. `dk-watch` 看到 claude 的審批畫面有自動拒絕倒數時，先不通知 leader，倒數結束仍卡住才通知。這是把 leader 已經做了 5 次的裁定寫成規則。

建議的順序第 1 項：「A 的三項加上 `PROTOCOL.md` 的修正。」

提案裡關於 hook 的補充（同一段對話）：
- 重點是它的行為：被擋的指令立刻拿到拒絕和原因，agent 當場換做法，不會停下來等人。
- 限制：只對 claude 員工有效。上游的比對是簡單的字串 grep，會誤擋（例如 commit 訊息裡出現 "git push" 字樣），收進來要改嚴謹一點。
- dkbo 是 public repo，上游是 MIT 授權，要附上它的 LICENSE 和版權聲明。

## 依據：實跑紀錄（本倉與兩個下游專案共 26 個任務的 process.md）

事件次數（關鍵字約略統計）：卡在審批 6、撞額度相關 28、逾時相關 47。

有裁定紀錄的 5 次審批停頓（process.md 原文，行尾在來源處已截斷；本倉是 public，專案名與員工名已代換）：

```
2026-09-25T14:54 ruling: [自主] <下游專案 A 的一位 frontend> 卡 `rm -f $S/*.png` 審批不重派、只送 TASK — 畫面 34 秒後自動拒絕即解卡，重派會丟掉它進行中的上下文 — 若錯：再卡一次才照 SKILL 重派
2026-09-25T00:33 ruling: [自主] 不重派 <下游專案 A 的另一位 frontend>：卡在 scratchpad 內 rm out/* 的審批，畫面顯示 33 秒後自動拒絕、session 會自行續作 — 重派會丟掉進行中的匯出試驗 — 若錯：員工…
2026-09-26T10:24 ruling: [自主] qa 卡在 rm $O/*.png 的審批，不重派、只送改做法提示 — Claude Code 38 秒後自動拒絕並附改寫提示，qa 的 context 與 e2e 進度仍在，重派 --resume 反而丟狀態
2026-10-04T14:17 ruling: [自主] 不重派 <下游專案 B 的 frontend 甲>：卡在 kill+rm -r "$(cat …)" 清理暫存的審批，畫面顯示 2 分鐘內自動拒絕、它已在寫 report 收尾 — 重派 --resume 會丟掉交件前的上下…
2026-10-04T14:43 ruling: [自主] 不重派 <下游專案 B 的 frontend 乙>：卡在收尾 rm -r $(cat datadir) 的審批（同波 1 base），畫面 51 秒內自動拒絕、它已在收尾跑 build — 重派會丟交件前上下文；補 TASK
```

現況的不一致：`PROTOCOL.md` 第 40 行寫「你跑在 acceptEdits 模式，這類指令會停在『Do you want to proceed?』等人按」，而 `kinds/claude.sh` 早已是 `--permission-mode auto`（註解說明 acceptEdits 會讓每位員工卡在第一個動作）。

## 外部文件：上游 hook（mattpocock/skills，`skills/misc/git-guardrails-claude-code/`，2026-12-19 讀取）

SKILL.md 摘要：PreToolUse hook、matcher `Bash`，擋 `git push`（含 `--force`）、`git reset --hard`、`git clean -f`／`-fd`、`git branch -D`、`git checkout .`／`git restore .`；被擋時 agent 收到一句它無權執行的訊息。

`scripts/block-dangerous-git.sh` 全文：

```bash
#!/bin/bash

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command')

DANGEROUS_PATTERNS=(
  "git push"
  "git reset --hard"
  "git clean -fd"
  "git clean -f"
  "git branch -D"
  "git checkout \."
  "git restore \."
  "push --force"
  "reset --hard"
)

for pattern in "${DANGEROUS_PATTERNS[@]}"; do
  if echo "$COMMAND" | grep -qE "$pattern"; then
    echo "BLOCKED: '$COMMAND' matches dangerous pattern '$pattern'. The user has prevented you from doing this." >&2
    exit 2
  fi
done

exit 0
```

settings 掛法（上游 SKILL.md）：

```json
{ "hooks": { "PreToolUse": [ { "matcher": "Bash", "hooks": [ { "type": "command", "command": "<hook 腳本路徑>" } ] } ] } }
```

上游授權：MIT，copyright Matt Pocock。授權全文在本機有一份：`/home/bal/project/claude-plugins/plugins/sdd/LICENSE-mattpocock-skills`（該檔自上游複製）。

授權全文（逐字，供複製進 `.dkbo/hooks/LICENSE-mattpocock-skills`）：

```
MIT License

Copyright (c) 2026 Matt Pocock

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
