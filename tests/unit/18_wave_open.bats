#!/usr/bin/env bats
load ../helpers
setup() { setup_project; d=$(fixture_task login 使用者登入); fixture_brief "$d"; }
teardown() { teardown_project; }

@test "wave-open sets DK_WAVE, records base, renders one slice per member" {
  run dk-wave-open 1; [ "$status" -eq 0 ]
  grep -q '^DK_WAVE="1"$' "$d/.task.env"
  sha=$(git -C "$WORKTREE_PATH" rev-parse --short=7 HEAD)
  grep -q " wave-open 1 base $sha members backend(M) qa(S)$" "$d/process.md"
  [ -f "$d/briefs/backend.md" ]; [ -f "$d/briefs/qa.md" ]; [ ! -f "$d/briefs/frontend-cart.md" ]
  grep -q '^| 1 | 實作 | backend | POST /login | M | 測試過 | 預設 |$' "$d/briefs/backend.md"
  refute_grep -q 'frontend-cart |' "$d/briefs/backend.md"
  grep -q '^| backend | src/api/\*\* | src/web/\*\* |$' "$d/briefs/backend.md"; refute_grep -q '^| qa |' "$d/briefs/backend.md"
  grep -q 'POST /login 空密碼回 400' "$d/briefs/backend.md"; grep -q '^| login API | backend | frontend-cart, qa |' "$d/briefs/backend.md"; grep -q 'backend(M) qa(S)' "$d/briefs/backend.md"
  grep -q "$d/brief.md" "$d/briefs/backend.md"; grep -q '登入 API 與表單' "$d/briefs/qa.md"
}
@test "refuses a second open, an open with live panes, and a wave without members" {
  dk-wave-open 1 >/dev/null
  run dk-wave-open 2; [ "$status" -eq 1 ]; [[ "$output" == *"wave 1 is open"* ]]
  sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"
  run dk-wave-open 1; [ "$status" -eq 1 ]; [[ "$output" == *"already opened"* ]]
  echo "login-qa wC:p3 0 review 1 1" > "$d/.panes"
  run dk-wave-open 2; [ "$status" -eq 1 ]; [[ "$output" == *"live panes"* ]]
  : > "$d/.panes"; run dk-wave-open 9; [ "$status" -eq 1 ]; [[ "$output" == *"no members"* ]]
  run dk-wave-open x; [ "$status" -eq 1 ]
}
@test "只剩計畫審查 pane 時指得出路：dk-wave-close --agent" {
  echo "login-reviewer-p1 wC:p9 0 review 1 1" > "$d/.panes"
  run dk-wave-open 1
  [ "$status" -eq 1 ]; [[ "$output" == *"dk-wave-close --agent"* ]]; [[ "$output" == *"login-reviewer-p1"* ]]
}
@test "a tab-0 advisor pane (pm) does not block wave-open; a grid pane does" {
  echo "login-pm wC:p9 0 dev 0 0" > "$d/.panes"
  run dk-wave-open 1; [ "$status" -eq 0 ]
  sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"; sed -i '/ wave-open 1 /d' "$d/process.md"
  echo "login-qa wC:p3 0 review 1 1" >> "$d/.panes"
  run dk-wave-open 1; [ "$status" -eq 1 ]; [[ "$output" == *"live panes remain (1)"* ]]
}

@test "wave-open 記下這一波的開始時間" {
  run dk-wave-open 1; [ "$status" -eq 0 ]
  v=$(sed -n 's/^DK_WAVE_STARTED="\([0-9]*\)"$/\1/p' "$d/.task.env"); [[ "$v" =~ ^[0-9]+$ ]]
  [ "$v" -ge "$(( $(date +%s) - 60 ))" ]
}

# ── 多 repo（AC9）────────────────────────────────────────────────────────────
# setup 已經建好單 repo 的 fixture；多 repo 要從頭再來一次（setup_multirepo 得在
# fixture_task 之前跑，fixture_task 才會照 DK_REPOS 逐 repo 切 worktree、寫 .repos）。
multirepo_task() {
  teardown_project; setup_project; setup_multirepo
  d=$(fixture_task login 使用者登入); fixture_brief "$d"
  . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/repos.sh"
}

