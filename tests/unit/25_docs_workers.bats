load ../helpers
setup() { setup_project; DOC="$DK_ROOT/SUBAGENTS.md"; }
teardown() { teardown_project; }

# 子代理模式的文件斷言（AC11、AC12）。限制逐條只在 SUBAGENTS.md 驗，其他檔只驗指路與自己那段的關鍵句。

has() { # TEXT WORD…
  local t="$1" w; shift
  for w in "$@"; do [[ "$t" == *"$w"* ]] || { echo "缺 $w"; return 1; }; done
}
section() { # FILE HEADING：印出該 ## 節，code block 裡的 ## 不算標題
  H="$2" awk '/^```/{c = !c} !c && /^## /{s = (index($0, ENVIRON["H"]) == 1)} s' "$1"
}
in_order() { # TEXT WORD…：每個字串都在前一個之後
  local t="$1" w; shift
  for w in "$@"; do
    [[ "$t" == *"$w"* ]] || { echo "順序不對或缺 $w"; return 1; }
    t="${t#*"$w"}"
  done
}

@test "workers AC11: SUBAGENTS.md 寫怎麼選、凍結後不能改、需要什麼" {
  sec=$(section "$DOC" '## 怎麼選')
  has "$sec" 'DK_WORKERS' '`panes`' '`subagents`' '--workers' '預設' 'DK_TASK_WORKERS' '不能改' \
    '寫在 `settings.local.env` 不算數' 'DK_LEADER_KIND' 'CLAUDE_CODE_SESSION_ID' '不在 herdr 裡才需要'
}

@test "workers AC11: SUBAGENTS.md 有差別表，兩種模式並列" {
  sec=$(section "$DOC" '## 差別')
  has "$sec" '| | 多窗格 | 子代理 |'
  for w in herdr kind 派工 交棒 送訊 叫醒 互傳 守望 危險指令 權限 結波 清對話; do
    grep -E '^\|' <<< "$sec" | grep -qF -- "$w" || { echo "差別表缺 $w"; false; }
  done
}

@test "workers AC11: SUBAGENTS.md 照順序寫完整個流程，每一步是真的指令" {
  sec=$(section "$DOC" '## 走一遍')
  in_order "$sec" 'dk-task-new' 'dk-brief-review' '--gate1' 'dk-leader <短名> --run' 'dk-wave-open' 'dk-spawn <角色>' \
    '.agent.json' 'Agent 工具' '--agent-id' '[DONE]' 'dk-msg' 'SendMessage' 'dk-review-pack' 'dk-wave-close' 'dk-review-pack --task' 'dk-task-close'
  has "$sec" '一字不改' '馬上登記' 'dev-done wave' '同一個 session' 'dk-spawn qa'
  has "$sec" 'rework <波> <成員> qa' '兩者都等 dev 全員完成才派' '看到它才往下走' '`[ANSWER]`'
  in_order "$sec" 'dk-review-pack --task' '逐位 `dk-wave-close --agent <agent>`' '`dk-task-close`'
  for w in $(grep -oE '\bdk-[a-z]+(-[a-z]+)*' "$DOC" | sort -u); do
    [ -x "$DK_ROOT/bin/$w" ] || [ -x "$DK_ROOT/hooks/$w" ] || { echo "沒有 $w 這支"; false; }
  done
}

@test "workers AC11: 文件裡 dk-* 後面帶的旗標，那支腳本都收" {
  { cat "$DOC"; section "$DK_ROOT/PROTOCOL.md" '## 子代理模式'; } | grep -oE '`dk-[a-z-]+ [^`]*`' | tr -d '`' > spans.txt
  n=0
  while read -r cmd rest; do
    for w in $(grep -oE -- '--[a-z][a-z0-9-]*' <<< "$rest"); do
      n=$((n + 1))
      grep -vE '^[[:space:]]*#' "$DK_ROOT/bin/$cmd" | grep -qE -- "$w([^a-z0-9-]|\$)" || { echo "$cmd 沒有 $w"; false; }
    done
  done < spans.txt
  [ "$n" -ge 12 ] || { echo "只抓到 $n 個旗標"; false; }
}

