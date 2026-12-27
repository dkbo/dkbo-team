load ../helpers
# tests/run.sh --shard：漏掉一個檔，CI 會綠著少測。
@test "--shard：N 份合起來剛好是 tests/unit 的每一檔，不重不漏" {
  local n i
  for n in 1 3 4; do
    diff <(cd "$REPO_ROOT" && printf '%s\n' tests/unit/*.bats | LC_ALL=C sort) \
         <(for ((i = 1; i <= n; i++)); do "$REPO_ROOT/tests/run.sh" --shard "$i/$n" --list; done | LC_ALL=C sort)
  done
}
@test "--shard：參數不對 exit 2，不會退回跑整套" {
  local a
  for a in '' 0/4 5/4 4 a/b; do run "$REPO_ROOT/tests/run.sh" --shard "$a" --list; [ "$status" -eq 2 ]; done
}
@test "ci.yml 的分片編號 1..N 與分母一致" {
  local y="$REPO_ROOT/.github/workflows/ci.yml" n
  n=$(sed -nE 's/^ *env: \{ SHARD: "\$\{\{ matrix\.shard \}\}\/([0-9]+)" \}$/\1/p' "$y"); [ -n "$n" ]
  grep -qF "shard: [$(seq -s ', ' 1 "$n")]" "$y"
}
@test "夾具不帶歷史任務的 waves、briefs、state，任務資料夾的其他檔照帶" {
  local src="$BATS_TEST_TMPDIR/s" t
  mkdir -p "$src/.dkbo/.sessions"; for t in waves briefs state; do mkdir -p "$src/.dkbo/tasks/old/$t"; echo x > "$src/.dkbo/tasks/old/$t/f"; done
  echo x > "$src/.dkbo/tasks/old/brief.md"
  fixture_copy_dkbo "$src" "$BATS_TEST_TMPDIR/d"
  [ "$(ls -A "$BATS_TEST_TMPDIR/d/tasks/old")" = brief.md ]
}

# test job 的一個步驟（從 `      - <第一行>` 到下一個步驟），去掉註解
ci_job() { sed -n '/^  test:$/,/^  shellcheck:$/p' "$REPO_ROOT/.github/workflows/ci.yml"; }
ci_step() { ci_job | grep -vE '^ *#' | awk -v h="      - $1" '/^      - / { on = ($0 == h) } on'; }
@test "ci.yml 往正式版的路上都跑整套 bats，跳過的是步驟不是 job" {
  local job s w
  job=$(ci_job)
  # 只有兩個 if，都在步驟裡：跑整套、整套記號。job 層一個都不能有，不然 publish 會跟著 skip
  [ "$(grep -cE '^ +(- )?if: ' <<< "$job")" = 2 ]
  [ "$(grep -cE '^    if:' <<< "$job")" = 0 ]
  s=$(ci_step 'id: bats'); grep -qxF '        if: >-' <<< "$s"
  for w in "github.ref == 'refs/heads/master'" "github.event_name == 'pull_request'" "github.ref_type == 'tag'" \
           "startsWith(github.ref, 'refs/heads/release/')" "startsWith(github.ref, 'refs/heads/hotfix/')"; do
    grep -qF "$w ||" <<< "$s"
  done
  # beta 不跑整套：手動執行那一項排除它，其他項都沒提到它
  grep -qxF "          (github.event_name == 'workflow_dispatch' && github.ref != 'refs/heads/beta'))" <<< "$s"
  [ "$(grep -c beta <<< "$s")" = 1 ]
  # 到 master 的 PR 不給 BASE，才會是整套
  grep -qF "BASE: \"\${{ github.base_ref != 'master' && github.event.pull_request.base.sha || '' }}\"" <<< "$s"
}
@test "ci.yml：只有 ci-dedupe 成功且明確輸出 skip 才跳過整套；那一步壞掉不會紅，也不會拖住" {
  local s
  s=$(ci_step 'id: bats')
  [ "$(grep -A1 -xF '        if: >-' <<< "$s" | tail -1)" = "          (steps.dedupe.outcome != 'success' || steps.dedupe.outputs.suite != 'skip') && (" ]
  [ "$(ci_job | grep -c 'steps\.dedupe')" = 1 ]
  s=$(ci_step 'id: dedupe')
  grep -qxF '        continue-on-error: true' <<< "$s"
  grep -qxF '        timeout-minutes: 2' <<< "$s"
  grep -qxF '        run: tools/ci-dedupe' <<< "$s"     # 外人可控的字串只走 env
  grep -qxF '          GH_TOKEN: ${{ github.token }}' <<< "$s"
  grep -qxF '          HEAD_REPO: ${{ github.event.pull_request.head.repo.full_name }}' <<< "$s"
  grep -qxF '          HEAD_SHA: ${{ github.event.pull_request.head.sha }}' <<< "$s"
  [ "$(grep -c '\${{' <<< "$s")" = 3 ]
}
@test "ci.yml：整套記號只在整套那一步成功時才有，精簡版不算" {
  local s
  s=$(ci_step 'name: 整套 bats 跑完且全綠'); [ -n "$s" ]
  grep -qxF "        if: steps.bats.outcome == 'success' && (github.event_name != 'pull_request' || github.base_ref == 'master')" <<< "$s"
  [ "$(grep -c 'continue-on-error' <<< "$s$(ci_step 'id: bats')")" = 0 ]   # 有的話，紅了也會往下走
  # 記號排在整套後面
  [ "$(ci_job | grep -E '^      - (id: bats|name: 整套)' | head -1)" = '      - id: bats' ]
}
@test "ci.yml：權限只有 test job 多 actions: read；publish 與 prepare-release 的接線沒變" {
  local y="$REPO_ROOT/.github/workflows/ci.yml" p
  [ "$(sed -n '/^permissions:$/,/^$/p' "$y" | grep -c .)" = 2 ]; grep -qx '  contents: read' "$y"
  [ "$(grep -c 'permissions:' "$y")" = 3 ]
  ci_job | grep -qE '^    permissions: \{ contents: read, actions: read \}( |$)'
  [ "$(grep -v '^ *#' "$y" | grep -c 'actions: read')" = 1 ]
  p=$(sed -n '/^  publish:$/,$p' "$y")
  grep -qxF "    if: github.event_name != 'pull_request' && (github.ref == 'refs/heads/master' || github.ref == 'refs/heads/beta')" <<< "$p"
  grep -qxF '    needs: [test, shellcheck]' <<< "$p"
  # 機器人開的 PR 不觸發 CI，整套靠這一行跑到
  grep -qE '^ +gh workflow run ci\.yml --ref "release/\$v"( |$)' "$REPO_ROOT/.github/workflows/prepare-release.yml"
}

# --changed：在暫存倉裡改一個檔、commit，看挑了哪些測試檔
changed_repo() {
  R="$BATS_TEST_TMPDIR/r"; mkdir -p "$R/tests" "$R/.dkbo/bin"
  cp -r "$REPO_ROOT/tests/unit" "$REPO_ROOT/tests/run.sh" "$REPO_ROOT/tests/helpers.bash" "$R/tests/"
  echo x > "$R/.dkbo/bin/dk-title"
  git -C "$R" init -q; git -C "$R" add -A; rc_commit base; BASE=$(git -C "$R" rev-parse HEAD)
}
rc_commit() { git -C "$R" add -A; git -C "$R" -c user.name=t -c user.email=t@t commit -qm "$1"; }
@test "--changed：只改 changes/ 時是固定的快速檢查；改程式會加上提到它的測試；分片不重不漏" {
  local i
  changed_repo
  mkdir -p "$R/changes"; echo x > "$R/changes/a.md"; rc_commit frag
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/q"
  grep -qx 'tests/unit/21_version.bats' "$BATS_TEST_TMPDIR/q"
  [ "$(grep -cE '46_title|12_task_close' "$BATS_TEST_TMPDIR/q")" = 0 ]
  echo y > "$R/.dkbo/bin/dk-title"; echo '# x' >> "$R/tests/unit/39_procs.bats"; rc_commit code
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/c"
  grep -qx 'tests/unit/46_title.bats' "$BATS_TEST_TMPDIR/c"
  grep -qx 'tests/unit/39_procs.bats' "$BATS_TEST_TMPDIR/c"
  diff "$BATS_TEST_TMPDIR/c" <(for i in 1 2 3 4; do "$R/tests/run.sh" --changed "$BASE" --shard "$i/4" --list; done | LC_ALL=C sort)
}
@test "--changed：還沒 commit 的改動（含已 staged）與未追蹤的檔也算；乾淨時結果不變，忽略的檔不算" {
  changed_repo
  echo 'ignored/' > "$R/.gitignore"; rc_commit ignore; BASE=$(git -C "$R" rev-parse HEAD)
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/clean"
  [ "$(grep -cE '46_title|39_procs|99_new' "$BATS_TEST_TMPDIR/clean")" = 0 ]
  mkdir -p "$R/ignored"; echo y > "$R/ignored/dk-title"
  diff "$BATS_TEST_TMPDIR/clean" <("$R/tests/run.sh" --changed "$BASE" --list)
  echo y > "$R/.dkbo/bin/dk-title"                                  # 改了沒 add
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/l"
  grep -qx 'tests/unit/46_title.bats' "$BATS_TEST_TMPDIR/l"
  git -C "$R" add -A; git -C "$R" diff --cached --quiet && false    # 已 staged
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/l"
  grep -qx 'tests/unit/46_title.bats' "$BATS_TEST_TMPDIR/l"
  git -C "$R" reset -q; git -C "$R" checkout -q -- .
  printf '@test "n" { true; }\n' > "$R/tests/unit/99_new.bats"      # 未追蹤
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/l"
  grep -qx 'tests/unit/99_new.bats' "$BATS_TEST_TMPDIR/l"
}
@test "--changed：未追蹤的測試 stub 一樣是整套" {
  changed_repo
  mkdir -p "$R/tests/stub"; echo x > "$R/tests/stub/new"
  diff <("$R/tests/run.sh" --changed "$BASE" --list) <(cd "$R" && printf '%s\n' tests/unit/*.bats)
}
@test "--changed：測試共用底座動了就是整套" {
  changed_repo
  echo '# x' >> "$R/tests/helpers.bash"; rc_commit helpers
  diff <("$R/tests/run.sh" --changed "$BASE" --list) <(cd "$R" && printf '%s\n' tests/unit/*.bats)
}
@test "--changed：base 不是 commit 就 exit 2，不會退回跑整套" {
  local a
  for a in '' nope; do run "$REPO_ROOT/tests/run.sh" --changed "$a" --list; [ "$status" -eq 2 ]; done
}

# --parallel：假的 bats 照檔名印 TAP，不真的跑測試。檔裡的 `# fake:` 決定那一檔怎麼壞
FAKE_BATS='#!/usr/bin/env bash
fs=(); for a in "$@"; do case "$a" in *.bats) fs+=("$a");; esac; done
printf "%s\n" "${fs[@]}" >> "$FAKE_LOG"
n=$(cat "${fs[@]}" | grep -c "^@test "); echo "1..$n"; i=0; rc=0
for f in "${fs[@]}"; do
  if grep -q "^# fake: cut" "$f"; then echo "斷掉了" >&2; exit 1; fi
  if grep -q "^# fake: short" "$f"; then exit 0; fi
  while IFS= read -r t; do
    i=$((i + 1)); t=${t#@test \"}; t=${t%%\"*}
    if grep -q "^# fake: red" "$f"; then echo "not ok $i $t"; echo "# (in test file $f, line 1)"; echo "#   ok 9 假的"; rc=1; else echo "ok $i $t"; fi
  done < <(grep "^@test " "$f")
  if grep -q "^# fake: rc" "$f"; then rc=1; fi
done
exit $rc'
par_repo() { # 五個檔，每檔兩條
  local f
  R="$BATS_TEST_TMPDIR/p"; export FAKE_LOG="$BATS_TEST_TMPDIR/ran"; : > "$FAKE_LOG"
  mkdir -p "$R/tests/unit" "$R/tests/lib/bats-core/bin"; cp "$REPO_ROOT/tests/run.sh" "$R/tests/"
  for f in a b c d e; do printf '@test "%s 一" { true; }\n@test "%s 二" { true; }\n' "$f" "$f" > "$R/tests/unit/$f.bats"; done
  printf '%s\n' "$FAKE_BATS" > "$R/tests/lib/bats-core/bin/bats"; chmod +x "$R/tests/lib/bats-core/bin/bats"
}
par() { rc=0; "$R/tests/run.sh" "$@" </dev/null > "$BATS_TEST_TMPDIR/out" 2> "$BATS_TEST_TMPDIR/err" || rc=$?; }
numbers_ok() { # 計畫行在最前面、只有一行，編號 1..N 連號
  [ "$(head -1 "$BATS_TEST_TMPDIR/out")" = "1..$1" ]; [ "$(grep -c '^1\.\.' "$BATS_TEST_TMPDIR/out")" = 1 ]
  diff <(sed -nE 's/^(not )?ok ([0-9]+) .*/\2/p' "$BATS_TEST_TMPDIR/out") <(seq 1 "$1")
}
@test "--parallel：全綠時 exit 0，合成一份連號的 TAP，每檔剛好跑一次；份數比檔多也行" {
  local n
  par_repo
  for n in '' 1 3 9; do
    : > "$FAKE_LOG"; par --parallel $n; [ "$rc" = 0 ] || { cat "$BATS_TEST_TMPDIR/err"; false; }
    numbers_ok 10
    diff <(LC_ALL=C sort "$FAKE_LOG") <(cd "$R" && printf '%s\n' tests/unit/*.bats)
    grep -qF '通過 10／10' "$BATS_TEST_TMPDIR/err"
  done
}
@test "--parallel：有紅就 exit 1，說明行跟著那一條，stderr 列出紅的" {
  par_repo; echo '# fake: red' >> "$R/tests/unit/c.bats"
  par --parallel 3; [ "$rc" = 1 ]; numbers_ok 10
  [ "$(grep -c '^not ok ' "$BATS_TEST_TMPDIR/out")" = 2 ]
  grep -A2 -E '^not ok [0-9]+ c 一$' "$BATS_TEST_TMPDIR/out" | grep -qxF '# (in test file tests/unit/c.bats, line 1)'
  grep -qxF '#   ok 9 假的' "$BATS_TEST_TMPDIR/out"            # 說明行不重編號、不算條數
  grep -qF '通過 8／10' "$BATS_TEST_TMPDIR/err"; grep -qE '^  not ok [0-9]+ c 二$' "$BATS_TEST_TMPDIR/err"
  [ "$(grep -c '^Bail out!' "$BATS_TEST_TMPDIR/out")" = 0 ]
}
@test "--parallel：有一份中途斷掉、少跑、沒紅卻 exit 非 0、沒有計畫行，都 exit 1 並指出哪一份" {
  local how
  for how in cut short rc; do
    par_repo; echo "# fake: $how" >> "$R/tests/unit/b.bats"
    par --parallel 5; [ "$rc" = 1 ] || { echo "$how: $rc"; false; }
    grep -q '^Bail out!' "$BATS_TEST_TMPDIR/out"               # 只看 stdout 的人也不會當成跑完
    grep -F '沒跑完' "$BATS_TEST_TMPDIR/err" | grep -qF 'tests/unit/b.bats'
  done
  par_repo; printf '#!/bin/sh\nexit 0\n' > "$R/tests/lib/bats-core/bin/bats"
  par --parallel 2; [ "$rc" = 1 ]; grep -qF '沒跑完' "$BATS_TEST_TMPDIR/err"
}
@test "--parallel：沒有 bats-core 時只下載一次；下載失敗就 exit 非 0、什麼都不跑" {
  par_repo; mv "$R/tests/lib/bats-core" "$BATS_TEST_TMPDIR/src"; mkdir -p "$BATS_TEST_TMPDIR/bin"
  printf '#!/bin/sh\necho "$@" >> "%s/clones"\ncp -r "%s/src" tests/lib/bats-core\n' "$BATS_TEST_TMPDIR" "$BATS_TEST_TMPDIR" > "$BATS_TEST_TMPDIR/bin/git"
  chmod +x "$BATS_TEST_TMPDIR/bin/git"
  PATH="$BATS_TEST_TMPDIR/bin:$PATH" par --parallel 4; [ "$rc" = 0 ]; numbers_ok 10
  [ "$(grep -c . "$BATS_TEST_TMPDIR/clones")" = 1 ]
  rm -r "$R/tests/lib/bats-core"; : > "$FAKE_LOG"; printf '#!/bin/sh\nexit 128\n' > "$BATS_TEST_TMPDIR/bin/git"
  PATH="$BATS_TEST_TMPDIR/bin:$PATH" par --parallel 4; [ "$rc" != 0 ]
  [ ! -s "$FAKE_LOG" ]; [ ! -s "$BATS_TEST_TMPDIR/out" ]
}
@test "--parallel：跟 --shard、--list 併用或多帶參數 exit 2；跟 --changed 併用只跑挑到的檔" {
  par_repo
  par --parallel 2 --shard 1/2; [ "$rc" = 2 ]
  par --shard 1/2 --parallel; [ "$rc" = 2 ]
  par --parallel --list; [ "$rc" = 2 ]
  par --parallel 0; [ "$rc" = 2 ]
  par --parallel 2 tests/unit/a.bats; [ "$rc" = 2 ]
  [ ! -s "$FAKE_LOG" ]
  local r="$R"; changed_repo
  mkdir -p "$R/tests/lib"; cp -r "$r/tests/lib/bats-core" "$R/tests/lib/"; echo 'tests/lib/' > "$R/.git/info/exclude"
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/want"
  par --changed "$BASE" --parallel 3; [ "$rc" = 0 ] || { cat "$BATS_TEST_TMPDIR/err"; false; }
  diff <(LC_ALL=C sort "$FAKE_LOG") "$BATS_TEST_TMPDIR/want"
}
