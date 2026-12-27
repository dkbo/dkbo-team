# shellcheck shell=bash
# 45_ship.bats 與 45_ship_b.bats 共用的函式與 setup。
# dk-ship：推送主分支、等 CI、紅了進待決清單、修復需求檔。
# remote 是本機 bare repo：remote.origin.url 寫 github.com 的網址，靠 url.<bare>.insteadOf 轉到本機；
# CI 的回應由假 curl／假 gh 從 $FAKE_GITHUB 給（格式見 tests/stub/cli/curl）。監看是真的背景行程，間隔 0.2 秒。
setup() {
  setup_project
  export FAKE_GITHUB="$PROJECT/.gh"; mkdir -p "$FAKE_GITHUB"
  S="$DK_ROOT/.sessions"; URL=https://github.com/acme/shop.git; BARE="$PROJECT/.remote.git"
  WORDS="全部推上去吧"
  git init -q --bare "$BARE"
  git config remote.origin.url "$URL"
  git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
  git config "url.$BARE.insteadOf" "$URL"
  echo v1 > app.txt; mkdir -p .dkbo/tasks; git add app.txt .dkbo/tasks/INDEX.md .dkbo/decisions.md; git commit -q -m base
  git push -q -u origin main 2>/dev/null
  git remote set-head origin main
}
teardown() {
  local f p i
  for f in "$S"/ship/refs/*/pid; do
    [ -f "$f" ] || continue
    p=$(cat "$f"); [ -n "$p" ] || continue
    kill "$p" 2>/dev/null || true; i=0
    while [ "$i" -lt 30 ] && kill -0 "$p" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
  done
  teardown_project
}
commit() { echo "$1" >> app.txt; git add app.txt; git commit -q -m "$1"; }
remote_sha() { git --git-dir="$BARE" rev-parse "refs/heads/${1:-main}"; }
remote_advance() { # 別人先推了一個 commit
  git clone -q -b main "$BARE" "$PROJECT/.other" 2>/dev/null
  git -C "$PROJECT/.other" -c user.name=o -c user.email=o@o commit -q --allow-empty -m "${1:-別人的}"
  git -C "$PROJECT/.other" push -q origin HEAD:main 2>/dev/null
}
until_ok() { # CMD… — 最多等 20 秒
  local i=0
  while [ "$i" -lt 200 ]; do if "$@" >/dev/null 2>&1; then return 0; fi; sleep 0.1; i=$((i+1)); done
  echo "until_ok 逾時：$*" >&2; cat "$S/ship.log" >&2 || true; return 1
}
no_watcher() { refute compgen -G "$S/ship/refs/*/pid"; }

# --- AC2：等 CI --------------------------------------------------------------------
# 擺 GitHub 的回應。runs N "<id>:<名字>:<狀態>:<結論>"…（N＝第幾次問；結論寫 - 是 null；RUNS=<檔名前綴> 可分 sha）
runs() {
  local n="$1"; shift
  printf '%s\n' "$@" | jq -Rn '[inputs | select(. != "") | split(":") | {id: (.[0] | tonumber), name: .[1], status: .[2],
      conclusion: (if .[3] == "-" then null else .[3] end), html_url: "https://github.com/acme/shop/actions/runs/\(.[0])"}]
    | {total_count: length, workflow_runs: .}' > "$FAKE_GITHUB/${RUNS:-runs}.$n.json"
}
jobs() { # RUN_ID "<id>:<名字>:<結論>"…
  local r="$1"; shift
  printf '%s\n' "$@" | jq -Rn '[inputs | split(":") | {id: (.[0] | tonumber), name: .[1], status: "completed", conclusion: .[2],
      html_url: "https://github.com/acme/shop/job/\(.[0])"}] | {total_count: length, jobs: .}' > "$FAKE_GITHUB/jobs-$r.1.json"
}
anns() { # JOB_ID "<level>|<訊息>"…
  local j="$1"; shift
  printf '%s\n' "$@" | jq -Rn '[inputs | split("|") | {path: ".github", start_line: 1, annotation_level: .[0], title: "", message: .[1]}]' \
    > "$FAKE_GITHUB/ann-$j.1.json"
}
green() { runs 1 1:ci:completed:success; jobs 1 11:bats:success; }
red() { runs 1 1:ci:completed:failure; jobs 1 11:bats:failure 12:lint:success; anns 11 'failure|第 3 條紅了'; }
asked() { grep -c -- "$1" "$FAKE_GITHUB/requests.log" || true; }
again() { rm -f "${FAKE_GITHUB:?}"/*.count; }   # 回應序列從頭來

# --- AC3：背景監看 -----------------------------------------------------------------
pend() { dk-pending list; }
npend() { pend | grep -c 'CI 紅' || true; }
nnote() { grep -c "^notification show $1" "$HERDR_STUB_LOG" || true; }
key() { echo "refs%2Fheads%2F${1//\//%2F}"; }
wpid() { cat "$S/ship/refs/$(key "${1:-main}")/pid" 2>/dev/null; }
concl() { cat "$S/ship/refs/$(key "${1:-main}")/conclusion" 2>/dev/null || true; }
gone() { refute kill -0 "$1" 2>/dev/null; }
ended() { [ -n "$(concl "$1")" ] && gone "$(wpid "$1")"; }
watch_ref() { "$DK_ROOT/bin/dk-ship" --watch-ref "$@"; }   # 內部入口：<分支> <sha> <間隔> <分>
fast() { unset DK_NO_WATCH; export DK_SHIP_INTERVAL=0.2; }

# --- AC5：開 PR 與監看 --------------------------------------------------------------
# 任務 login（分支 dk/login，worktree 在 $WORKTREE_PATH）已結一波、report 寫好；PR 固定是 #7。
prtask() {
  export FAKE_GH_AUTH=1 FAKE_REMOTE="$BARE" DK_MSG_TRIES=1 DK_MSG_RETRY_SEC=0
  printf '#!/bin/sh\nexit 0\n' > "$DK_ROOT/bin/dk-watch"   # dk-msg 會叫醒守望；這裡不測它，免得多一隻常駐行程
  TD=$(fixture_task login 使用者登入)
  printf '%s\n' '2026-01-01T00:00 wave-open 1 repo main base abc' '2026-01-01T00:00 wave-open 1 base abc members backend(M)' \
    '2026-01-01T00:09 wave-close 1 tests ok (true) 1 agents closed' > "$TD/process.md"
  printf '%s\n' '# 使用者登入 結案' '結果：merged' '## 完成' '- 登入 API' '## 未完成 / 遺留' '- 別貼出去的遺留' '## 驗證' '- 測試全綠' '## 重要決策' '- 別貼出去的決策' > "$TD/report.md"
  tcommit 登入
}
tcommit() { echo "$1" >> "$WORKTREE_PATH/login.txt"; git -C "$WORKTREE_PATH" add login.txt; git -C "$WORKTREE_PATH" commit -q -m "$1"; H=$(git -C "$WORKTREE_PATH" rev-parse HEAD); }
OLD=1111111111111111111111111111111111111111
# prj N HEAD 決定(- 是 null)；REV='作者:狀態:sha' 與 THR='open|done:sha:內文' 都是一行一項、照時間序
prj() {
  jq -n --arg h "$2" --arg d "$3" --arg rev "${REV:-}" --arg thr "${THR:-}" '
    def rows: split("\n") | map(select(. != "") | split(":"));
    {data: {repository: {pullRequest: {number: 7, url: "https://github.com/acme/shop/pull/7", state: "OPEN", baseRefName: "main",
      headRefOid: $h, reviewDecision: (if $d == "-" then null else $d end), mergeCommit: null,
      reviews: {nodes: [$rev | rows[] | {author: {login: .[0]}, state: .[1], body: "", commit: {oid: .[2]}}]},
      reviewThreads: {pageInfo: {hasNextPage: false, endCursor: null}, nodes: [$thr | rows[] | {isResolved: (.[0] == "done"), path: "src/a.sh", line: 12, originalLine: 12,
        comments: {nodes: [{author: {login: "bob"}, body: .[2], originalCommit: {oid: .[1]}, pullRequestReview: {commit: {oid: .[1]}}}]}}]}}}}}' > "$FAKE_GITHUB/pr.$1.json"
}
nauth() { dk-pending list | grep -c '合併 PR #7' || true; }
told() { grep -c -- '-> leader-login \[DECISION\] PR #7' "$TD/messages.log" || true; }
told_once() { [ "$(told)" -eq 1 ]; }
no_pr() { refute git --git-dir="$BARE" rev-parse -q --verify refs/heads/dk/login; refute_grep '^pr create' "$FAKE_GITHUB/gh.log"; refute_grep ' ship pr' "$TD/process.md"; no_watcher; }
prwatch() { dk-ship pr login "$WORDS" --interval 0.2 --max-min "${1:-1}"; }
leak() { # 字樣 要指出的位置
  run dk-ship pr login "$WORDS"; [ "$status" -eq 2 ] || { echo "$status $output"; false; }
  [[ "$output" == *"$1"* ]] || { echo "$output"; false; }; no_pr
}
opened() { prtask; dk-ship pr login "$WORDS" >/dev/null; green; prj 1 "$H" "${1:--}"; }
not_merged() { refute_grep '^pr merge' "$FAKE_GITHUB/gh.log"; refute_grep 'pr-merged' "$TD/process.md"; }

# --- 多 repo（wsrepo AC9）-------------------------------------------------------------
# 主 repo 是 main（remote 同上），子 repo 依序是 api、shared，各有自己的本機 bare repo。
multi() {
  local n r b
  setup_multirepo
  for n in api shared; do
    r="$PROJECT-$n"; b="$PROJECT/.$n.git"
    git init -q --bare "$b"
    git -C "$r" config remote.origin.url "https://github.com/acme/$n.git"
    git -C "$r" config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
    git -C "$r" config "url.$b.insteadOf" "https://github.com/acme/$n.git"
    git -C "$r" push -q -u origin main 2>/dev/null; git -C "$r" remote set-head origin main
  done
}
rcommit() { echo "$2" >> "$PROJECT-$1/app.txt"; git -C "$PROJECT-$1" add app.txt; git -C "$PROJECT-$1" commit -q -m "$2"; } # REPO 訊息
rhead() { if [ "$1" = main ]; then git rev-parse HEAD; else git -C "$PROJECT-$1" rev-parse HEAD; fi; }
rremote() { if [ "$1" = main ]; then remote_sha; else git --git-dir="$PROJECT/.$1.git" rev-parse refs/heads/main; fi; }
s7() { rhead "$1" | cut -c1-7; }
pushed() { [ "$(rremote "$1")" = "$(rhead "$1")" ]; }
rrun() { RUNS="runs-$(s7 "$1")" runs 1 "$2:ci:completed:$3"; jobs "$2" "${2}1:$1-bats:$3"; [ "$3" = success ] || anns "${2}1" "failure|$1 壞了"; } # REPO RUN_ID 結論