@test "workers AC11: SUBAGENTS.md 引用的輸出與紀錄字樣跟腳本一致" {
  while IFS='|' read -r f w; do
    grep -qF -- "$w" "$DOC" || { echo "SUBAGENTS.md 缺 $w"; false; }
    grep -qF -- "$w" "$DK_ROOT/$f" || { echo "$f 沒有 $w"; false; }
  done <<'LIST'
bin/dk-msg|用 SendMessage 送給
bin/dk-msg|dev-done wave
bin/dk-spawn|effort-unapplied
bin/dk-spawn|model-override
bin/dk-wave-close|沒登記 agentId
bin/dk-wave-close|還沒交件
bin/dk-resume|同一個 session → SendMessage 給
bin/dk-resume|session 不同
bin/dk-watch|watch: 子代理模式不用守望
LIST
}

@test "workers AC11: SUBAGENTS.md 逐條寫限制" {
  sec=$(section "$DOC" '## 限制')
  has "$sec" '只支援 Claude' '--kind claude' '--kinds claude' '不會自動換'
  has "$sec" '沒有守望' '逾時' '額度' 'dk-kind down claude' '一位都派不出去' 'dk-kind up claude'
  has "$sec" '沒有 dk-guard' '停止條件'
  has "$sec" '不能互傳' '每一位做完都會叫醒領導' '不能再開子代理'
  has "$sec" '領導的 session' 'Esc'
  has "$sec" '2.1.292' 'effort-unapplied' 'CLAUDE_CODE_SUBAGENT_MODEL_FORCE' 'CLAUDE_CODE_EFFORT_LEVEL'
  has "$sec" '雜務' '佇列' 'BOSS' '第二位領導' '仍需 herdr' 'dk-ship' '桌面通知'
  has "$sec" 'hooks/dk-session' 'herdr 沒啟動' 'install.sh' '只警告'
}

@test "workers AC11: SUBAGENTS.md 寫一個 session 一個任務、叫不醒領導的通知、送不到雜務員工" {
  sec=$(section "$DOC" '## 限制')
  has "$(grep -F '一個 session 一次只帶一個任務' <<< "$sec")" 'dk-resume <短名>' '記到'
  has "$(grep -F '叫不醒領導' <<< "$sec")" 'dk-pending' 'dk-ship' 'CI' '審查' 'messages.log' 'undelivered' '未處理訊息'
  has "$(grep -F '桌面通知仍走 herdr' <<< "$sec")" 'PR 可以合併' '沒有桌面通知' '只進 `dk-pending`'
  has "$(grep -F '雜務員工' <<< "$sec")" 'dk-msg' '送不到' 'pane'
  has "$(grep -F '等於停住' <<< "$sec")" '不帶 `--kind`' '只警告'
}

@test "workers AC11: SUBAGENTS.md 清對話節：已交件看最後一次派出或指派之後，重派的人先看 messages.log" {
  sec=$(section "$DOC" '## 清對話')
  has "$sec" '最後一次派出或指派之後有他的 `[DONE]` 或 `[FIXED]`' '最後一次 `[DONE]` 或 `[FIXED]` 之後' '每一則 `[TASK]`、`[BUG]` 都還沒做完' '`[QUESTION]` 不算回過' '不用再送一次'
}

@test "workers AC11: SUBAGENTS.md 寫明結波停不了子代理，--force 之前先 TaskStop" {
  sec=$(section "$DOC" '## 結波')
  has "$sec" '停不了' '`--force` 之前，先用 TaskStop' 'commit' '冒充' '同名' '蓋掉' '還沒交件' '--agent-id'
}

@test "workers AC11: SUBAGENTS.md 寫 /clear 之後照 dk-resume 印的做" {
  sec=$(section "$DOC" '## 清對話')
  has "$sec" '/clear' 'dk-resume <短名>' '--resume' '沒有保證' '沒有實測' 'dk-wave-close --agent' 'TaskStop'
  has "$sec" '已經交件的人不用重派' '照常審查、裁定、結波' '做到一半' '還要再送訊息給他'
  for w in 'not running inside herdr' 'no task bound to this pane'; do
    has "$sec" "$w"; grep -qF -- "$w" "$DK_ROOT/lib/common.sh"
  done
}

