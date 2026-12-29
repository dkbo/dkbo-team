load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 輕量路線與流程調整的文件斷言（AC12、AC13、AC15、AC17）。brain 與 LEADER 的關鍵句在 61_light.bats。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; return 1; }; done
}
# 同一行裡要有這幾個詞，免得散在別處也算過
line_has() { # FILE ANCHOR WORD…
  local f="$1" a="$2" l w; shift 2
  l=$(grep -F -- "$a" "$f") || { echo "$f 找不到含「$a」的行"; return 1; }
  for w in "$@"; do [[ "$l" == *"$w"* ]] || { echo "$f 「$a」那一行缺 $w"; return 1; }; done
}

@test "lightroute AC12: backend、frontend 的 M 是 opus/low，其他檔與角色不動，表跟角色檔一致" {
  local r t want v row
  . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/frontmatter.sh"
  while read -r r want; do
    [ "$(for t in S M L; do v=$(dk_fm_tier "$DK_ROOT/roles/$r.md" $t); printf '%s ' "${v:-—}"; done)" = "$want " ] || { echo "$r 的三檔不是 $want"; false; }
    row="| $r | claude | ${want// / | } |"
    grep -qF -- "$row" "$DK_ROOT/roles/README.md" || { echo "表缺 $row"; false; }
  done <<'T'
backend haiku/medium opus/low opus/medium
frontend haiku/medium opus/low opus/medium
pm sonnet/medium sonnet/high opus/medium
qa sonnet/medium sonnet/high opus/medium
it haiku/high sonnet/medium opus/medium
reviewer — sonnet/high opus/medium
T
  line_has "$DK_ROOT/skills/init/SKILL.md" '2b. ' 'backend、frontend' '`opus/low`' '`KIND_DEFAULT_TIERS`'
  line_has "$DK_ROOT/skills/add-role/SKILL.md" '4. ' 'dev 角色' '`opus/low`' '`KIND_DEFAULT_TIERS`'
}

@test "lightroute AC13: 修必改、補漏續用原本那位，跟第二輪換腦袋的關係說清楚" {
  local f
  for f in PROTOCOL.md skills/run/SKILL.md skills/plan/SKILL.md roles/backend.md roles/frontend.md roles/reviewer.md; do
    has "$DK_ROOT/$f" '續用原本那位' '只有他卡住或上下文快滿才換'
  done
  line_has "$DK_ROOT/PROTOCOL.md" '修復迴圈上限兩輪' '同一個 bug' '領導換一個腦袋' '續用原本那位' '不同的必改'
  line_has "$DK_ROOT/skills/run/SKILL.md" '4. 收到 reviewer' '續用原本那位' '同一 bug 兩輪上限照 PROTOCOL'
}

@test "lightroute AC13: 員工只跑相關測試、結波跑 DK_TEST_CMD、合併前領導跑一次整套" {
  local f
  for f in PROTOCOL.md roles/backend.md roles/frontend.md; do has "$DK_ROOT/$f" '只跑跟改動相關的測試檔' '不跑整套'; done
  line_has "$DK_ROOT/PROTOCOL.md" '- 測試：' '`dk-wave-close`' '`DK_TEST_CMD`' '精簡版' '整枝評議裁定後、合併前' '領導'
  line_has "$DK_ROOT/skills/run/SKILL.md" '2. 關卡③前先整分支評議' '裁定後、合併前由你跑一次整套' '`tests/run.sh --jobs 4`' '紅了不合併' '退給原本那位'
  line_has "$DK_ROOT/PROTOCOL.md" '- 測試：' '`DK_PR_BASE`' 'PR 的 CI'
  line_has "$DK_ROOT/skills/run/SKILL.md" '2. 關卡③前先整分支評議' '有設（走 PR 交付）：整套交給 PR 的 CI' '只跑相關測試' '不能寫全過' '沒設：'
  for f in roles/backend.md roles/frontend.md; do line_has "$DK_ROOT/$f" '`DK_PR_BASE`' 'PR 的 CI' '領導在合併前跑一次'; done
  line_has "$DK_ROOT/skills/plan/SKILL.md" '3. 寫 `brief.md`' '`## 測試閘`' '只跑跟改動相關的' '`DK_TEST_CMD` 由結波跑'
  line_has "$DK_ROOT/templates/brief.md" '`## 測試閘`' '只跑跟改動相關的' '結波'
  # 舊句子不能留著
  refute_grep -F -e '完整測試只在送' -e '完整測試（全套）' "$DK_ROOT/PROTOCOL.md"
  refute_grep -F '切片印這台生效的' "$DK_ROOT/templates/brief.md"
  refute_grep -rF '交件前在 worktree 跑這一條' "$DK_ROOT/lib" "$DK_ROOT/templates"
}

