load ../helpers
setup() { setup_project; d=$(fixture_task login 使用者登入); fixture_brief "$d"; }
teardown() { teardown_project; }
open_wave() { dk-wave-open "$1" >/dev/null; mkdir -p "$d/waves"; echo diff > "$d/waves/$1.diff"; code 131; }   # 預設是 medium：照設定派
code() { mkdir -p "$WORKTREE_PATH/src"; awk -v n="$1" -v s="${2:-x = 1}" 'BEGIN { for (i = 0; i < n; i++) print s }' > "$WORKTREE_PATH/src/a.ts"; }

@test "default kinds come from settings.env; aliases a/b; slice points at the diff" {
  open_wave 1; printf 'DK_REVIEW_KINDS="claude codex"\n' >> "$DK_ROOT/settings.env"
  run dk-review; [ "$status" -eq 0 ]; [ "${lines[${#lines[@]}-1]}" = "review 1: login-reviewer-a(claude) login-reviewer-b(codex)" ]
  grep -q '^agent start login-reviewer-a --kind claude ' "$HERDR_STUB_LOG"; grep -q '^agent start login-reviewer-b --kind codex ' "$HERDR_STUB_LOG"
  grep -q -- '--env DK_ISOLATED=1' "$HERDR_STUB_LOG"
  grep -q ' review 1 spawned login-reviewer-a(claude) login-reviewer-b(codex)$' "$d/process.md"
  grep -q "$d/waves/1.diff" "$d/briefs/reviewer-a.md"; grep -q '## Important' "$d/briefs/reviewer-a.md"; grep -q 'backend(M) qa(S)' "$d/briefs/reviewer-b.md"
  grep -q "$d/briefs/reviewer-a.md" "$HERDR_STUB_LOG"   # first prompt used the slice
}
@test "wave table kinds: beat settings; --kinds beats both; cap is 3" {
  open_wave 2
  run dk-review; [ "$status" -eq 0 ]; [[ "$output" == *"login-reviewer-a(claude) login-reviewer-b(codex)" ]]
  : > "$HERDR_STUB_LOG"; run dk-review --kinds "agy" 2; [ "$status" -eq 0 ]; [ "${lines[${#lines[@]}-1]}" = "review 2: login-reviewer-a(claude) login-reviewer-b(codex) login-reviewer-c(agy)" ]; grep -q -- '--kind agy' "$HERDR_STUB_LOG"
  [ "$(grep ' review 2 spawned ' "$d/process.md" | tail -1 | sed 's/^[^ ]* //')" = "review 2 spawned login-reviewer-a(claude) login-reviewer-b(codex) login-reviewer-c(agy)" ]   # AC4：同波補派拿下一個別名、名單累加
  : > "$HERDR_STUB_LOG"; run dk-review --kinds "claude codex agy claude" --tier L; [ "$status" -eq 0 ]
  [ "$(grep -c '^agent start login-reviewer-' "$HERDR_STUB_LOG")" -eq 3 ]; grep -q -- '--model opus --effort medium' "$HERDR_STUB_LOG"
}
@test "downed kinds are skipped; all down exits 1 with the skip hint" {
  open_wave 1; sed -i 's/^DK_KIND_DOWN=.*/DK_KIND_DOWN="codex"/' "$d/.task.env"
  run dk-review --kinds "codex claude"; [ "$status" -eq 0 ]; [[ "$output" == *"review 1: login-reviewer-a(claude)" ]]; [[ "$output" == *"codex is down"* ]]
  : > "$HERDR_STUB_LOG"; run dk-review --kinds codex; [ "$status" -eq 1 ]; [[ "$output" == *'review 1 skipped: all kinds down'* ]]; refute_grep -q '^agent start' "$HERDR_STUB_LOG"
}
@test "--task reviews the whole branch pack" {
  mkdir -p "$d/waves"; echo diff > "$d/waves/task.diff"
  run dk-review --task --tier L --effort high; [ "$status" -eq 0 ]; [ "${lines[${#lines[@]}-1]}" = "review task: login-reviewer-a(claude)" ]
  grep -q ' review task spawned login-reviewer-a(claude)$' "$d/process.md"; grep -q "$d/waves/task.diff" "$d/briefs/reviewer-a.md"; grep -q -- '--model opus --effort high' "$HERDR_STUB_LOG"
  grep -q 'spawn login-reviewer-a (claude L) .*override-effort high' "$d/process.md"   # 檔位照實記
  rm "$d/waves/task.diff"; run dk-review --task; [ "$status" -eq 1 ]; [[ "$output" == *"dk-review-pack --task"* ]]
}
@test "refuses without a diff pack, with a skip: column, or a bad tier" {
  dk-wave-open 1 >/dev/null; run dk-review; [ "$status" -eq 1 ]; [[ "$output" == *"dk-review-pack"* ]]
  mkdir -p "$d/waves"; echo x > "$d/waves/1.diff"; sed -i 's#| 測試過 | 預設 |#| 測試過 | skip: 純文件 |#' "$d/brief.md"
  run dk-review; [ "$status" -eq 1 ]; [[ "$output" == *"skip: 純文件"* ]]; [[ "$output" == *"dk-process"* ]]
  run dk-review --tier S; [ "$status" -eq 1 ]
}
@test "a reviewer whose first prompt failed is counted but tagged prompt-failed" {
  open_wave 1
  HERDR_STUB_FAIL="agent prompt" run dk-review; [ "$status" -eq 0 ]
  [[ "$output" == *"review 1: login-reviewer-a(claude,prompt-failed)" ]]; [[ "$output" == *"re-prompt"* ]]
  grep -q ' review 1 spawned login-reviewer-a(claude,prompt-failed)$' "$d/process.md"
}
@test "every spawn failing exits 1 without a spawn-failed process line" {
  open_wave 1
  HERDR_STUB_FAIL="agent start" run dk-review; [ "$status" -eq 1 ]
  [[ "$output" == *"no reviewer spawned (dk-spawn failed for: claude)"* ]]; refute_grep -q 'spawn-failed' "$d/process.md"; refute_grep -q ' review 1 spawned' "$d/process.md"
}
@test "reviewer tier defaults to DK_REVIEW_TIER (ships as L)" {
  open_wave 1; run dk-review; [ "$status" -eq 0 ]
  grep -q '^agent start login-reviewer-a --kind claude --pane wC:p2 -- --model opus --effort medium' "$HERDR_STUB_LOG"
}
@test "DK_REVIEW_TIER=M lowers reviewers to the M tier without touching roles/reviewer.md" {
  printf 'DK_REVIEW_TIER="M"\n' >> "$DK_ROOT/settings.env"
  open_wave 1; run dk-review; [ "$status" -eq 0 ]
  grep -q '^agent start login-reviewer-a --kind claude --pane wC:p2 -- --model sonnet --effort high' "$HERDR_STUB_LOG"
  grep -q '^  L: opus/medium$' "$DK_ROOT/roles/reviewer.md"   # 角色檔的 tier 語義沒被動過
}
@test "--tier still overrides DK_REVIEW_TIER" {
  printf 'DK_REVIEW_TIER="L"\n' >> "$DK_ROOT/settings.env"
  open_wave 1; run dk-review --tier M; [ "$status" -eq 0 ]
  grep -q -- '--model sonnet --effort high' "$HERDR_STUB_LOG"
}
@test "--effort 只換 effort（L 檔預設 opus/medium，整枝評議拉到 high）；不帶值或不合法就死、不派人" {
  open_wave 1; run dk-review --tier L --effort high; [ "$status" -eq 0 ]
  grep -q '^agent start login-reviewer-a --kind claude --pane wC:p2 -- --model opus --effort high' "$HERDR_STUB_LOG"
  : > "$HERDR_STUB_LOG"; run dk-review --effort; [ "$status" -eq 1 ]; refute_grep -q '^agent start' "$HERDR_STUB_LOG"
  run dk-review --effort ultra; [ "$status" -eq 1 ]; refute_grep -q '^agent start' "$HERDR_STUB_LOG"
}
@test "a DK_REVIEW_TIER that is not M or L is refused, naming settings.env" {
  printf 'DK_REVIEW_TIER="S"\n' >> "$DK_ROOT/settings.env"
  open_wave 1; run dk-review
  [ "$status" -eq 1 ]; [[ "$output" == *"settings.env"* ]]; refute_grep -q '^agent start' "$HERDR_STUB_LOG"
}
@test "整枝評議帶累積的 Minor，逐波審查不帶" {
  open_wave 1
  echo "2026-09-19T10:00 minor 1: 變數命名不一致 src/a.sh:12" >> "$d/process.md"
  run dk-review 1; [ "$status" -eq 0 ]
  grep -q '逐波審查不 triage' "$d/briefs/reviewer-a.md"
  refute_grep '變數命名不一致' "$d/briefs/reviewer-a.md"
  dk-wave-close --force >/dev/null 2>&1 || true
  mkdir -p "$d/waves"; echo diff > "$d/waves/task.diff"
  run dk-review --task; [ "$status" -eq 0 ]
  grep -q '變數命名不一致' "$d/briefs/reviewer-a.md"
}

