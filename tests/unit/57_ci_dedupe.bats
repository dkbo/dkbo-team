load ../helpers
# tools/ci-dedupe：同一個 tree 的整套 bats 跑過了沒。真 git 倉＋假 gh（回應照 0.23.0 那三次 run 的欄位形狀），不連網。
# 誤放（沒跑過卻跳過）比多跑一次嚴重，所以反例比正例多。
CI=.github/workflows/ci.yml
setup() {
  T="$BATS_TEST_TMPDIR"; R="$T/r"; API="$T/api"; mkdir -p "$T/bin" "$API"
  MARK=$(sed -nE "s/^MARK='(.*)'$/\1/p" "$REPO_ROOT/tools/ci-dedupe")
  git init -q -b master "$R"; cd "$R"; git config user.name t; git config user.email t@t
  echo 1 > a; git add a; git commit -qm base
  git checkout -q -b release/0.23.0; echo 2 > a; git commit -qam release
  SHA=$(git rev-parse HEAD); TREE=$(git rev-parse 'HEAD^{tree}')
  git checkout -q master; git merge -q --no-ff -m merge release/0.23.0   # tree 與分支相同，sha 不同
  cat > "$T/bin/gh" <<'GH'
#!/usr/bin/env bash
echo "$*" >> "$API/calls"
[ "$#" -eq 2 ] && [ "$1" = api ] || { echo "只准 gh api <網址>：$*" >> "$API/bad"; exit 1; }
case "$2" in
  repos/dkbo/dkbo-team/actions/workflows/ci.yml/runs\?*head_sha=*) k=sha;;
  repos/dkbo/dkbo-team/actions/workflows/ci.yml/runs\?*status=success*) k=runs;;
  repos/dkbo/dkbo-team/actions/runs/*/jobs\?*) k=${2#*/actions/runs/}; k=jobs-${k%%/*};;
  repos/dkbo/dkbo-team/actions/workflows/ci.yml/runs\?*status=failure*) k=failed;;
  *) echo "沒料到的網址：$2" >> "$API/bad"; exit 1;;
esac
[ ! -f "$API/$k.sh" ] || . "$API/$k.sh"
[ -f "$API/$k.json" ] || { echo 'gh: Not Found (HTTP 404)' >&2; exit 1; }
cat "$API/$k.json"
GH
  chmod +x "$T/bin/gh"; export API
  : > "$API/calls"; list runs; list sha; list failed
}
teardown() { cd /; }

# run ID [jq 改寫]：一筆 run，預設是 0.23.0 發布時 push release/0.23.0 那次的樣子
run_json() {
  jq -nc --argjson id "$1" --arg sha "$SHA" --arg tree "$TREE" '{id: $id, name: "ci", node_id: "x", head_branch: "release/0.23.0", head_sha: $sha,
    path: ".github/workflows/ci.yml", display_title: "release: 0.23.0", run_number: 150, event: "push", status: "completed", conclusion: "success",
    workflow_id: 1, pull_requests: [], html_url: "https://github.com/dkbo/dkbo-team/actions/runs/\($id)", run_attempt: 1,
    created_at: "2026-12-26T11:05:31Z", run_started_at: "2026-12-26T11:05:31Z", updated_at: "2026-12-26T11:20:02Z",
    head_commit: {id: $sha, tree_id: $tree, message: "release: 0.23.0"},
    repository: {full_name: "dkbo/dkbo-team", fork: false}, head_repository: {full_name: "dkbo/dkbo-team", fork: false}} | '"${2:-.}"
}
list() { # runs|sha|failed [run_json 的輸出…]：查詢的回應
  local k="$1"; shift
  printf '%s\n' "$@" | jq -sc '{total_count: length, workflow_runs: .}' > "$API/$k.json"
}
jobs() { # ID [jq 改寫]：八份都真的跑完整套
  jq -nc --arg m "$MARK" --argjson id "$1" '
    def step(n; c): {name: n, status: "completed", conclusion: c, number: 1};
    def job(n; s): {id: 160584087288, run_id: $id, workflow_name: "ci", run_attempt: 1, status: "completed", conclusion: "success", name: n, steps: s, labels: ["ubuntu-latest"]};
    {total_count: 11, jobs: ([3, 4, 2, 1, 8, 7, 6, 5 | job("bats (\(.)/8)"; [step("Set up job"; "success"), step("Run actions/checkout@v7"; "success"), step($m; "success"), step("Complete job"; "success")])]
      + [job("shellcheck"; []), job("publish"; []), (job("PR policy"; []) | .conclusion = "skipped")])} | '"${2:-.}" > "$API/jobs-$1.json"
}
# ask EVENT REF [VAR=值…]：照 GitHub runner 給的環境跑腳本；判斷在 $SUITE，log 在 $OUT
ask() {
  local ev="$1" ref="$2"; shift 2
  : > "$T/output"
  run env PATH="$T/bin:$PATH" GITHUB_REPOSITORY=dkbo/dkbo-team GITHUB_SERVER_URL=https://github.com GITHUB_OUTPUT="$T/output" \
    GITHUB_EVENT_NAME="$ev" GITHUB_REF="$ref" SHARD=2/8 GITHUB_BASE_REF= GITHUB_HEAD_REF= HEAD_REPO= HEAD_SHA= "$@" "$REPO_ROOT/tools/ci-dedupe"
  OUT="$output"; SUITE=$(cat "$T/output")
  echo "status=$status suite=$SUITE"; echo "$OUT"
  [ "$status" -eq 0 ]; [ ! -f "$API/bad" ] || { cat "$API/bad"; false; }
}
master() { ask push refs/heads/master "$@"; }
pr() { ask pull_request refs/pull/13/merge GITHUB_BASE_REF=master GITHUB_HEAD_REF=release/0.23.0 HEAD_REPO=dkbo/dkbo-team HEAD_SHA="$SHA" "$@"; }
skips() { [ "$SUITE" = suite=skip ]; grep -q '^::notice::' <<< "$OUT"; grep -qF "$1" <<< "$OUT"; }
full() { [ "$SUITE" = suite=full ]; [ "$(grep -c '^::notice::' <<< "$OUT")" = 0 ]; grep -q '^不跳過：.' <<< "$OUT"; [ -z "${1:-}" ] || grep -qF "$1" <<< "$OUT"; }
calls() { grep -c . "$API/calls" || true; }

@test "master：同一個 tree 有整套通過的 push → 跳過，log 有那次 run 的連結" {
  list runs "$(run_json 101)"; jobs 101
  master; skips https://github.com/dkbo/dkbo-team/actions/runs/101
}
@test "master：手動執行（workflow_dispatch）那次也算；證據排在後面也找得到" {
  list runs "$(run_json 1 '.head_commit.tree_id = "0000"')" "$(run_json 2 '.event = "pull_request"')" "$(run_json 3)" "$(run_json 104 '.event = "workflow_dispatch"')"
  jobs 3 '.jobs[0].steps[2].conclusion = "skipped"'; jobs 104
  master; skips actions/runs/104
}
@test "master：0.23.0 那三次真的 run（還沒有記號）不算證據" {
  list runs "$(run_json 51942590391 '.head_branch = "master"')" "$(run_json 51938733517 '.event = "pull_request"')" "$(run_json 51938709846)"
  jobs 51942590391 'del(.jobs[].steps[2]?)'; jobs 51938709846 'del(.jobs[].steps[2]?)'
  master; full 記號
}
@test "master：run 本身不合格就不算（tree、事件、結果、進行中、別的 repo、別的 workflow）" {
  local f
  jobs 101
  for f in '.head_commit.tree_id = "0000"' '.event = "pull_request"' '.event = "schedule"' '.conclusion = "failure"' '.conclusion = "cancelled"' \
           '.status = "in_progress" | .conclusion = null' '.status = "in_progress"' '.head_repository.full_name = "evil/dkbo-team"' '.head_repository = null' '.path = ".github/workflows/other.yml"'; do
    echo "# $f"; list runs "$(run_json 101 "$f")"; master; full 找不到
  done
}
@test "master：八份沒有全部真的跑完整套就不算（少一份、記號 skipped、沒有記號、那份失敗、分片數不同）" {
  local f
  list runs "$(run_json 101)"
  for f in 'del(.jobs[1])' '.jobs[3].steps[2].conclusion = "skipped"' 'del(.jobs[2].steps[2])' '.jobs[0].conclusion = "failure"' \
           '.jobs[0].status = "in_progress"' '.jobs[0].steps = []' '.jobs[].name |= sub("/8"; "/4")' 'del(.jobs[7])' '.jobs = []'; do
    echo "# $f"; jobs 101 "$f"; master; full 記號
  done
}
@test "證據作廢：同一個 tree 有一樣新或更新的失敗 → 照跑，log 有那次失敗的連結（master 與 PR）" {
  local t
  list runs "$(run_json 101)"; list sha "$(run_json 101)"; jobs 101
  for t in 2026-12-26T11:05:31Z 2026-12-26T11:05:32Z 2026-12-27T00:00:00Z; do
    # 較舊的失敗排在前面，也要看到後面那筆；created_at 較舊、重跑後才紅的也算
    list failed "$(run_json 300 '.conclusion = "failure" | .run_started_at = "2026-12-26T09:00:00Z"')" \
      "$(run_json 301 '.conclusion = "failure" | .event = "workflow_dispatch" | .created_at = "2026-12-26T08:00:00Z" | .run_started_at = "'"$t"'"')"
    echo "# $t"; master; full actions/runs/301; pr; full actions/runs/301
  done
  # 失敗之後又有一次綠的：認新的那次，不認舊的
  list runs "$(run_json 101)" "$(run_json 102 '.run_started_at = "2026-12-28T00:00:00Z"')"; jobs 102
  master; skips actions/runs/102
}
@test "證據不作廢：較舊的失敗、別的 tree／事件／repo／workflow 的失敗 → 照樣跳過" {
  local f
  list runs "$(run_json 101)"; list sha "$(run_json 101)"; jobs 101
  list failed "$(run_json 300 '.conclusion = "failure" | .run_started_at = "2026-12-26T11:05:30Z"')"
  master; skips actions/runs/101; pr; skips actions/runs/101
  for f in '.head_commit.tree_id = "0000"' '.event = "pull_request"' '.head_repository.full_name = "evil/dkbo-team"' '.path = ".github/workflows/other.yml"'; do
    echo "# $f"; list failed "$(run_json 300 '.conclusion = "failure" | .run_started_at = "2026-12-27T00:00:00Z" | '"$f")"; master; skips actions/runs/101
  done
}
@test "失敗紀錄查詢壞掉、時間或欄位缺漏 → 照跑" {
  local b
  list runs "$(run_json 101)"; jobs 101
  for b in 'exit 1' 'exit 0' 'echo "<html>"; exit 0' 'echo "{}"; exit 0' 'echo "{\"workflow_runs\":[1]}"; exit 0'; do
    echo "# $b"; echo "$b" > "$API/failed.sh"; master; full 查詢失敗
  done
  rm "$API/failed.sh"
  for b in 'del(.run_started_at)' '.run_started_at = null' '.run_started_at = "昨天"' '.run_started_at = 1' 'del(.head_commit)' 'del(.event)' 'del(.path)'; do
    echo "# 失敗那筆: $b"; list failed "$(run_json 300 '.conclusion = "failure" | .run_started_at = "2026-12-26T09:00:00Z" | '"$b")"; master; full 查詢失敗
  done
  list failed; list runs "$(run_json 101 'del(.run_started_at)')"; master; full 查詢失敗
}
@test "失敗紀錄（push、workflow_dispatch）看不出是哪個 repo → 照跑" {
  local e b
  list runs "$(run_json 101)"; jobs 101
  for e in push workflow_dispatch; do
    for b in '.head_repository = null' 'del(.head_repository)' '.head_repository = {}' '.head_repository.full_name = null'; do
      echo "# $e: $b"; list failed "$(run_json 300 '.conclusion = "failure" | .run_started_at = "2026-12-27T00:00:00Z" | .event = "'"$e"'" | '"$b")"
      master; full 查詢失敗
    done
  done
}
@test "PR 的失敗紀錄 head_repository 是 null（fork 刪掉了）→ 不影響，照樣跳過" {
  list runs "$(run_json 101)"; jobs 101
  list failed "$(run_json 300 '.conclusion = "failure" | .run_started_at = "2026-12-27T00:00:00Z" | .event = "pull_request" | .head_repository = null')"
  master; skips actions/runs/101
}
@test "查詢失敗一律照跑、步驟不紅：非零、空輸出、非 JSON、欄位缺漏、jobs 查不到" {
  local b
  list runs "$(run_json 101)"; jobs 101
  for b in 'exit 1' 'exit 0' 'echo "<html>"; exit 0' 'echo "{}"; exit 0' 'echo "[]"; exit 0' 'echo null; exit 0' 'echo "{\"workflow_runs\":{}}"; exit 0' 'echo "{\"workflow_runs\":[1]}"; exit 0'; do
    echo "# runs: $b"; echo "$b" > "$API/runs.sh"; master; full 查詢失敗
  done
  rm "$API/runs.sh"
  for b in 'exit 1' 'exit 0' 'echo "<html>"; exit 0' 'echo "{}"; exit 0' 'echo "{\"jobs\":[1]}"; exit 0'; do
    echo "# jobs: $b"; echo "$b" > "$API/jobs-101.sh"; master; full 查詢失敗
  done
  rm "$API/jobs-101.sh"
  for b in 'del(.head_commit)' 'del(.event)' 'del(.conclusion)' 'del(.id)' 'del(.path)'; do
    echo "# run 缺欄位: $b"; list runs "$(run_json 101 "$b")"; master; full
  done
}
@test "gh、jq、timeout 任一個不存在、環境不齊：照跑、步驟不紅" {
  local miss c v
  list runs "$(run_json 101)"; jobs 101
  for miss in gh jq timeout; do
    mkdir "$T/no-$miss"
    for c in bash env git jq timeout cat; do [ "$c" = "$miss" ] || ln -s "$(command -v "$c")" "$T/no-$miss/$c"; done
    [ "$miss" = gh ] || ln -s "$T/bin/gh" "$T/no-$miss/gh"
    echo "# 沒有 $miss"; master PATH="$T/no-$miss"; full 查詢失敗
  done
  for v in SHARD= SHARD=2 SHARD=2/x GITHUB_REPOSITORY=; do echo "# $v"; master "$v"; full; done
}
@test "gh 睡住：逾時就照跑；最壞情況次數 × 秒數不超過 100" {
  local t0=$SECONDS s n
  echo 'exec sleep 60' > "$API/runs.sh"
  master CI_DEDUPE_TIMEOUT=1; full 查詢失敗
  [ $((SECONDS - t0)) -lt 15 ]
  s=$(sed -nE 's/^SECS=\$\{CI_DEDUPE_TIMEOUT:-([0-9]+)\}.*/\1/p' "$REPO_ROOT/tools/ci-dedupe")
  n=$(sed -nE 's/^MAX_CALLS=([0-9]+).*/\1/p' "$REPO_ROOT/tools/ci-dedupe")
  [ -n "$s" ]; [ -n "$n" ]; [ $((s * n)) -le 100 ]
  [ "$(grep -cE '(^|[^[:alnum:]_])gh api' "$REPO_ROOT/tools/ci-dedupe")" -eq 1 ]   # 呼叫 gh 的地方只有一處，包了 timeout
  grep -qE 'timeout .*"\$SECS" gh api' "$REPO_ROOT/tools/ci-dedupe"
}
@test "候選很多時，呼叫 gh 的次數不超過上限，超過就照跑" {
  local i n l=()
  n=$(sed -nE 's/^MAX_CALLS=([0-9]+).*/\1/p' "$REPO_ROOT/tools/ci-dedupe"); [ -n "$n" ]
  for i in 1 2 3 4 5 6 7 8 9; do l+=("$(run_json "$i")"); jobs "$i" 'del(.jobs[].steps[2]?)'; done
  list runs "${l[@]}" "$(run_json 10)"; jobs 10
  master; full; [ "$(calls)" -eq "$n" ]
  : > "$API/calls"; pr; full; [ "$(calls)" -eq "$n" ]
}