@test "lightroute AC15: CLOUD.md 雲端預設子代理、兩個原因、本機預設不變、範本多一行" {
  local f="$DK_ROOT/CLOUD.md" tpl
  line_has "$f" '雲端任務預設用子代理模式' '--workers subagents' '不用裝 herdr' '完成通知送不到領導'
  line_has "$f" '本機預設不變' '多窗格' '`DK_WORKERS`'
  tpl=$(awk '/^## 交代範本/{s=1} s' "$f" | awk '/^```/{n++; next} n == 1')
  grep -E '^做法：' <<< "$tpl" | grep -qF -- '--workers subagents'
  # 驗證到哪裡要照實寫：驗過的與還沒驗的都要在
  line_has "$f" '子代理模式在雲端驗證到哪裡' '2026-12-27' '已驗證' '未驗證' 'Agent 工具'
  refute_grep -F '（雲端未驗證）' "$f"
  grep -qE '^DK_WORKERS="panes"' "$REPO_ROOT/.dkbo/settings.env"
}

@test "lightroute AC17: 三份 README 講輕量路線、平行跑整套、子代理的新行為" {
  local f
  has "$REPO_ROOT/README.md" '輕量路線' '必改 0' '`DK_RISK_PATHS`' '--jobs 4'
  has "$REPO_ROOT/README.en.md" 'light route' '`DK_RISK_PATHS`' '--jobs 4'
  f="$REPO_ROOT/.dkbo/MANUAL.md"
  has "$f" '### 輕量路線' '--light --files' 'dk-chore --review <agent>' 'dk-chore --fix <agent>' 'dk-chore --agent-id' \
    '--handoff "<原因>"' '--stopped' '--abandon' '--review-model' '必改 0' '/dkbo-plan'
  line_has "$f" '`--allow-risk` 也不放行' '`DK_RISK_PATHS`' '收尾'
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/.dkbo/MANUAL.md"; do
    line_has "$f" '- BOSS、雜務固定用多窗格' '--light`' '除外' '佇列在 herdr 裡用多窗格'
    line_has "$f" '- 沒有守望' '超時' '`dk-*`'
  done
  line_has "$REPO_ROOT/README.en.md" '- The BOSS layer and chores always use panes' '--light`' 'auto queue'
  line_has "$REPO_ROOT/README.en.md" '- There is no watcher' '`dk-*`'
  line_has "$DK_ROOT/skills/run/SKILL.md" '**子代理任務**' '超時提醒' '已結束'
  has "$REPO_ROOT/.dkbo/PROJECT.md" 'tests/run.sh --jobs 4'
  [ "$(wc -l < "$REPO_ROOT/.dkbo/PROJECT.md")" -le 40 ]
}

@test "lightroute AC17: 小檔涵蓋六項、格式合規" {
  local txt w f bad
  txt=$(changes_text 2026-12-27-lightroute '輕量路線') || { echo "讀不到本任務條目"; false; }
  for w in 'feat(chore)' 'opus/low' '--jobs 4' '續用原本那位' 'dk-brief-review' '超時' 'docs(cloud)' 'fix(task-close)' '升級（輕量路線）'; do
    [[ "$txt" == *"$w"* ]] || { echo "條目缺 $w"; false; }
  done
  f="$REPO_ROOT/changes/2026-12-27-lightroute.md"
  [ -f "$f" ] || skip "小檔已在出版時合成"
  bad=$(grep -vnE '^(- |  |$)' "$f" || true); [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -cE '^- 測試：\+[0-9]+（' "$f")" -eq 1 ]
}
