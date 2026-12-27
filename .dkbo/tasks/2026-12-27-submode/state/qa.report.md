## 做了什麼
- 在 scratchpad 建新暫存專案（只複製 .dkbo 的 bin lib hooks kinds roles skills templates methods 與根層檔；tasks 用範本種子；DK_TEST_CMD 改 `test -f hello.txt`、DK_PR_BASE 清空），PATH 前放假 herdr（被呼叫就記錄並 exit 97），HERDR_ENV 未設。
- 照 plan／run 篇走完：task-new --staff subagent → brief-check → brief-review → sub id/done → recheck → wave-close --agent → gate1 → leader --run → wave-open → spawn（含 --handoff）→ review-pack → review → wave-close → task-close（等人結案）。子代理沒有真派，state／report 手寫。結案 merged，假 herdr 全程未被呼叫。
- 沒有改任何受版控的檔（只寫自己的 state／report）；沒有用 rm；沒有指令被擋。

## 逐條驗證（判定與方式）
- AC1 過：手動（--staff foo 被拒；.task.env 有 DK_STAFF、process 有 `staff subagent`；改 settings 成 panes 後任務仍是子代理；無 DK_STAFF 鍵的舊任務帶繼承的 DK_STAFF=subagent 仍走 panes 的 herdr 檢查）＋58_submode #1–3。
- AC2 過：手動整串＋#4。
- AC3 過：手動（派工單、--tier S --model sonnet → sonnet/medium、spawn／model 行、.panes；CLAUDE_CODE_EFFORT_LEVEL 設有警告、沒設沒有；--handoff 印 TaskStop 舊 ID）＋#5、#6。
- AC4 過：手動（--kind、DK_REVIEW_KINDS 含熔斷 codex、--kinds、角色檔 kind、brief 審查欄 kinds:、DK_LEADER_KIND；失敗時沒有新派工單）＋#7、#8、#20。
- AC5 過：手動（佇列短名帶 --staff subagent 被拒；預設 subagent 的佇列任務走 panes 分支）＋#9（建成 panes 與說明行只由 bats 驗）。
- AC6 過：手動（沒 ID 非零；有 ID 印 SendMessage 與絕對路徑；state 未完成、沒改過被拒；dev 全員完成；返工後再記一次）＋#10、#11、#16、#17。
- AC7 過：手動（第二個被拒並指名；移開 .sessions/subagent 後 dk-resume 重綁；dk-watch 不啟動）＋#12、#22。
- AC8 過：手動（主樹新檔、README 改動被拒並列路徑，訊息含別的任務結案與 --force 說明）；舊髒檔再改、多 commit 由 #13–15。
- AC9 過：人工讀 diff（兩份 README、.dkbo/README、run／plan／init、LEADER、PROTOCOL）＋59_submode_docs 7 條。

## 測試
- `tests/lib/bats-core/bin/bats tests/unit/58_submode.bats tests/unit/59_submode_docs.bats`：29/29 ok（每條後有一行 `getcwd() failed` 雜訊，不影響結果）。沒跑全套。
- 暫存專案手動流程：如上。
- 沒驗：真子代理（AC10，領導做）、AC11、shellcheck（本機沒裝）、bash 3.2、多 repo。

## 自我審查
手寫 state／report 只能證明腳本接受的形狀，不能證明真子代理照派工單做得到。

## 疑慮
Minor（不擋 AC，建議 backend 順手補）：
1. `dk-msg` 對已交付的 dev 印「做完…回 [FIXED]」，但 `.dkbo/skills/run/SKILL.md:16`（收件步驟）只寫 `[DONE]` 才跑 `dk-sub done`，沒寫 `[FIXED]`。照做的話返工後不會再記 `sub-done`／`dev-done`（AC6 的「返工後再交再記一次」要靠領導自己想到）。實測 `[FIXED]` 情境下跑 `dk-sub done` 可正常記錄。建議該句改成「回 `[DONE]` 或 `[FIXED]`」。
2. 同源：`.dkbo/PROTOCOL.md` 子代理模式段與派工單（lib/prompt.sh）列出的最後回覆類型是 `[DONE]`／`[ESCALATE]`／`[BUG]`，沒有 `[FIXED]`。
