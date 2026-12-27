load ../helpers
setup() { setup_project; S="$REPO_ROOT/.dkbo/skills"; }
teardown() { teardown_project; }

has() { # TEXT|FILE NEEDLE… — 每個字串都要照字面出現
  local t="$1" n; shift
  [ ! -f "$t" ] || t=$(cat "$t")
  for n in "$@"; do grep -qF -- "$n" <<< "$t" || { echo "缺：$n"; return 1; }; done
}
sec() { # FILE HEADING → 那個 `## ` 節的全文
  awk -v h="## $2" '/^## /{p=($0==h)} p' "$1"
}

@test "workers AC14: 三份 README 都有一節講怎麼選，寫出設定鍵與臨時改的旗標" {
  for a in "README.md|派員工的兩種方式" "README.en.md|Two ways to dispatch workers" ".dkbo/README.md|派員工的方式：多窗格或子代理"; do
    t=$(sec "$REPO_ROOT/${a%%|*}" "${a#*|}"); [ -n "$t" ] || { echo "${a%%|*} 沒有這一節"; false; }
    has "$t" 'DK_WORKERS' '--workers' 'panes' 'subagents' 'herdr' 'claude' '/clear' || { echo "↑ ${a%%|*}"; false; }
  done
  for f in README.md README.en.md; do
    has "$(grep -E '^  settings.env ' "$REPO_ROOT/$f")" 'DK_WORKERS'
  done
  has "$(sec "$REPO_ROOT/.dkbo/README.md" 每台主機自己的設定 | grep '能設的鍵')" 'DK_WORKERS'
}

@test "workers AC14: .dkbo/README.md 有差別對照表與每一條限制" {
  t=$(sec "$REPO_ROOT/.dkbo/README.md" 派員工的方式：多窗格或子代理)
  has "$t" '| | 多窗格 `panes` | 子代理 `subagents` |' '不混用' 'settings.local.env'
  has "$t" '守望' '逾時' '額度' '權限詢問' '巢狀' '續傳' '無法核對' 'CLAUDE_CODE_EFFORT_LEVEL' '2.1.292' \
    '重開 session' '信任' 'guard.log' '只支援 claude' '雜務' '佇列' 'BOSS' '自動換'
  has "$t" '包裝腳本' '--relay' '--force' '`dk-ws upgrade`' 'main-tree-changed'
}

@test "workers AC14: 子代理能力分得出哪些是官方文件、哪些是實測、哪些未驗證" {
  t=$(sec "$REPO_ROOT/.dkbo/README.md" 派員工的方式：多窗格或子代理)
  has "$t" 'https://code.claude.com/docs/en/sub-agents' '（實測）' '（官方文件）' '未驗證' 'CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH' '舊子代理的 id 續不了'
  has "$S/run/subagents.md" 'No transcript found'
}

@test "workers AC14: 階段篇寫了子代理模式，細節在 run/subagents.md，行數不超過上限" {
  has "$S/plan/SKILL.md" '--workers' 'skills/run/subagents.md'
  has "$S/run/SKILL.md" 'DK_TASK_WORKERS' 'skills/run/subagents.md'
  has "$S/brain/SKILL.md" '子代理模式' 'herdr'
  has "$S/init/SKILL.md" 'DK_WORKERS'
  has "$REPO_ROOT/.dkbo/LEADER.md" 'DK_WORKERS' 'skills/run/subagents.md'
  has "$S/run/subagents.md" 'dk-spawn --bind' 'SendMessage' 'TaskStop' 'dk-msg --relay' 'dk-resume <短名>' \
    'messages.log' '--resume' 'dk-wave-close --agent' 'run_in_background' '--force'
  [ "$(wc -l < "$S/run/SKILL.md")" -le 60 ]; [ "$(wc -l < "$S/plan/SKILL.md")" -le 25 ]
  [ "$(wc -l < "$S/brain/SKILL.md")" -le 40 ]; [ "$(wc -l < "$S/init/SKILL.md")" -le 22 ]
  [ "$(wc -l < "$REPO_ROOT/.dkbo/LEADER.md")" -le 30 ]; [ "$(wc -l < "$S/run/subagents.md")" -le 60 ]
}

@test "workers AC14: 文件教的指令與旗標真的在腳本裡" {
  grep -q -- '--bind' "$REPO_ROOT/.dkbo/bin/dk-spawn"
  for w in --relay --again; do grep -q -- "$w" "$REPO_ROOT/.dkbo/bin/dk-msg"; done
  grep -q -- '--workers' "$REPO_ROOT/.dkbo/bin/dk-task-new"
  grep -q 'main-tree-changed' "$REPO_ROOT/.dkbo/bin/dk-wave-close"
}

@test "workers AC14: PROTOCOL、ENTRY、CLOUD 告訴子代理員工怎麼發訊、雲端可以不裝 herdr" {
  t=$(sec "$REPO_ROOT/.dkbo/PROTOCOL.md" 子代理模式)
  has "$t" '包裝腳本' '轉送' 'state' '主樹'
  has "$REPO_ROOT/.dkbo/ENTRY.md" '.prompt.md'
  has "$REPO_ROOT/.dkbo/CLOUD.md" 'DK_WORKERS="subagents"' '未驗證'
}

@test "workers 波 2 審查：文件的說法跟腳本一致" {
  t=$(sec "$REPO_ROOT/.dkbo/README.md" 派員工的方式：多窗格或子代理)
  has "$t" '「—（無紀錄）」' '`dk-brief-review` 沒有 `--effort`' '`TIMEOUT?`' '只看檔案在不在' '`install.sh` 會把它加進 `.gitignore`'
  refute_grep -F '因此是 0' <<< "$t"
  has "$S/run/subagents.md" '工具說沒有 `dkbo-worker`' '沒有 `run_in_background`'
  has "$REPO_ROOT/.dkbo/PROJECT.md" '61_workers_e2e'
  has "$(changes_text 2026-12-27-workers 'feat(workers)')" '.gitignore'
}

@test "workers AC14: CHANGELOG 小檔照格式，有 feat 與升級說明" {
  t=$(changes_text 2026-12-27-workers 'feat(workers)')
  has "$t" '- feat(workers)' 'DK_WORKERS' '升級（workers）' 'install.sh'
  f="$REPO_ROOT/changes/2026-12-27-workers.md"
  [ -f "$f" ] || skip "已出版"
  refute_grep -vE '^(- |  |$)' "$f"
  [ "$(grep -c '^- 測試：' "$f")" -le 1 ]
}

@test "workers AC14: 新寫的文件沒有 email、session 連結或家目錄路徑" {
  for f in .dkbo/skills/run/subagents.md changes/2026-12-27-workers.md; do
    [ -f "$REPO_ROOT/$f" ] || { [[ "$f" == changes/* ]] && continue; echo "沒有 $f"; false; }
    refute_grep -E 'claude\.ai/code/session|/home/[a-z]+/|/root/|[A-Za-z0-9._-]+@[A-Za-z0-9-]+\.[a-z]+' "$REPO_ROOT/$f"
  done
}