# --- 0.16.0 AC4（#26）：同一個 label 補派 reviewer ---------------------------------
# 原本第二次 dk-review 會從 a 重新取名：dk-spawn 在已有的 login-reviewer-a 身上再開一個，
# 而新的 spawned 行只列這一次的名單，dk-wave-close 只讀最後一行，第一位從此沒人收。
@test "AC4: 同一波補派 → 別名跳過已派的、spawned 行累加、第一位的 pane 不被關" {
  open_wave 1
  run dk-review --kinds claude; [ "$status" -eq 0 ]; [ "${lines[${#lines[@]}-1]}" = "review 1: login-reviewer-a(claude)" ]
  : > "$HERDR_STUB_LOG"
  run dk-review --kinds agy; [ "$status" -eq 0 ]
  [ "${lines[${#lines[@]}-1]}" = "review 1: login-reviewer-a(claude) login-reviewer-b(agy)" ]
  grep -q '^agent start login-reviewer-b --kind agy ' "$HERDR_STUB_LOG"
  refute_grep '^agent start login-reviewer-a ' "$HERDR_STUB_LOG"
  refute_grep '^pane close' "$HERDR_STUB_LOG"
  [ "$(grep ' review 1 spawned ' "$d/process.md" | tail -1 | sed 's/^[^ ]* //')" = "review 1 spawned login-reviewer-a(claude) login-reviewer-b(agy)" ]
  [ -f "$d/briefs/reviewer-b.md" ]
}
@test "AC4: 別名池擴到 a–f；不同 label（別的波）各算各的" {
  open_wave 1
  dk-review --kinds "claude codex agy" >/dev/null
  run dk-review --kinds "claude codex agy"; [ "$status" -eq 0 ]
  [[ "$output" == *"login-reviewer-d(claude) login-reviewer-e(codex) login-reviewer-f(agy)" ]]
  run dk-review --kinds "claude codex"; [ "$status" -eq 1 ]; [[ "$output" == *"別名"* ]]
  mkdir -p "$d/waves"; echo diff > "$d/waves/task.diff"
  run dk-review --task --kinds claude; [ "$status" -eq 0 ]; [ "${lines[${#lines[@]}-1]}" = "review task: login-reviewer-a(claude)" ]
}
@test "bklog Minor①: 別名用完的提示寫明關 pane 不會把別名還回來、只留 skipped 的出路" {
  open_wave 1
  dk-review --kinds "claude codex agy" >/dev/null; dk-review --kinds "claude codex agy" >/dev/null
  run dk-review --kinds claude; [ "$status" -eq 1 ]
  [[ "$output" == *"關 pane 不會把別名還回來"* ]]
  [[ "$output" == *'dk-process "review 1 skipped: <理由>"'* ]]
  refute_grep -q 'dk-wave-close --agent' <<< "$output"
}

