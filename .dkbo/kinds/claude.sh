# shellcheck shell=bash
# shellcheck disable=SC2034  # KIND_* are read by lib/kinds.sh after sourcing
# 每個 model 各自宣告它真的支援的 effort（不是 models × efforts 的笛卡兒積）。
KIND_MODEL_EFFORTS="opus:low,medium,high,xhigh,max sonnet:low,medium,high,xhigh,max haiku:low,medium,high,xhigh,max"
# 兩種配法，settings.env 的 DK_PROFILE 選一個：lead＝領導與規劃、work＝做事的人（不分工作難易）、review＝計畫審查、程式審查與總審。
# 2026-12-30 使用者拍板（取代原本 S/M/L 三檔）。依據是同一批題目各跑一次的評測：sonnet/medium 花費最低、第一次漏的小缺口最多，
# opus/medium 漏得最少，所以做事用前者、抓漏用後者。混搭本身還沒實測，品質看 dk-metrics --all 的首次通過率。
# 角色檔自己寫了 tiers: 的照角色檔；--model、--effort 逐次覆寫。只寫別名，不寫版本。
KIND_PROFILES="efficient:lead=opus/medium,work=sonnet/medium,review=opus/medium economy:lead=sonnet/medium,work=sonnet/medium,review=sonnet/medium"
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