@test "AC9: DK_WORKTREE 為空（還沒交棒）時拒絕並指向 dk-leader --run" {
  sed -i 's/^DK_WORKTREE=.*/DK_WORKTREE=""/' "$d/.task.env"
  run dk-wave-open 1
  [ "$status" -eq 1 ]; [[ "$output" == *"dk-leader login --run"* ]]
  [[ "$output" == *"開 tab"* ]]
  refute_grep -F '開 workspace' <(printf '%s\n' "$output")
  refute_grep '^DK_WAVE="1"$' "$d/.task.env"
  refute_grep ' wave-open 1 ' "$d/process.md"
}

@test "AC9: 每 repo 記一行 wave-open N repo <名> base <sha>，dk_wave_base 讀得到" {
  multirepo_task
  run dk-wave-open 1; [ "$status" -eq 0 ]
  for r in main api shared; do
    sha=$(git -C "$(dk_repo_field "$d" "$r" wt)" rev-parse --short=7 HEAD)
    grep -q " wave-open 1 repo $r base $sha$" "$d/process.md"
    [ "$(dk_wave_base "$d" 1 "$r")" = "$sha" ]
  done
  # 主 repo 的 sha 同時留在既有那一行（dk_wave_base 舊呼叫不變）
  msha=$(git -C "$(dk_repo_field "$d" main wt)" rev-parse --short=7 HEAD)
  grep -q " wave-open 1 base $msha members backend(M) qa(S)$" "$d/process.md"
  [ "$(dk_wave_base "$d" 1)" = "$msha" ]
}

@test "AC9: 切片有「## 倉庫」段，逐列 <名> → <worktree 路徑>" {
  multirepo_task
  run dk-wave-open 1; [ "$status" -eq 0 ]
  grep -q '^## 倉庫$' "$d/briefs/backend.md"
  for r in main api shared; do
    grep -qF "$r → $(dk_repo_field "$d" "$r" wt)" "$d/briefs/backend.md"
  done
}

@test "AC9: 單 repo 模式的切片也有「## 倉庫」段，只印 worktree 路徑、不印 main →" {
  run dk-wave-open 1; [ "$status" -eq 0 ]
  grep -q '^## 倉庫$' "$d/briefs/backend.md"
  grep -qxF "$WORKTREE_PATH" "$d/briefs/backend.md"
  refute_grep 'main →' "$d/briefs/backend.md"
}

# ── AC7: dk-wave-open <N> --refresh ─────────────────────────────────────────

@test "AC7: --refresh 拒絕在 wave 沒開著的時候用" {
  run dk-wave-open 1 --refresh
  [ "$status" -eq 1 ]; [[ "$output" == *"not open"* ]]
  refute_grep 'wave-refresh' "$d/process.md"
}

@test "AC7: --refresh 重產本波所有成員的切片、重設 DK_WAVE_STARTED、記 wave-refresh，不改 base 不動 .panes" {
  run dk-wave-open 1; [ "$status" -eq 0 ]
  sha=$(git -C "$WORKTREE_PATH" rev-parse --short=7 HEAD)
  started_before=$(sed -n 's/^DK_WAVE_STARTED="\([0-9]*\)"$/\1/p' "$d/.task.env")
  rm -f "$d/briefs/backend.md" "$d/briefs/qa.md"
  echo 'login-frontend wC:p2 0 dev 1 1' > "$d/.panes"
  panes_before=$(cat "$d/.panes")
  run dk-wave-open 1 --refresh
  [ "$status" -eq 0 ]; [[ "$output" == *"wave 1 refreshed"* ]]
  [ -f "$d/briefs/backend.md" ]; [ -f "$d/briefs/qa.md" ]   # 切片重產
  grep -q '^DK_WAVE="1"$' "$d/.task.env"                    # base/wave 不變
  grep -q " wave-open 1 base $sha members" "$d/process.md"  # 原本那行 wave-open 沒被覆寫
  grep -q " wave-refresh 1 members backend(M) qa(S)$" "$d/process.md"
  started_after=$(sed -n 's/^DK_WAVE_STARTED="\([0-9]*\)"$/\1/p' "$d/.task.env")
  [ "$started_after" -ge "$started_before" ]
  [ "$(cat "$d/.panes")" = "$panes_before" ]                # 不動 .panes
}