# --- 照等級派（dk-tier）-------------------------------------------------------------
@test "tier: small → 1 位 M 檔；設定多個 kind 也只派第一位，DK_REVIEW_MIN 要更多就照它；等級記進 process" {
  open_wave 1; code 130; printf 'DK_REVIEW_KINDS="claude codex"\n' >> "$DK_ROOT/settings.env"
  run dk-review; [ "$status" -eq 0 ]; [[ "$output" == *"等級 small"* ]]
  [ "${lines[${#lines[@]}-1]}" = "review 1: login-reviewer-a(claude)" ]; grep -q -- '--model sonnet --effort high' "$HERDR_STUB_LOG"
  grep -Eq '^[^ ]+ tier 1 small lines 130 files 1: 程式 130 行以內，沒碰到危險類別；危險類別：無$' "$d/process.md"
  refute_grep '你的分工' "$d/briefs/reviewer-a.md"
  printf 'DK_REVIEW_MIN="2"\n' >> "$DK_ROOT/settings.env"; run dk-review; [[ "$output" == *"login-reviewer-b(claude) login-reviewer-c(codex)" ]]
}
@test "tier: medium 照設定的 kind 與檔位；人指定的 --kinds 在 small 也不減" {
  open_wave 1; run dk-review; [ "$status" -eq 0 ]; [[ "$output" == *"等級 medium"*"review 1: login-reviewer-a(claude)" ]]
  grep -q -- '--model opus --effort medium' "$HERDR_STUB_LOG"
  code 1; run dk-review --kinds "codex agy"; [[ "$output" == *"login-reviewer-b(codex) login-reviewer-c(agy)" ]]
}
@test "tier: heavy → 2 位、切片分工不同，只有一個 kind 就派兩位同 kind；兩位都要在裁定行交代" {
  open_wave 1; code 1 "flock 9"
  run dk-review; [ "$status" -eq 0 ]; [[ "$output" == *"review 1: login-reviewer-a(claude) login-reviewer-b(claude)" ]]
  [ "$(grep -c '^agent start login-reviewer-.*--model opus --effort medium' "$HERDR_STUB_LOG")" -eq 2 ]
  grep -q '^## 你的分工：照驗收標準逐條核對$' "$d/briefs/reviewer-a.md"; grep -q '^## 你的分工：專找漏洞與會壞掉的情況$' "$d/briefs/reviewer-b.md"
  for w in 繞過授權 沒測過就合併 誤刪 同時跑 殘留 '併發與鎖（src/a.ts）'; do grep -qF "$w" "$d/briefs/reviewer-b.md"; done
  refute_grep '你的分工：專找漏洞' "$d/briefs/reviewer-a.md"
  grep -Eq '^[^ ]+ tier 1 heavy lines 1 files 1: 碰到危險類別；危險類別：併發與鎖（src/a.ts）$' "$d/process.md"
  echo "2026-01-01T00:00 review 1 verdict a: ok" >> "$d/process.md"
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"does not account for reviewer b"* ]]
}
@test "tier: heavy 設定兩個 kind 就各派一位；brief 或 --kinds 只寫一個也補到兩位" {
  open_wave 1; code 401; printf 'DK_REVIEW_KINDS="claude codex"\n' >> "$DK_ROOT/settings.env"
  run dk-review; [[ "$output" == *"review 1: login-reviewer-a(claude) login-reviewer-b(codex)" ]]
  sed -i '/ review 1 spawned /d' "$d/process.md"; run dk-review --kinds agy; [[ "$output" == *"review 1: login-reviewer-a(agy) login-reviewer-b(agy)" ]]
}
@test "tier: heavy 有一位被關掉 → 補派只補一位，拿到沒人做的那份分工" {
  open_wave 1; code 401; dk-review >/dev/null 2>&1
  dk-wave-close --agent login-reviewer-b >/dev/null
  run dk-review --kinds agy; [[ "$output" == *"login-reviewer-b(claude) login-reviewer-c(agy)" ]]; grep -q '你的分工：專找漏洞' "$d/briefs/reviewer-c.md"
  dk-wave-close --agent login-reviewer-a >/dev/null
  run dk-review; [[ "$output" == *"login-reviewer-c(agy) login-reviewer-d(claude)" ]]; grep -q '你的分工：照驗收標準' "$d/briefs/reviewer-d.md"
}
@test "tier: 給了 --tier 就完全照指定的，等級只記錄" {
  open_wave 1; code 401; run dk-review --tier M; [ "$status" -eq 0 ]
  [[ "$output" == *"review 1: login-reviewer-a(claude)" ]]; grep -q -- '--model sonnet --effort high' "$HERDR_STUB_LOG"; refute_grep '你的分工' "$d/briefs/reviewer-a.md"
  grep -q ' tier 1 heavy lines 401 .*檔位照指定的 M$' "$d/process.md"
}
@test "tier: 判不出等級 → 當 heavy、派兩位、行數記 ?" {
  open_wave 1; sed -i 's/ repo main base .*/ repo main base deadbee/' "$d/process.md"
  run dk-review; [ "$status" -eq 0 ]; [[ "$output" == *"login-reviewer-a(claude) login-reviewer-b(claude)" ]]
  grep -Eq '^[^ ]+ tier 1 heavy lines \? files \?: 判不出等級' "$d/process.md"
}
@test "tier: 只有一波的任務，small 也是 1 位 L 檔 high effort；heavy 是 2 位 L 檔 high effort；--task 相同" {
  sed -i '/^| 2 |/d' "$d/brief.md"; open_wave 1; code 1
  run dk-review; [[ "$output" == *"等級 small"*"review 1: login-reviewer-a(claude)" ]]; grep -q -- '--model opus --effort high' "$HERDR_STUB_LOG"
  : > "$HERDR_STUB_LOG"; echo diff > "$d/waves/task.diff"; run dk-review --task; [[ "$output" == *"review task: login-reviewer-a(claude)" ]]; grep -q -- '--model opus --effort high' "$HERDR_STUB_LOG"
  code 401; sed -i '/ review 1 spawned /d' "$d/process.md"; : > "$HERDR_STUB_LOG"
  run dk-review; [[ "$output" == *"review 1: login-reviewer-a(claude) login-reviewer-b(claude)" ]]; [ "$(grep -c -- '--model opus --effort high' "$HERDR_STUB_LOG")" -eq 2 ]
}
@test "tier: 領導上調過的等級，dk-review 照上調的派、理由進 process" {
  open_wave 1; code 1; dk-tier 1 --raise heavy "第一次動結帳" >/dev/null
  run dk-review; [[ "$output" == *"login-reviewer-b(claude)" ]]; grep -q ' tier 1 heavy lines 1 .*第一次動結帳' "$d/process.md"
}

