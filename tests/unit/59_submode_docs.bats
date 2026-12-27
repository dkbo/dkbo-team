load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 子代理模式的文件斷言（AC9）：怎麼選、差別、限制。

has() { # TEXT WORD…
  local t="$1" w; shift
  for w in "$@"; do [[ "$t" == *"$w"* ]] || { echo "缺 $w"; false; }; done
}
section() { H="$2" awk '/^## /{s = (index($0, ENVIRON["H"]) == 1)} s' "$1"; }   # FILE HEADING
CODE=(DK_STAFF_MODE '--staff' panes subagent herdr BLOCKED LIMIT TIMEOUT guard cwd kind '/clear' '/dkbo-run'
  dk-resume '--resume' CLAUDE_CODE_EFFORT_LEVEL effort BOSS SendMessage '.gitignore'
  'code.claude.com/docs/en/sub-agents' 'tools-reference' 'hooks')
ZH=('只能用 claude' '沒有守望' '整波逾時' '不能指定 cwd' '未載明' 'effort 參數' '唯讀只靠提示' '同時只能有一個' '雜務' '佇列'
  '再開子代理' '三層' '浮到主 session' '只看主 repo' '安裝')

@test "submode AC9: README.md 有怎麼選、差別與限制" {
  has "$(section "$REPO_ROOT/README.md" '## 員工怎麼派')" "${CODE[@]}" "${ZH[@]}" '怎麼選'
}
@test "submode AC9: .dkbo/README.md 同一套，外加指令" {
  has "$(section "$REPO_ROOT/.dkbo/README.md" '## 員工怎麼派')" "${CODE[@]}" "${ZH[@]}" '怎麼選' 'dk-sub id' 'dk-sub done'
}
@test "submode AC9: README.en.md 的 Staffing 一節" {
  has "$(section "$REPO_ROOT/README.en.md" '## Staffing')" "${CODE[@]}" 'How to choose' 'Claude only' 'no watcher' \
    'wave timeout' 'cannot set a cwd' 'not documented' 'effort parameter' 'read-only only by prompt' \
    'one subagent task at a time' 'chores' 'auto queue' 'three layers' 'main session' 'only the main repo' 'install'
}
@test "submode AC9: README 兩份的指令表有 dk-sub" {
  grep -q '^| `dk-sub ' "$REPO_ROOT/README.md"; grep -q '^| `dk-sub ' "$REPO_ROOT/README.en.md"
}
@test "submode AC9: run 篇照著做就能跑完一個子代理任務" {
  f="$DK_ROOT/skills/run/SKILL.md"
  has "$(section "$f" '## 子代理模式')" 'dk-leader <short> --run' 'dk-wave-open' 'dk-spawn' 'subagent_type=general-purpose' \
    'model' 'effort' 'dk-sub id' 'dk-sub done' 'dk-review-pack' 'dk-review' 'SendMessage' '--resume' '--handoff' 'TaskStop' \
    'dk-wave-close' 'dk-task-close' '--force' '.gitignore' '只看主 repo' 'CLAUDE_CODE_EFFORT_LEVEL' 'dk-resume' '/clear'
  has "$(section "$f" '## 第 0 步')" '子代理任務'
  grep -q 'subagent_type=general-purpose' "$DK_ROOT/bin/dk-spawn"   # 文件照的是腳本實際印的值
}
@test "submode AC9: plan、init、LEADER、PROTOCOL 提到員工派法" {
  has "$(cat "$DK_ROOT/skills/plan/SKILL.md")" '--staff' 'DK_STAFF_MODE' 'dk-sub' '子代理'
  has "$(cat "$DK_ROOT/skills/init/SKILL.md")" 'DK_STAFF_MODE' 'subagent' '只能用 claude' '沒有守望' 'guard'
  has "$(cat "$DK_ROOT/LEADER.md")" 'DK_STAFF' '子代理'
  has "$(section "$DK_ROOT/PROTOCOL.md" '## 子代理模式')" '[DONE]' 'dk-msg' 'guard' '再開子代理' '唯讀只靠提示'
}
@test "submode 返修: 安裝仍要 herdr、只限 panes 的前置、通知不推" {
  for f in "$REPO_ROOT/README.md" "$DK_ROOT/README.md"; do
    has "$(section "$f" '## 員工怎麼派')" '沒裝就裝不起來' '不必在 pane 內' 'dk-pending' 'dk-ship' '通知不會推'
    has "$(cat "$f")" '只限 `panes` 模式'
  done
  has "$(section "$REPO_ROOT/README.en.md" '## Staffing')" 'fails without it' 'no pane needed' 'are not delivered'
  has "$(cat "$REPO_ROOT/README.en.md")" 'apply to `panes` mode only'
}
@test "submode 返修: [FIXED] 在 run 篇、PROTOCOL、派工單都接得住；plan 篇講 reviewer 份數" {
  has "$(section "$DK_ROOT/skills/run/SKILL.md" '## 子代理模式')" '`[DONE]`／`[FIXED]` 都跑 `dk-sub done' 'dk-msg <qa> "[TASK] 重驗'
  has "$(section "$DK_ROOT/PROTOCOL.md" '## 子代理模式')" '[FIXED]'
  has "$(grep -F '交件：' "$DK_ROOT/lib/prompt.sh")" '[FIXED]'
  has "$(cat "$DK_ROOT/skills/plan/SKILL.md")" '子代理任務只有 claude' '1 位起'
}
@test "submode: CHANGELOG 小檔有本任務的條目" {
  has "$(changes_text 2026-12-27-submode DK_STAFF_MODE)" 'feat(' DK_STAFF_MODE '--staff' 'dk-sub' '只能用 claude' 'guard' '- 測試：+31'
}