@test "AC7: --refresh 把新加進波次表的成員一起產出切片" {
  run dk-wave-open 1; [ "$status" -eq 0 ]
  [ ! -f "$d/briefs/frontend-cart.md" ]
  sed -i '/^| 1 | 實作 | qa | 驗 API | S | 全過 | |$/a | 1 | 實作 | frontend-cart | 補一塊 | S | 可用 | |' "$d/brief.md"
  run dk-wave-open 1 --refresh; [ "$status" -eq 0 ]
  [ -f "$d/briefs/frontend-cart.md" ]
  grep -q ' wave-refresh 1 members backend(M) qa(S) frontend-cart(S)$' "$d/process.md"
}

@test "AC7: --refresh 刪掉這一波的整波逾時標記，devdone 已 delivered 時仍留著" {
  run dk-wave-open 1; [ "$status" -eq 0 ]
  mkdir -p "$d/.blocked"
  printf 'notified\ndelivered\n' > "$d/.blocked/wave-1.timeout"
  printf 'notified\ndelivered\n' > "$d/.blocked/wave-1.devdone"
  run dk-wave-open 1 --refresh; [ "$status" -eq 0 ]
  [ ! -f "$d/.blocked/wave-1.timeout" ]
  [ -f "$d/.blocked/wave-1.devdone" ]
}

@test "AC7: 既有「wave N was already opened」的拒絕只對不帶 --refresh 的呼叫成立" {
  run dk-wave-open 1; [ "$status" -eq 0 ]   # process.md 已經有一行 wave-open 1
  run dk-wave-open 1 --refresh; [ "$status" -eq 0 ]   # 帶 --refresh 不會被那一行擋下
  sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"
  run dk-wave-open 1; [ "$status" -eq 1 ]; [[ "$output" == *"already opened"* ]]   # 不帶 --refresh 照樣被擋
}

