# shellcheck shell=bash
# shellcheck disable=SC2034  # KIND_* are read by lib/kinds.sh after sourcing
# 每個 model 各自宣告它真的支援的 effort（不是 models × efforts 的笛卡兒積）。
KIND_MODEL_EFFORTS="opus:low,medium,high,xhigh,max sonnet:low,medium,high,xhigh,max haiku:low,medium,high,xhigh,max"
# 三檔全換 opus、只用 effort 分檔（2026-09-23，Opus 5.5 發布隔天）：Artificial Analysis 的
# opus/medium 已追平 fable/high、成本約三分之一；Vals 的 Terminal-Bench 2.1 opus 87.6% 對 sonnet 74.5%。
# Anthropic 的〈What a task costs on Opus 5.5〉也說機械式改動留在 Opus 5.5 low，Sonnet/Haiku 只給查找、不給寫碼。
# 2026-09-30 Sonnet 5.5 更新後的 AA（分數／每題成本／總回應時間）：
#   S 段  opus/low 42 $0.55 20.4s  對  sonnet/medium 41 $0.59 6.8s —— 打平而快三倍，是 S 檔候選
#        （舊的 sonnet/low 24 分已作廢，新 sonnet/low 尚無分數）
#   M 段  opus/medium 51 $1.34 31s 仍優於 sonnet/high 47 $1.08、sonnet/xhigh 52 $2.74
#   L 段  opus/high 54 $1.82 42s；opus/xhigh 56 $3.46 137s、opus/max 58 $5.98 691s 邊際太差
# 2026-10-04 S 檔改 sonnet/medium、M 檔改 sonnet/high、L 檔降到 opus/medium（未等實跑數據，
# 使用者直接拍板；之後看 dk-metrics --all 的首次通過率）。opus/high 不再是任何檔位的預設，只在兩處用 --effort high 拉上去：整枝評議
# （dk-review --task --tier L --effort high）與已是 L 檔的第二輪換腦袋（dk-spawn --handoff --tier L --effort high）。
# 品質出問題就退回 M=sonnet/high／L=opus/medium，依據看 dk-metrics --all 的首次通過率。
# sonnet 留在 KIND_MODEL_EFFORTS 供 dk-spawn／dk-leader 的 --model 手動指定。
# 2026-10-08 Haiku 5.5（10/7 發布，第一個有 effort 的 Haiku）進 frontend、backend、it 的 S 檔；KIND_DEFAULT_TIERS 不動。
#   AA：haiku/medium 34 $0.05 TTFT 13.4s、haiku/high 38 $0.08 TTFT 28s（sonnet/medium 41 $0.48 TTFT 2s）。
#   FrontierCode（窄範圍寫碼）medium 41.6% ≈ high 41.9%、max 46.4%；Terminal-Bench 4.0 medium 約 20%、max 39.2%（sonnet 70.6%）。
#   所以單點改動的 frontend、backend 用 medium；多步驟終端操作的 it 用 high；xhigh/max 成本逼近 sonnet、延遲到分鐘級，不用。
#   qa、pm、reviewer 是抓錯的關卡，不換。M 檔不用 haiku/max：成本與 sonnet/high 同級、終端題約一半、TTFT 415s。
#   Claude Code 2.1.293 的 haiku 別名仍指 4.5：使用者層 settings.json 設 env ANTHROPIC_DEFAULT_HAIKU_MODEL=claude-haiku-5-5，
#   別名更新後刪掉即可；這裡只寫別名，不寫版本。品質出問題（看 dk-metrics --all 的首次通過率）退回 sonnet/medium。
# 2026-12-29 M 檔改 sonnet/medium、L 檔改 opus/low，六個角色與領導都照這樣（取代上面 10-04 的 M、L）：同一批小、中、大題目
#   各用 sonnet/medium、opus/low、opus/medium 跑一次（子代理與多窗格各一輪，共 18 次），隱藏測試全過，差別只在花費。
#   子代理：中題 sonnet/medium $1.98、opus/low $2.99；大題 opus/low 8.7 分 $4.29、sonnet/medium 10.8 分 $3.77、
#   opus/medium 15.6 分 $8.24。每種只跑一次；haiku 沒測，S 檔不動。整枝評議與第二輪換腦袋仍用 --effort high 拉上去。
KIND_DEFAULT_TIERS="S=sonnet/medium M=sonnet/medium L=opus/low"
KIND_PROMPT_QUEUES=unknown   # layer-3 smoke updates this: does a prompt sent while working queue?
# auto 而非 acceptEdits：員工的 cwd 是 worktree，但切片、state、report 都在主樹的 .dkbo/ 下，
# acceptEdits 不放行工作區外的讀寫，也不放行任何 shell —— 實跑時每位員工都卡在第一個動作。
# --add-dir 明示主樹，讓「讀自己的切片、寫自己的 state」本來就在授權範圍內。

# 守望對審批的寬限秒數：實跑 5 次審批都在 30 秒到 2 分鐘內自動拒絕、領導 5 次都裁定不重派，
# 所以 dk-watch 先等這麼久、仍卡著才推 [BLOCKED]（150 只比觀察到的最長倒數多 30 秒）。
# codex、agy 不設（視為 0，行為與以前完全相同：當場通知）。
KIND_BLOCK_GRACE_SEC=150

# claude 的審批 herdr 認得（會回 blocked），這兩行是第二道訊號，不是唯一依據。
KIND_BLOCK_RE='Do you want|Allow this|❯ 1\. Yes'
KIND_QUOTA_RE='usage limit|rate limit'
kind_args() { echo "--model $1 --effort $2 --permission-mode auto$(dk_add_dirs)"; }
# CLI 那側的 session 顯示名（session picker 與終端標題）。herdr 的註冊名是另一回事：
# 它只吃 [a-z][a-z0-9_-]{0,31}，放不進 workspace 名字裡的斜線。
kind_session_args() { [ -n "${1:-}" ] && echo "--name $1"; return 0; }
# Remote Control 的旗標，一行一個參數（標題可以含空白，不能用字串接）。只有 dk-leader --run 會用；
# RC 會把對話上傳，所以規劃領導與員工都不帶。
kind_rc_args() { [ -z "${1:-}" ] || printf '%s\n' --remote-control "$1"; }
# 員工專用的 PreToolUse guard（hooks/dk-guard 擋掉已知會跳審批的指令，訊息附替代做法）。
# 只由 dk-spawn、dk-chore 接在 kind_args 後面；dk-leader 不接，所以不併進 kind_args。
# --settings 吃檔案路徑，檔內 command 用 "$DK_ROOT" 展開（員工 pane 的環境變數），.dkbo/ 整個搬走也不用改。
kind_guard_args() { echo "--settings $DK_ROOT/hooks/claude-employee.settings.json"; }
# 領導專用的 SessionStart／Stop hook（hooks/dk-session：清完對話自動補進度、太長時提醒）。只有 dk-leader 會帶。
# 一行一個參數，路徑可以含空白。
kind_leader_args() { printf '%s\n' --settings "$DK_ROOT/hooks/claude-leader.settings.json"; }
kind_mcp_list() { claude mcp list 2>/dev/null | awk -F: 'NF>1{print $1}'; }
