load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 員工怎麼派（多窗格或子代理）的文件斷言（AC10、AC11）。

has() { # TEXT WORD…
  local t="$1" w; shift
  for w in "$@"; do [[ "$t" == *"$w"* ]] || { echo "缺 $w"; false; }; done
}
section() { H="$2" awk '/^## /{s = (index($0, ENVIRON["H"]) == 1)} s' "$1"; }   # FILE HEADING
DOCS=https://code.claude.com/docs/en

@test "staff AC11: .dkbo/README.md 寫清楚怎麼選、差別" {
  sec=$(section "$REPO_ROOT/.dkbo/README.md" "## 員工怎麼派")
  has "$sec" DK_STAFF DK_TASK_STAFF '--staff herdr|subagent' '開了之後不能改' settings.local.env '佇列' \
    'install.sh' 'dk-spawn --started' SendMessage 'model-actual'
}
@test "staff AC10: .dkbo/README.md 寫清楚子代理模式的限制" {
  sec=$(section "$REPO_ROOT/.dkbo/README.md" "## 員工怎麼派")
  has "$sec" '沒有守望' '[BLOCKED]' '[TIMEOUT]' '[LIMIT]' '沒有窗格' 'dk-guard' '--kind claude' '--kinds claude' codex agy \
    '擋不住' BOSS '雜務' '--gate1 --auto' '沒有 `effort` 參數' CLAUDE_CODE_EFFORT_LEVEL CLAUDE_CODE_SUBAGENT_MODEL_FORCE \
    CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS
}
@test "staff AC11: 四個問題各有答案，附官方連結或標實測" {
  sec=$(section "$REPO_ROOT/.dkbo/README.md" "## 員工怎麼派")
  for q in '再開子代理' '做完能不能續傳' '重啟或壓縮' '權限'; do
    line=$(grep -F "| $q" <<< "$sec") || { echo "沒有「$q」這一題"; false; }
    [[ "$line" == *"$DOCS/"* || "$line" == *實測* ]] || { echo "「$q」沒有來源"; false; }
  done
  has "$sec" CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH 'No transcript found' '沒實測'
}
@test "staff AC11: 兩份 README 都有選法與比較表，並指到細節" {
  sec=$(section "$REPO_ROOT/README.md" "## 員工怎麼派")
  has "$sec" DK_STAFF '--staff herdr|subagent' settings.local.env '守望' codex agy '.dkbo/README.md' '/clear'
  en=$(section "$REPO_ROOT/README.en.md" "## How workers are dispatched")
  has "$en" DK_STAFF '--staff herdr|subagent' settings.local.env watcher codex agy '.dkbo/README.md' '/clear'
  [ "$(grep -c '^|' <<< "$sec")" -eq "$(grep -c '^|' <<< "$en")" ]
}
@test "staff AC11: run 篇有子代理模式的實際步驟" {
  sec=$(section "$DK_ROOT/skills/run/SKILL.md" "## 子代理模式")
  has "$sec" DK_TASK_STAFF 'dk-leader <short> --run' 'dk-spawn --started' 'fork' '完成通知' SendMessage '2.1.292' '寫成一則 `[BUG]`' \
    '開始驗收' 'dk-resume <任務>' 'No transcript found' TaskStop 'dev-done wave N'
  has "$(section "$DK_ROOT/skills/run/SKILL.md" "## 第 0 步")" '子代理'
  [ "$(wc -l < "$DK_ROOT/skills/run/SKILL.md")" -le 60 ]
}
@test "staff AC11: plan、init、LEADER、PROTOCOL、CLOUD、settings.env 都提到" {
  has "$(cat "$DK_ROOT/skills/plan/SKILL.md")" '--staff herdr|subagent' '--kinds claude' SendMessage
  has "$(cat "$DK_ROOT/skills/init/SKILL.md")" DK_STAFF subagent
  has "$(cat "$DK_ROOT/LEADER.md")" DK_STAFF '子代理' 'dk-resume <任務>'
  has "$(cat "$DK_ROOT/PROTOCOL.md")" '派工單' '--as <你的名字>'
  has "$(cat "$DK_ROOT/CLOUD.md")" '--staff subagent' HERDR_PANE_ID
  has "$(grep '^DK_STAFF=' "$REPO_ROOT/.dkbo/settings.env")" herdr subagent '--staff'
  [ "$(grep '^DK_STAFF=' "$REPO_ROOT/.dkbo/templates/seed/settings.seed.env")" = "$(grep '^DK_STAFF=' "$REPO_ROOT/.dkbo/settings.env")" ]
}
@test "staff review: 不在 herdr 裡派不了雜務，plan、LEADER、brain 都寫出路" {
  # 前提：dk-chore 一定要 herdr。哪天不用了，這幾句要一起改
  grep -q '^dk_require_herdr' "$DK_ROOT/bin/dk-chore"
  has "$(grep -F '判成小就不開任務' "$DK_ROOT/skills/plan/SKILL.md")" '不在 herdr 裡' '--staff subagent' '級別填 `中`'
  has "$(section "$DK_ROOT/LEADER.md" "## 流程級別" | grep -F '**小**')" '不在 herdr 裡' '子代理任務' '級別填 `中`'
  has "$(grep -F '判成小、沒撞在線成員的檔' "$DK_ROOT/skills/brain/SKILL.md")" '不在 herdr 裡' '/dkbo-plan' '級別填 `中`'
}
@test "staff: 文件提到的旗標腳本真的收" {
  grep -q -- '--staff' "$DK_ROOT/bin/dk-task-new"
  grep -q -- '--started' "$DK_ROOT/bin/dk-spawn"
  grep -q -- '--as' "$DK_ROOT/bin/dk-msg"
  refute_grep ' DK_STAFF ' <<< "$(grep '^DK_LOCAL_KEYS=' "$DK_ROOT/lib/common.sh")"
}
@test "staff: CHANGELOG 小檔有本任務的條目" {
  text=$(changes_text 2026-12-27-staff 'DK_STAFF')
  has "$text" DK_STAFF '--staff' '--started' '--as' codex '守望' '升級（staff）'
}
