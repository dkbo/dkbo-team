load ../helpers
setup() { setup_project; DOC="$DK_ROOT/SUBAGENTS.md"; }
teardown() { teardown_project; }

# 子代理模式（subagents）的文件斷言（AC11）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; return 1; }
  done
}

section() { # FILE HEADING：印出該 ## 節的內文（code block 裡的 ## 不算標題）
  awk -v h="## $2" '/^```/{c = !c} !c && /^## /{s = ($0 == h); next} s' "$1"
}

zh_head='派工方式：多窗格或子代理'
en_head='Dispatch mode: panes or subagents'

# 三份 README 的那一節共通要有的字面值
common=(DK_WORKERS '--workers subagents' '--workers panes' 'dk-task-new' '2.1.292' 'dk-resume' '--resume'
  CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_EFFORT_LEVEL 'BOSS' '/clear' 'SUBAGENTS.md')

table_rows() { grep -c '^|' "$1"; }

@test "subworker AC11: 兩份中文 README 有怎麼選、對照表與限制" {
  for f in "$REPO_ROOT/README.md" "$DK_ROOT/README.md"; do
    section "$f" "$zh_head" > s.txt
    [ -s s.txt ] || { echo "$f 沒有「$zh_head」一節"; false; }
    has s.txt "${common[@]}" '```bash' '| 多窗格 | 子代理 |' \
      '只支援 Claude' '信任' 'guard' '守望' '逾時' '卡審批' '額度' '熔斷' '直接傳訊' '重派' \
      '叫醒領導' '佇列' '雜務' '固定' '指定值' '自動補進度' '太長' '換 kind'
    [ "$(table_rows s.txt)" -ge 8 ] || { echo "$f 對照表太短"; false; }
  done
}

@test "subworker AC11: 英文 README 同一節" {
  f="$REPO_ROOT/README.en.md"
  section "$f" "$en_head" > s.txt
  [ -s s.txt ] || { echo "沒有「$en_head」一節"; false; }
  has s.txt "${common[@]}" '```bash' '| panes | subagents |' 'Claude only' 'trust' 'guard' \
    'watcher' 'timeout' 'approval' 'quota' 'breaker' 'message each other' 're-dispatch' \
    'wakes the leader' 'queue' 'chore' 'requested' 'restore' 'too long' 'switch kind'
  [ "$(table_rows s.txt)" -ge 8 ]
}

@test "subworker AC11: 三份 README 不再把 herdr 寫成無條件前置" {
  section "$REPO_ROOT/README.md" '快速開始' | grep -F '子代理' | grep -qF 'herdr'
  section "$REPO_ROOT/README.en.md" 'Quick start' | grep -F 'subagent' | grep -qF 'herdr'
  section "$DK_ROOT/README.md" '前置需求' | grep -F '子代理' | grep -qF 'herdr'
}

@test "subworker AC11: SUBAGENTS.md 集中寫細節，標查證版本與官方文件" {
  [ -f "$DOC" ]
  has "$DOC" '2.1.358' '2.1.292' '2026-12-26' \
    'https://code.claude.com/docs/en/sub-agents' 'https://code.claude.com/docs/en/hooks' \
    'https://code.claude.com/docs/en/permission-modes' \
    'DK_WORKERS' '--workers' 'DK_TASK_WORKERS' 'CLAUDECODE' '.claude/agents/dkbo-worker.md' \
    'subagent_type' 'run_in_background' '.dispatch.md' 'agent-id' 'SendMessage' 'ToolSearch' \
    'dev-done' 'No transcript found for agent ID' 'dk-resume' '--resume' \
    'CLAUDE_CODE_SUBAGENT_MODEL_FORCE' 'CLAUDE_CODE_EFFORT_LEVEL' 'model-override' \
    '信任' 'disallowedTools' 'guard.log' '--kinds claude' '子代理模式不用守望' '64'
}

@test "subworker AC11: 公開文件不含 email 與 session 連結" {
  for f in "$DOC" "$REPO_ROOT/changes/2026-12-26-subworker.md"; do
    [ -f "$f" ] || continue
    refute_grep -nE '[[:alnum:]._-]+@[[:alnum:]-]+\.[a-z]|claude\.ai/code/session|session_[0-9A-Za-z]{6}' "$f"
  done
}

@test "subworker AC11: LEADER 與 PROTOCOL 寫子代理怎麼做，行數上限不變" {
  has "$DK_ROOT/LEADER.md" '子代理' 'SUBAGENTS.md' 'Agent 工具'
  [ "$(wc -l < "$DK_ROOT/LEADER.md")" -le 30 ]
  f="$DK_ROOT/PROTOCOL.md"
  has "$f" '子代理' 'SUBAGENTS.md' '派工檔' 'dev-done'
  [ "$(wc -l < "$f")" -le 120 ]
}

