load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 窗格模式與子代理模式二選一的文件斷言（subworker AC15–AC17）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; return 1; }
  done
}

section() { # FILE HEADING：印出該 ## 節的內文（code block 裡的 ## 不算標題）
  awk -v h="## $2" '/^```/{c = !c} !c && /^## /{s = ($0 == h); next} s' "$1"
}

SUBAGENTS_URL='https://code.claude.com/docs/en/sub-agents'
ENV_URL='https://code.claude.com/docs/en/env-vars'

@test "subworker AC15: 兩份中文 README 各有「窗格或子代理」：怎麼選、差別表、官方連結與查證日期" {
  for f in "$REPO_ROOT/README.md" "$DK_ROOT/README.md"; do
    section "$f" '窗格或子代理' > s.txt
    has s.txt 'DK_WORKERS="panes"' 'DK_WORKERS="subagents"' '--workers subagents' '.dkbo/install.sh --workers subagents' \
      '窗格模式' '子代理模式' '不能中途改' "$SUBAGENTS_URL" "$ENV_URL" '2026-12-27'
    [ "$(grep -c '^|' s.txt)" -ge 7 ] || { echo "$f 沒有差別表"; false; }
    [ "$(grep -n '^|' s.txt | head -1 | cut -d: -f1)" -gt "$(grep -nF 'DK_WORKERS' s.txt | head -1 | cut -d: -f1)" ]
  done
}

@test "subworker AC15: 兩份中文 README 的限制逐項都在" {
  for f in "$REPO_ROOT/README.md" "$DK_ROOT/README.md"; do
    section "$f" '窗格或子代理' > s.txt
    has s.txt '只支援 Claude' '沒有員工 guard' '沒有守望' '不能直接叫醒' '`/clear`' '重派' '看不到即時畫面' 'TaskStop' \
      'CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1' 'CLAUDE_CODE_EFFORT_LEVEL' 'CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH=1'
    grep -F '仍要 herdr' s.txt > need.txt
    has need.txt '雜務' '佇列' 'BOSS' '第二位領導' 'dk-verify' '因為'
    grep -F '桌面通知' s.txt > notify.txt
    has notify.txt 'dk-pending' 'dk-ship' '不影響流程'
    grep -F '官方文件沒寫' s.txt | grep -qF '/clear'
  done
}

@test "subworker AC15: README.en.md 同步" {
  section "$REPO_ROOT/README.en.md" 'Panes or subagents' > s.txt
  has s.txt 'DK_WORKERS="panes"' 'DK_WORKERS="subagents"' '--workers subagents' '.dkbo/install.sh --workers subagents' \
    "$SUBAGENTS_URL" "$ENV_URL" '2026-12-27' 'Claude only' 'No worker guard' 'No watcher' '`/clear`' \
    'live screen' 'TaskStop' 'CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1' 'CLAUDE_CODE_EFFORT_LEVEL' \
    'CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH=1' 'dk-pending' 'dk-ship' 'do not say'
  [ "$(grep -c '^|' s.txt)" -ge 7 ]
  grep -F 'still need herdr' s.txt > need.txt
  has need.txt 'Chores' 'queue' 'BOSS' 'second leader' 'dk-verify' 'because'
}

@test "subworker AC15: 設定鍵清單有 DK_WORKERS，快速開始指到子代理模式" {
  grep -E '^  settings\.env ' "$REPO_ROOT/README.md" | grep -qF 'DK_WORKERS'
  grep -E '^  settings\.env ' "$REPO_ROOT/README.en.md" | grep -qF 'DK_WORKERS'
  section "$REPO_ROOT/README.md" '快速開始' | grep -qF -- '--workers subagents'
  section "$REPO_ROOT/README.en.md" 'Quick start' | grep -qF -- '--workers subagents'
  section "$DK_ROOT/README.md" '前置需求' | grep -qF '子代理模式'
}