# ── 子代理模式 ────────────────────────────────────────────────────────────────
sub_mode() { # setup 建好的任務改成子代理模式：沒裝 herdr、HERDR_* 全 unset、在 Claude Code 裡
  no_herdr; claude_host sess-a; echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-sess-a"
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"
}
@test "subworker AC7: 沒有 herdr 時打包、照等級派、分工、補派、整枝評議都走得完" {
  sub_mode; dk-wave-open 1 >/dev/null; code 131; run dk-review-pack 1; [ "$status" -eq 0 ]
  run dk-review; [ "$status" -eq 0 ]; [[ "$output" == *"review 1: login-reviewer-a(claude)"* ]]; [[ "$output" == *"subagent_type: dkbo-worker"* ]]; [[ "$output" == *"等級 medium"* ]]
  grep -q ' review 1 spawned login-reviewer-a(claude)$' "$d/process.md"; grep -Eq '^login-reviewer-a subagent [0-9]+ review 0 0$' "$d/.panes"
  grep -q "$d/briefs/reviewer-a.md" "$d/briefs/reviewer-a.dispatch.md"; grep -q "DK_ISOLATED='1'" "$d/briefs/reviewer-a.dispatch.md"
  mkdir -p "$WORKTREE_PATH/src/auth"; echo 'x = 1' > "$WORKTREE_PATH/src/auth/login.ts"; dk-wave-close --agent login-reviewer-a 2>/dev/null
  run dk-review --kinds "claude claude"; [ "$status" -eq 0 ]; [[ "$output" == *"login-reviewer-a(claude) login-reviewer-b(claude) login-reviewer-c(claude)"* ]]
  [ "$(grep -c '^subagent_type: ' <<< "$output")" -eq 2 ]; grep -q '你的分工' "$d/briefs/reviewer-b.md"; grep -q '你的分工' "$d/briefs/reviewer-c.md"
  dk-review-pack --task >/dev/null; run dk-review --task; [ "$status" -eq 0 ]; grep -q ' review task spawned ' "$d/process.md"; [[ "$output" == *"effort: high"* ]]
  [ -z "$(stub_calls)" ]
}
@test "subworker AC3(c): 名單（設定、審查欄、--kinds）含非 claude → exit 1、一位都不派、指 --kinds claude" {
  sub_mode; open_wave 1; none() { [ "$status" -eq 1 ]; [[ "$output" == *"--kinds claude"* ]]; [[ "$output" == *codex* ]]; [ ! -s "$d/.panes" ]; refute_grep ' spawned \| spawn ' "$d/process.md"; }
  run dk-review --kinds "claude codex"; none
  echo 'DK_REVIEW_KINDS="claude codex"' >> "$DK_ROOT/settings.env"; run dk-review; none
  echo 'DK_REVIEW_KINDS="claude"' >> "$DK_ROOT/settings.env"; sed -i 's/^\(| 1 | 實作 | backend .*\)| 預設 |$/\1| kinds: codex |/' "$d/brief.md"; run dk-review; none
  run dk-review --kinds claude; [ "$status" -eq 0 ]
}