@test "PR：release 與 hotfix 的分支那次正在排隊或進行 → 跳過，log 有連結" {
  local s b
  for s in queued in_progress pending waiting requested; do
    list sha "$(run_json 201 ".status = \"$s\" | .conclusion = null")"; echo "# $s"; pr; skips actions/runs/201
  done
  for b in release/0.23.0 hotfix/x; do
    list sha "$(run_json 202 '.event = "workflow_dispatch" | .status = "queued" | .conclusion = null | .head_branch = "'"$b"'"')"
    pr GITHUB_HEAD_REF="$b"; skips actions/runs/202
  done
}
@test "PR：分支那次已經整套通過 → 跳過（release 與 hotfix）" {
  list sha "$(run_json 101)"; list runs "$(run_json 101)"; jobs 101
  pr; skips actions/runs/101
  list sha "$(run_json 101 '.head_branch = "hotfix/x"')"; list runs "$(run_json 101 '.head_branch = "hotfix/x"')"
  pr GITHUB_HEAD_REF=hotfix/x; skips actions/runs/101
}
@test "PR：分支那次失敗、取消、不存在、status 不認得，或正在跑的不是它 → 照跑" {
  local f
  list sha; pr; full
  for f in '.conclusion = "failure"' '.conclusion = "cancelled"' '.status = "action_required" | .conclusion = null' '.status = null | .conclusion = null' \
           '.status = "in_progress" | .event = "pull_request"' '.status = "in_progress" | .head_branch = "claude/x"' '.status = "in_progress" | .head_sha = "0000"' \
           '.status = "in_progress" | .head_repository.full_name = "evil/dkbo-team"' '.status = "in_progress" | .path = ".github/workflows/other.yml"'; do
    echo "# $f"; list sha "$(run_json 201 "$f")"; pr; full
  done
  echo 'exit 1' > "$API/sha.sh"; list runs "$(run_json 101)"; jobs 101; pr; full 查詢失敗
}
@test "PR：master 比分支新（合併結果的 tree 不同）、head sha 讀不到 → 照跑、不查詢" {
  list sha "$(run_json 201 '.status = "in_progress"')"
  pr HEAD_SHA=0123456789012345678901234567890123456789; full
  pr HEAD_SHA=; full; pr HEAD_SHA=HEAD; full
  echo x > b; git add b; git commit -qm newer; pr; full 不同
  [ "$(calls)" -eq 0 ]
}
@test "PR：fork 的同名分支、其他分支到 master、到 beta 或別處 → 照跑、不查詢" {
  list sha "$(run_json 201 '.status = "in_progress"')"; list runs "$(run_json 101)"; jobs 101
  pr HEAD_REPO=evil/dkbo-team; full; pr HEAD_REPO=; full
  pr GITHUB_HEAD_REF=claude/x; full; pr GITHUB_HEAD_REF=xrelease/1; full
  pr GITHUB_BASE_REF=beta; full; pr GITHUB_BASE_REF=release/0.23.0; full; pr GITHUB_BASE_REF=; full
  [ "$(calls)" -eq 0 ]
}
@test "release/*、hotfix/*、tag、開發分支、beta、手動執行 master：不查詢、不跳過" {
  local ref
  list runs "$(run_json 101)"; list sha "$(run_json 101)"; jobs 101
  for ref in refs/heads/release/0.23.0 refs/heads/hotfix/x refs/heads/beta refs/heads/claude/x; do
    ask push "$ref"; full; ask workflow_dispatch "$ref"; full
  done
  ask push refs/tags/v0.23.0; full; ask push refs/tags/master; full; ask workflow_dispatch refs/heads/master; full; ask schedule refs/heads/master; full
  [ "$(calls)" -eq 0 ]
}
@test "腳本認的 workflow、分片名稱、記號步驟與 ci.yml 逐字相同" {
  [ -n "$MARK" ]
  [ "$(grep -cxF "      - name: $MARK" "$REPO_ROOT/$CI")" -eq 1 ]
  [ "$(grep -cF "$MARK" "$REPO_ROOT/$CI")" -eq 1 ]
  grep -qxF '    name: bats (${{ matrix.shard }}/8)' "$REPO_ROOT/$CI"
  grep -qF '"bats (\($i)/\($n))"' "$REPO_ROOT/tools/ci-dedupe"
  [ -x "$REPO_ROOT/tools/ci-dedupe" ]
}