@test "subworker AC11: run 篇第 0 步同一個 session 接著跑，且有 dev-done 後叫 qa" {
  f="$DK_ROOT/skills/run/SKILL.md"
  section "$f" '第 0 步：交棒（每次進本篇先看這一條）' > s0.txt
  has s0.txt '子代理' 'dk-leader <short> --run' '同一個 session'
  section "$f" '跑一波' > w.txt
  grep -F 'dev-done' w.txt | grep -F 'qa' | grep -qF '續傳訊'
  has "$f" 'SUBAGENTS.md' 'agent-id' 'SendMessage'
  [ "$(wc -l < "$f")" -le 60 ]
}

@test "subworker AC11: plan、brain、init 篇補子代理該做的事，行數上限不變" {
  has "$DK_ROOT/skills/plan/SKILL.md" '--workers' 'SUBAGENTS.md'
  has "$DK_ROOT/skills/brain/SKILL.md" '子代理' '雜務固定用多窗格' 'SUBAGENTS.md'
  has "$DK_ROOT/skills/init/SKILL.md" 'DK_WORKERS' '最多問三題' 'dk-detect' 'SUBAGENTS.md'
  [ "$(wc -l < "$DK_ROOT/skills/plan/SKILL.md")" -le 25 ]
  [ "$(wc -l < "$DK_ROOT/skills/brain/SKILL.md")" -le 40 ]
  [ "$(wc -l < "$DK_ROOT/skills/init/SKILL.md")" -le 22 ]
}

@test "subworker AC11: ENTRY、CLOUD、status-schema" {
  has "$DK_ROOT/ENTRY.md" '派工檔' '以派工檔的身分為準'
  refute_grep -q 'LEADER\.md' "$DK_ROOT/ENTRY.md"
  grep -F '子代理' "$DK_ROOT/CLOUD.md" | grep -qF '不用裝 herdr'
  grep -E '^\| `workers` \|' "$DK_ROOT/status-schema.md" | grep -F '`panes`' | grep -qF '`subagents`'
}

@test "subworker AC11: changes 小檔在時格式合規" {
  txt=$(changes_text 2026-12-26-subworker 'DK_WORKERS') || { echo "讀不到本任務條目"; false; }
  for w in 'feat(' 'DK_WORKERS' '--workers' '升級（'; do
    [[ "$txt" == *"$w"* ]] || { echo "條目缺 $w"; false; }
  done
  f="$REPO_ROOT/changes/2026-12-26-subworker.md"
  [ -f "$f" ] || return 0
  bad=$(grep -vnE '^(- |  |$)' "$f" || true)
  [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -c '^- 測試：' "$f")" -le 1 ]
}

@test "subworker AC11 返工: guard 擋子代理的清單，與沒信任資料夾時的殘留風險" {
  section "$DOC" '權限與 guard' > g.txt
  has g.txt 'agent_id' 'dk-pending' 'answer' 'grant' 'drop' 'dk-ship' 'dk-queue' 'dk-task-new' 'dk-task-close' \
    'dk-wave-open' 'dk-wave-close' 'dk-spawn' 'dk-review' 'dk-brief-review' 'dk-leader' 'DK_AGENT' '殘留風險' '不是安全邊界'
  for f in "$REPO_ROOT/README.md" "$DK_ROOT/README.md"; do
    section "$f" "$zh_head" | grep -F '沒信任' | grep -qF '只准人或領導' || { echo "$f 限制缺殘留風險"; false; }
  done
  section "$REPO_ROOT/README.en.md" "$en_head" | grep -F 'trusted' | grep -qF 'only you or the leader'
  section "$DK_ROOT/README.md" '員工 guard' | grep -F '子代理' | grep -qF 'agent_id'
}

@test "subworker AC11 返工: 重派前先停掉舊的子代理" {
  section "$DOC" '換 session 或 /clear' > r.txt
  has r.txt '先停掉舊的' 'TaskStop' '同一份 state'
  section "$DK_ROOT/skills/run/SKILL.md" '第 0 步：交棒（每次進本篇先看這一條）' | grep -qF '先停掉舊的'
  [ "$(wc -l < "$DK_ROOT/skills/run/SKILL.md")" -le 60 ]
}

@test "subworker AC11 返工: 主樹警告也看 commit" {
  refute_grep -F '只看工作樹' "$DOC"
  section "$DOC" '波與審查' | grep -F 'dk-wave-close' | grep -qF 'commit'
}