# ── bklog AC9／AC13 ─────────────────────────────────────────────────────────
@test "bklog AC9: 做什麼欄寫 a\|b，切片的波次列仍是 7 欄並保留 a\|b" {
  sed -i 's#^| 1 | 實作 | backend | POST /login | M | 測試過 | 預設 |$#| 1 | 實作 | backend | 拆 a\\|b 兩段 | M | 測試過 | 預設 |#' "$d/brief.md"
  grep -qF '| 拆 a\|b 兩段 |' "$d/brief.md"      # 前提：brief 裡真的是跳脫的管線
  run dk-wave-open 1; [ "$status" -eq 0 ]
  grep -qxF '| 1 | 實作 | backend | 拆 a\|b 兩段 | M | 測試過 | 預設 |' "$d/briefs/backend.md"
  grep -q ' wave-open 1 base .* members backend(M) qa(S)$' "$d/process.md"   # 難度欄沒被錯位
}
@test "bklog AC9: 所有權欄寫 \|，切片的所有權列仍是 3 欄並保留 \|" {
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/** | src/web/** 與 a\\|b |#' "$d/brief.md"
  run dk-wave-open 1; [ "$status" -eq 0 ]
  grep -qxF '| backend | src/api/** | src/web/** 與 a\|b |' "$d/briefs/backend.md"
}
@test "bklog AC13: 切片的「## 倉庫」段告訴員工編輯一律用 worktree 路徑" {
  run dk-wave-open 1; [ "$status" -eq 0 ]
  grep -qxF '編輯一律用上面的 worktree 路徑；$DK_ROOT 指向主樹的 .dkbo/，只拿來跑 dk-msg 等 bin，不得當編輯路徑' "$d/briefs/backend.md"
  # 緊接在路徑之後（段內），不是跑到別段
  a=$(grep -nxF "$WORKTREE_PATH" "$d/briefs/backend.md" | cut -d: -f1)
  b=$(grep -nF '編輯一律用上面的 worktree 路徑' "$d/briefs/backend.md" | cut -d: -f1)
  [ "$b" -eq $((a+1)) ]
}

# ── 切片的測試閘段 ──────────────────────────────────────────────────────────
gate_of() { awk '$0=="## 測試閘"{s=1;next} s&&/^## /{exit} s' "$1"; }   # 切片 → 測試閘段內文
set_setting() { printf '%s="%s"\n' "$1" "$2" >> "$DK_ROOT/settings.env"; }
set_local() { printf '%s="%s"\n' "$1" "$2" >> "$DK_ROOT/settings.local.env"; }

@test "gate AC1: brief 的測試閘段逐字進每位成員的切片（兩種標題）" {
  set_setting DK_TEST_CMD from-settings
  body=$'交件前跑 `tests/run.sh a` && echo ok\n- 欄內的 a\\|b & c'
  flag=''
  for head in '## 測試閘' '## 測試閘（人同意）'; do
    fixture_brief "$d"; printf '\n%s\n%s\n' "$head" "$body" >> "$d/brief.md"
    run dk-wave-open 1 $flag; [ "$status" -eq 0 ]; flag=--refresh
    for m in backend qa; do
      [ "$(gate_of "$d/briefs/$m.md")" = "$body" ]
      refute_grep 'from-settings' "$d/briefs/$m.md"
    done
  done
}

@test "gate AC2: 沒有測試閘段就印生效的 DK_TEST_CMD" {
  set_setting DK_TEST_CMD 'run-project-tests --all'
  run dk-wave-open 1; [ "$status" -eq 0 ]
  gate_of "$d/briefs/backend.md" | grep -qxF '    run-project-tests --all'
  gate_of "$d/briefs/backend.md" | grep -F 'DK_TEST_CMD' | grep -F '只跑跟改動相關的測試檔、不跑整套' | grep -qF '由結波跑，你不用跑'
  refute_grep -F 'settings.local.env' "$d/briefs/backend.md"
}

@test "gate AC2: 測試閘段只有空白視同沒有" {
  set_setting DK_TEST_CMD run-project-tests
  printf '\n## 測試閘\n\n   \n\t\n' >> "$d/brief.md"
  run dk-wave-open 1; [ "$status" -eq 0 ]
  gate_of "$d/briefs/backend.md" | grep -qxF '    run-project-tests'
}

@test "gate AC2: settings.local.env 覆寫時印覆寫後的值並註明來源" {
  set_setting DK_TEST_CMD run-project-tests
  set_local DK_TEST_CMD run-local-tests
  run dk-wave-open 1; [ "$status" -eq 0 ]
  gate_of "$d/briefs/backend.md" | grep -qxF '    run-local-tests'
  gate_of "$d/briefs/backend.md" | grep -qF '來自這台的 settings.local.env'
  refute_grep 'run-project-tests' "$d/briefs/backend.md"
}

@test "gate AC3: 多 repo 逐 repo 一行，沒設的不退回主 repo，本機覆寫註明來源" {
  multirepo_task   # api 在 settings.env 是 true，shared 沒設
  set_setting DK_TEST_CMD main-tests
  set_local DK_TEST_CMD_api local-api-tests
  run dk-wave-open 1; [ "$status" -eq 0 ]
  g=$(gate_of "$d/briefs/backend.md")
  head -1 <<<"$g" | grep -F '只跑跟改動相關的測試檔、不跑整套' | grep -qF '由結波跑，你不用跑'
  grep -qxF -- '- main（DK_TEST_CMD）：main-tests' <<<"$g"
  grep -qxF -- '- api（DK_TEST_CMD_api，來自這台的 settings.local.env）：local-api-tests' <<<"$g"
  grep -qxF -- '- shared（DK_TEST_CMD_shared）：沒有測試指令，結波不跑它的測試；改到它就自己跑相關測試，寫進 report 的「## 測試」' <<<"$g"
}

@test "gate AC4: 生效值是空字串時講清楚沒有測試指令、要自己跑" {
  run dk-wave-open 1; [ "$status" -eq 0 ]   # 夾具的 DK_TEST_CMD 是空字串
  g=$(gate_of "$d/briefs/backend.md")
  grep -qF '沒有設定測試指令、結波不跑測試' <<<"$g"
  grep -qF '寫進 report 的「## 測試」' <<<"$g"
}

@test "gate AC4: 有段、無段、空字串三種切片都沒有剩下的佔位符" {
  printf '\n## 測試閘\n跑 t.sh\n' >> "$d/brief.md"
  run dk-wave-open 1; [ "$status" -eq 0 ]
  [ "$(grep -c '{{' "$d/briefs/backend.md")" -eq 0 ]
  fixture_brief "$d"; set_setting DK_TEST_CMD t.sh
  run dk-wave-open 1 --refresh; [ "$status" -eq 0 ]
  [ "$(grep -c '{{' "$d/briefs/backend.md")" -eq 0 ]
  set_setting DK_TEST_CMD ''
  run dk-wave-open 1 --refresh; [ "$status" -eq 0 ]
  gate_of "$d/briefs/backend.md" | grep -qF '沒有設定測試指令'
  [ "$(grep -c '{{' "$d/briefs/backend.md")" -eq 0 ]
}

@test "gate AC5: --refresh 重產的切片反映改過的測試閘段" {
  printf '\n## 測試閘\n舊指令\n' >> "$d/brief.md"
  run dk-wave-open 1; [ "$status" -eq 0 ]
  sed -i 's/^舊指令$/新指令/' "$d/brief.md"
  run dk-wave-open 1 --refresh; [ "$status" -eq 0 ]
  [ "$(gate_of "$d/briefs/backend.md")" = 新指令 ]
  [ "$(gate_of "$d/briefs/qa.md")" = 新指令 ]
}

@test "gate AC6: brief 範本講得出測試閘段怎麼用，但預設不帶出一段" {
  . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/brief.sh"
  t="$DK_ROOT/templates/brief.md"
  [ -z "$(dk_brief_section "$t" '## 測試閘')" ]
  h=$(grep -F '## 測試閘' "$t")
  grep -qF '逐字' <<<"$h"
  grep -qF 'DK_TEST_CMD' <<<"$h"
}

# ── 子代理模式 ────────────────────────────────────────────────────────────────
sub_mode() { # setup 建好的任務改成子代理模式：沒裝 herdr、HERDR_* 全 unset、在 Claude Code 裡
  no_herdr; claude_host sess-a; echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-sess-a"
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"
}
@test "subworker AC7: 沒有 herdr 也開得了波；上一波的子代理還在名單上就擋，顧問 pm 不算" {
  sub_mode; echo 'login-qa subagent 1 review 0 0' > "$d/.panes"
  run dk-wave-open 1; [ "$status" -eq 1 ]; [[ "$output" == *"live panes remain (1)"* ]]
  echo 'login-reviewer-p1 subagent 1 review 0 0' > "$d/.panes"; run dk-wave-open 1; [ "$status" -eq 1 ]; [[ "$output" == *"dk-wave-close --agent"* ]]
  echo 'login-pm subagent 1 dev 0 0' > "$d/.panes"
  run dk-wave-open 1; [ "$status" -eq 0 ]; grep -Eq ' wave-open 1 base [0-9a-f]+ members backend\(M\) qa\(S\)$' "$d/process.md"
  [ -z "$(stub_calls)" ]; refute_grep watch "$d/process.md"
}
@test "subworker AC7: 開波記下主樹當時的髒檔；任務紀錄與 session 狀態不算；--refresh 不重記；多窗格不記" {
  echo a > "$PROJECT/dirty one.txt"; dk-wave-open 1 >/dev/null; [ ! -e "$d/.blocked/wave-1.main" ]
  sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"; sed -i '/ wave-open 1 /d' "$d/process.md"; sub_mode; dk-wave-open 1 >/dev/null
  m="$d/.blocked/wave-1.main"; grep -q "^main	$(cksum < "$PROJECT/dirty one.txt")	dirty one.txt\$" "$m"
  refute_grep '\.dkbo/tasks/\|\.dkbo/\.sessions/' "$m"
  before=$(cat "$m"); echo b > "$PROJECT/new.txt"; dk-wave-open 1 --refresh >/dev/null; [ "$(cat "$m")" = "$before" ]
}
@test "subworker fix2: 還沒切 worktree 的子代理任務，訊息不說開 tab" {
  sub_mode; sed -i 's/^DK_WORKTREE=.*/DK_WORKTREE=""/' "$d/.task.env"; run dk-wave-open 1; [ "$status" -eq 1 ]
  [[ "$output" == *"dk-leader login --run"* ]]; [[ "$output" != *tab* ]]
}
