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

@test "ci.yml 往正式版的路上都跑整套 bats，跳過的是步驟不是 job" {
  local job w
  job=$(sed -n '/^  test:$/,/^  shellcheck:$/p' "$REPO_ROOT/.github/workflows/ci.yml")
  [ "$(grep -cE '^ +(- )?if: ' <<< "$job")" = 1 ]
  grep -qxF '      - if: >-' <<< "$job"
  for w in "github.ref == 'refs/heads/master'" "github.event_name == 'pull_request'" "github.ref_type == 'tag'" \
           "startsWith(github.ref, 'refs/heads/release/')" "startsWith(github.ref, 'refs/heads/hotfix/')"; do
    grep -qF "$w ||" <<< "$job"
  done
  # 到 master 的 PR 不給 BASE，才會是整套
  grep -qF "BASE: \"\${{ github.base_ref != 'master' && github.event.pull_request.base.sha || '' }}\"" <<< "$job"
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