@test "workers AC11: 三份 README 有自己的一段並指到 SUBAGENTS.md" {
  sec=$(section "$REPO_ROOT/README.md" '## 員工方式')
  has "$sec" 'DK_WORKERS="subagents"' '--workers subagents' '](.dkbo/SUBAGENTS.md)' '預設' '只支援 Claude' 'herdr'
  sec=$(section "$REPO_ROOT/README.en.md" '## Worker mode')
  has "$sec" 'DK_WORKERS="subagents"' '--workers subagents' '](.dkbo/SUBAGENTS.md)' 'default' 'Claude only' 'herdr'
  sec=$(section "$DK_ROOT/README.md" '## 員工方式')
  has "$sec" 'DK_WORKERS="subagents"' '--workers subagents' '](SUBAGENTS.md)' '預設' '只支援 Claude' 'herdr'
  has "$(section "$DK_ROOT/README.md" '## 前置需求')" '子代理'
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    line=$(grep -E '^  settings\.env ' "$f"); has "$line" DK_WORKERS
  done
}

@test "workers AC11: ENTRY、LEADER、PROTOCOL 各有自己那句" {
  has "$(cat "$DK_ROOT/ENTRY.md")" '子代理' '不要跑 `dk-whoami`' '照派你的提示'
  line=$(grep -F 'SUBAGENTS.md' "$DK_ROOT/LEADER.md")
  has "$line" '--workers' 'DK_WORKERS' '仍需 herdr' '你自己開'
  sec=$(section "$DK_ROOT/PROTOCOL.md" '## 子代理模式')
  has "$sec" 'SUBAGENTS.md' '--as' '--task' '只能寄給 leader' '結束這一輪' '不能互傳' '首段提示'
}

@test "workers AC11: plan、run、init 篇各有自己那句" {
  line=$(grep -F '1. `dk-task-new' "$DK_ROOT/skills/plan/SKILL.md"); has "$line" '--workers' 'SUBAGENTS.md'
  sec=$(section "$DK_ROOT/skills/run/SKILL.md" '## 第 0 步')
  has "$sec" 'DK_TASK_WORKERS' 'SUBAGENTS.md' '不結束 turn'
  line=$(grep -F '2. 對該波每位成員' "$DK_ROOT/skills/run/SKILL.md")
  has "$line" 'dev 全員完成' '才派 qa' '由你轉' '"rework <波> <成員> qa"' '自己記'
  has "$(grep -E '^2f\. ' "$DK_ROOT/skills/init/SKILL.md")" 'DK_WORKERS' 'panes' 'subagents' 'SUBAGENTS.md'
  has "$(grep -E '^3\. ' "$DK_ROOT/skills/init/SKILL.md")" '十五鍵' '`DK_WORKERS`'
}

@test "workers AC12: CHANGELOG 小檔有功能、升級說明與測試行，不含私人資訊" {
  text=$(changes_text 2026-12-27-subworkers 'DK_WORKERS')
  has "$text" '- feat(' 'DK_WORKERS' '--workers' 'SUBAGENTS.md' '升級（subworkers）：' '預設' 'install.sh'
  f="$REPO_ROOT/changes/2026-12-27-subworkers.md"
  if [ -f "$f" ]; then   # 出版後小檔併進 CHANGELOG，測試行換了寫法
    refute_grep -vE '^(- |  |$)' "$f"
    [ "$(grep -c '^- 測試：' "$f")" -eq 1 ]
    line=$(grep '^- 測試：+' "$f"); has "$line" 59_workers_task 60_workers_dispatch 25_docs_workers
    total=${line#*+}; total=${total%%（*}; sum=0
    for n in $(grep -oE ' [0-9]+[、）]' <<< "$line" | tr -dc '0-9\n'); do sum=$((sum + n)); done
    [ "$sum" -eq "$total" ] || { echo "條數加起來是 $sum，寫的是 $total"; false; }
  fi
  for f in "$DOC" "$REPO_ROOT/changes/2026-12-27-subworkers.md"; do
    [ -f "$f" ] || continue
    refute_grep -E '[[:alnum:]._-]+@[[:alnum:]-]+\.[a-z]|env_[0-9A-Za-z]|session_[0-9A-Za-z]|/home/|/root/|/Users/|claude-(opus|sonnet|haiku)-' "$f"
  done
}