@test "subworker AC11 返工2: guard 實際擋子代理的每一支 dk-*，SUBAGENTS.md 都有列" {
  section "$DOC" '權限與 guard' > g.txt
  miss=""; n=0
  for f in "$DK_ROOT"/bin/dk-*; do
    name=${f##*/}
    run env -u DK_AGENT -u DK_TASK_DIR "$DK_ROOT/hooks/dk-guard" \
      <<< "{\"agent_id\":\"a1\",\"tool_input\":{\"command\":\"$name x\"}}"
    [ "$status" -eq 2 ] || continue
    n=$((n+1))
    grep -qE -- "\`$name(\`| )" g.txt || miss="$miss $name"
  done
  [ "$n" -ge 12 ] || { echo "guard 只擋了 $n 支，探測方式可能壞了"; false; }
  [ -z "$miss" ] || { echo "SUBAGENTS.md 的 guard 名單缺:$miss"; false; }
}

@test "subworker AC11 返工2: 看子指令的放行哪些、已知擋不到" {
  section "$DOC" '權限與 guard' > g.txt
  has g.txt 'dk-kind up' 'down' 'dk-title set' 'auto' '已知擋不到'
  grep -F '`dk-boss`' g.txt | grep -F '`status`' | grep -qF '`pending`'
  grep -F '`dk-ws`' g.txt | grep -F '`list`' | grep -qF '`check`'
}

@test "subworker AC11 返工2: 半成品有 ignored 檔時改名留著，寫明留在哪" {
  section "$DOC" '流程' | grep -F '交棒' | grep -F 'ignore' | grep -qF '改名'
}

@test "subworker AC12: TaskStop 停子代理寫成實測過" {
  grep -F 'TaskStop' "$DOC" > t.txt
  [ -s t.txt ]
  refute_grep -F '未實測' t.txt
  grep -F '實測' t.txt | grep -F 'agentId' | grep -qF 'Bash'
}

@test "subworker AC12: 端到端跑成與它的範圍" {
  refute_grep -F '尚未驗證' "$DOC"
  for w in '端到端' '2.1.358' '單波' '一位 dev' '沒有 qa'; do
    grep -F '端到端' "$DOC" | grep -qF -- "$w" || { echo "SUBAGENTS.md 端到端那行缺 $w"; false; }
  done
  txt=$(changes_text 2026-12-26-subworker 'DK_WORKERS') || { echo "讀不到本任務條目"; false; }
  line=$(grep -F '整套流程的端到端實跑' <<<"$txt")
  for w in '2.1.358' '單波' '一位 dev' '沒有 qa'; do
    [[ "$line" == *"$w"* ]] || { echo "changes 端到端那行缺 $w"; false; }
  done
  [[ "$line" != *'尚未驗證'* ]]
}

@test "subworker AC12: claude -p 當領導的權限，與換 session 沒 dk-resume 的訊息" {
  section "$DOC" '權限與 guard' | grep -F 'claude -p' | grep -F '拒絕' | grep -qF '`auto`'
  section "$DOC" '換 session 或 /clear' | grep -F 'not running inside herdr' | grep -qF 'dk-resume <短名>'
}

@test "subworker AC11: 子代理只能跑不帶名字的 dk-resume" {
  section "$DOC" '權限與 guard' > g.txt
  refute_grep -E '其他照常.*`dk-resume`' g.txt
  grep -F '`dk-resume`' g.txt | grep -F '不帶名字' | grep -F '擋' | grep -F '只看不綁' | grep -qF '`DK_*`'
}

@test "lightroute: SUBAGENTS.md 寫已結束的判準、超時提醒、審查指定模型、輕量雜務，舊句子不在" {
  section "$DOC" '已結束的判準' > e.txt
  has e.txt '.sessions/subagents/' 'dk-subagent-mark' 'SubagentStop' 'background_tasks' '2026-12-27' 'TaskStop' '[DONE]' '實測'
  section "$DOC" '超時提醒' > o.txt; has o.txt 'DK_REVIEW_TIMEOUT_MIN' 'DK_WAVE_TIMEOUT_MIN' 'stderr' '最後一次指派'
  section "$DOC" '派工' > p.txt; has p.txt '`--model M`' '一位都不派' '只用在替補'
  section "$DOC" '輕量雜務' > l.txt; has l.txt '--light' '--agent-id' '--review' '--fix' '--stopped' '-rv'
  refute_grep -F '雜務也固定多窗格' "$DOC"; refute_grep -F '佇列、BOSS、雜務固定多窗格' "$DOC"; refute_grep -F '逾時、卡審批、額度不會自動通知' "$DOC"
}
