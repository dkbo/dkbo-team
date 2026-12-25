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
  for w in "github.ref == 'refs/heads/master'" "github.base_ref == 'master'" "github.ref_type == 'tag'" \
           "startsWith(github.ref, 'refs/heads/release/')" "startsWith(github.ref, 'refs/heads/hotfix/')"; do
    grep -qF "$w ||" <<< "$job"
  done
}
