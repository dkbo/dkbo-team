# 清對話自動恢復與雜務測試關卡 — 需求原文

## 人的原話（依序）

> 按照建議全部做到好

> 都對，照這個順序一路做到好

本任務是四個任務的第 2 個：`/clear` 恢復＋小任務測試關卡。

## 外部文件：人貼上的建議第 4、7 點原文

### 4. /clear 後自動恢復
用 SessionStart hook 自動跑 dk-resume，並在 context 偏高時提醒先存狀態，人只要打 /clear。

### 7. 小任務不走多 agent
任務 ≤3 且同一模組時單一 agent 做完即可，多 agent 的 token 約是十幾倍；仍寫進度檔以便接手。

## 領導當時對人說的（不是人的話）

- 第 4 點：「做，改動小」。第 7 點：「有程式雜務，但沒有測試關卡；做，補上測試就好」。
- 「程式雜務比較快，但保護少：沒有計畫審查，也沒有 reviewer；合併時腳本不會自動跑完整測試，只靠員工自己測、領導看過。」

## 現況（領導讀碼，不是人的話）

- `dk-leader` 起的領導沒有掛任何 hook；員工用 `--settings hooks/claude-employee.settings.json` 掛 guard。領導 pane 綁哪個任務看 `.dkbo/.sessions/<pane id>`。
- `/clear` 之後 hook 只能補背景資料，不會讓 AI 自己開始動；要有一則訊息進來它才會繼續。
- `dk-chore-close` 對 `--code` 雜務：先關 pane，再直接 `git merge --no-ff` 進主分支，不跑測試、不看主分支有沒有前進、不拿 `.sessions/merge.lock`。
- BACKLOG：對已結案的任務跑 `dk-resume <任務>` 會重啟守望、改寫已 commit 的 `.task.env`、在 process.md 多記幾行（領導實測）。本任務讓 hook 自動跑 `dk-resume`，這條一定要先修。
