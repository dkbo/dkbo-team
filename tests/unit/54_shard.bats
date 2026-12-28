load ../helpers
# tests/run.sh --shard：漏掉一個檔，CI 會綠著少測。
@test "--shard：N 份合起來剛好是 tests/unit 的每一檔，不重不漏" {
  local n i
  for n in 1 3 4 8; do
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
  # PR（含到 beta 的）一律整套：不帶 --changed、不看 base；分片與並行照寫
  grep -qF 'tests/run.sh --jobs "$(nproc)" --shard "$SHARD" | awk ' <<< "$s"
  [ "$(grep -cE -- '--changed|BASE|base_ref|base\.sha' <<< "$s")" = 0 ]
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
@test "ci.yml：整套記號只在整套那一步成功時才有" {
  local s
  s=$(ci_step 'name: 整套 bats 跑完且全綠'); [ -n "$s" ]
  grep -qxF "        if: steps.bats.outcome == 'success'" <<< "$s"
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
@test "--changed：拆檔整組跑——只有一半提到、只在共用的 .bash 提到、或改到其中一檔，兩半都選" {
  changed_repo
  local f
  echo x > "$R/.dkbo/bin/dk-zzz"; printf '# dk-zzz\n' >> "$R/tests/unit/09_watch.bash"; rc_commit seed; BASE=$(git -C "$R" rev-parse HEAD)
  echo y > "$R/.dkbo/bin/dk-zzz"
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/l"
  for f in 09_watch 09_watch_b; do grep -qx "tests/unit/$f.bats" "$BATS_TEST_TMPDIR/l"; done
  refute_grep 'bash$' "$BATS_TEST_TMPDIR/l"
  git -C "$R" checkout -q -- .
  echo x > "$R/.dkbo/bin/dk-qqq"; printf '# dk-qqq\n' >> "$R/tests/unit/12_task_close_b.bats"; rc_commit half; BASE=$(git -C "$R" rev-parse HEAD)
  echo y > "$R/.dkbo/bin/dk-qqq"
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/l"
  for f in 12_task_close 12_task_close_b; do grep -qx "tests/unit/$f.bats" "$BATS_TEST_TMPDIR/l"; done
  git -C "$R" checkout -q -- .; echo '# x' >> "$R/tests/unit/45_ship.bash"
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/l"
  for f in 45_ship 45_ship_b; do grep -qx "tests/unit/$f.bats" "$BATS_TEST_TMPDIR/l"; done
}
@test "--changed：設定與說明檔只選讀本倉那一份的測試；腳本仍是提到就選" {
  changed_repo
  local u="$R/tests/unit"
  printf '# 夾具自己寫的 >> "$DK_ROOT/settings.env"\n' > "$u/70_fixture.bats"
  printf '# grep x "$REPO_ROOT/.dkbo/settings.env"\n' > "$u/71_repo.bats"
  printf '# 只是講到 PROTOCOL.md\n' > "$u/72_word.bats"
  printf '# for f in README.md x; do\nfor f in README.md x; do\n  : "$REPO_ROOT/$f"\ndone\n' > "$u/75_loop.bats"
  printf '# grep x "$DK_ROOT/PROTOCOL.md"\n' > "$u/73_read.bats"
  printf '# dk-title 與 settings.env\n' > "$u/74_script.bats"
  echo x > "$R/.dkbo/settings.env"; echo x > "$R/.dkbo/PROTOCOL.md"; rc_commit seed; BASE=$(git -C "$R" rev-parse HEAD)
  echo y > "$R/.dkbo/settings.env"
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/l"
  grep -qx 'tests/unit/71_repo.bats' "$BATS_TEST_TMPDIR/l"
  refute_grep '70_fixture|74_script' "$BATS_TEST_TMPDIR/l"
  git -C "$R" checkout -q -- .; echo y > "$R/.dkbo/PROTOCOL.md"
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/l"
  grep -qx 'tests/unit/73_read.bats' "$BATS_TEST_TMPDIR/l"
  grep -qx 'tests/unit/25_docs_policy.bats' "$BATS_TEST_TMPDIR/l"
  refute_grep '72_word' "$BATS_TEST_TMPDIR/l"
  git -C "$R" checkout -q -- .; echo y > "$R/.dkbo/bin/dk-title"
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/l"
  grep -qx 'tests/unit/74_script.bats' "$BATS_TEST_TMPDIR/l"
  git -C "$R" checkout -q -- .; echo y > "$R/README.md"
  "$R/tests/run.sh" --changed "$BASE" --list > "$BATS_TEST_TMPDIR/l"
  grep -qx 'tests/unit/75_loop.bats' "$BATS_TEST_TMPDIR/l"
}
@test "--changed：base 不是 commit 就 exit 2，不會退回跑整套" {
  local a
  for a in '' nope; do run "$REPO_ROOT/tests/run.sh" --changed "$a" --list; [ "$status" -eq 2 ]; done
}