@test "subworker AC16: run 篇的子代理模式一節可以照抄跑完一輪" {
  section "$DK_ROOT/skills/run/SKILL.md" '子代理模式' > s.txt
  has s.txt 'DK_TASK_WORKERS="subagents"' 'dk-leader <short> --run' '不結束這個 turn' 'dk-resume <任務>' \
    'dk-spawn <角色>' 'Agent 工具' 'subagent_type' 'dk-spawn --started <agent> <agent-id>' \
    '完成通知' 'dev-done wave N' 'dk-review-pack N' 'dk-wave-close' \
    '轉達' 'dk-msg --as' 'SendMessage' '權限' 'API 錯誤' '額度' 'TaskStop' '--handoff' '`/clear`' '--resume' '不換 kind'
  # 派工三步的順序
  [ "$(grep -oE 'subagent_type|--started <agent>' s.txt | head -1)" = subagent_type ]
}

@test "subworker AC16: run 篇第 0 步寫明子代理模式不比 HERDR_PANE_ID" {
  section "$DK_ROOT/skills/run/SKILL.md" '第 0 步：交棒（每次進本篇先看這一條）' > s.txt
  grep -F 'DK_TASK_WORKERS="subagents"' s.txt | grep -F '不比' | grep -qF 'DK_ROOT_PANE'
}

@test "subworker AC16: PROTOCOL 寫員工在子代理模式怎麼回報" {
  section "$DK_ROOT/PROTOCOL.md" '子代理模式' > s.txt
  has s.txt 'dk-msg --as <你的 agent 名> leader' '切片' '不帶 `--as`' '`cd`' 'export' 'dk-whoami' '不得再開子代理' \
    '最後回覆只寫一句' '轉達' '沒有 guard' 'DK_ROOT' 'AskUserQuestion' 'status: done'
}

@test "subworker AC16: LEADER、plan、brain、ENTRY 都指到子代理模式的做法" {
  has "$DK_ROOT/LEADER.md" 'DK_TASK_WORKERS' '子代理模式' 'Agent 工具' '--started' 'SendMessage' 'TaskStop' '完成通知'
  section "$DK_ROOT/skills/plan/SKILL.md" '子代理模式' > plan.txt
  has plan.txt '--workers subagents' 'DK_WORKERS' '--kinds claude' 'Agent 工具' '--started' 'SendMessage' '--recheck' '佇列' '不能中途改'
  section "$DK_ROOT/skills/brain/SKILL.md" '子代理模式' > brain.txt
  has brain.txt 'dk-chore' 'herdr' '評議波' '--kind claude' '--started' 'SendMessage'
  grep -F '子代理' "$DK_ROOT/ENTRY.md" | grep -F 'dk-whoami' | grep -qF '不算數'
}

@test "subworker AC16: init 篇寫沒有 herdr 時怎麼做，鍵數同步" {
  f="$DK_ROOT/skills/init/SKILL.md"
  grep '^1\. ' "$f" | grep -F '沒有 herdr' | grep -qF 'PATH'
  grep '^2a\. ' "$f" | grep -F '沒有 herdr' | grep -qF 'DK_LEADER_KIND="claude"'
  grep '^1b\. ' "$f" > mode.txt
  has mode.txt 'DK_WORKERS' 'panes' 'subagents' '2.1.292'
  grep '^3\. ' "$f" > keys.txt
  has keys.txt '十五鍵' '`DK_WORKERS`'
  refute_grep -F '十四鍵' "$f"
}

@test "subworker: 有動到的規範檔沒有超過長度上限" {
  [ "$(wc -l < "$DK_ROOT/LEADER.md")" -le 30 ]
  [ "$(wc -l < "$DK_ROOT/PROTOCOL.md")" -le 120 ]
  [ "$(wc -l < "$DK_ROOT/skills/run/SKILL.md")" -le 60 ]
  [ "$(wc -l < "$DK_ROOT/skills/plan/SKILL.md")" -le 25 ]
  [ "$(wc -l < "$DK_ROOT/skills/brain/SKILL.md")" -le 40 ]
}

@test "subworker AC17: 變更紀錄寫了兩種模式、預設不變與升級說明" {
  changes_text 2026-12-27-subworker 'DK_WORKERS' > c.txt
  has c.txt '- feat(workers):' 'DK_WORKERS' 'panes' 'subagents' '--workers' '升級（subworker）：' '預設' '- docs('
}