# ── lightroute AC9：指定審查的 model／effort ──────────────────────────────────
@test "lightroute AC9: --model／--effort 傳到派工，model 行是指定值；兩種模式都一樣" {
  open_wave 1; run dk-review --model sonnet --effort low; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep '^agent start login-reviewer-a ' "$HERDR_STUB_LOG" | grep -q -- '--model sonnet --effort low'; grep -Eq ' model 1 login-reviewer-a review claude [ML] sonnet/low$' "$d/process.md"
  : > "$d/.panes"; sub_mode; run dk-review --kinds claude --model opus --effort low; [ "$status" -eq 0 ]
  [[ "$output" == *$'model: opus\neffort: low'* ]]; grep -Eq ' model 1 login-reviewer-b review claude [ML] opus/low$' "$d/process.md"
}
@test "lightroute AC9: 整枝評議只給 --model 時 effort 仍是 high" {
  mkdir -p "$d/waves"; echo diff > "$d/waves/task.diff"; run dk-review --task --kinds claude --model sonnet; [ "$status" -eq 0 ]
  grep -q -- '--model sonnet --effort high' "$HERDR_STUB_LOG"
}
@test "lightroute AC9: 名單裡有一個 kind 不收就一位都不派；值空的也擋" {
  open_wave 1; cp "$d/process.md" p0
  for a in "--model opus" "--model nope" "--effort max"; do
    # shellcheck disable=SC2086
    run dk-review --kinds "claude codex" $a; [ "$status" -eq 1 ]; [[ "$output" == *"一位都沒派"* ]] || { echo "$output"; false; }
  done
  run dk-review --model; [ "$status" -eq 1 ]
  refute_grep '^agent start' "$HERDR_STUB_LOG"; cmp p0 "$d/process.md"
}
