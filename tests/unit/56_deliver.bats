load ../helpers
# PR 交付（DK_PR_BASE）：dk-ship sync／deliver／auto-deliver，與結案、開工的串接。
# remote 是本機 bare repo（有 main 與 beta），主樹停在工作分支 host/x；gh、curl 是假的（tests/stub/cli）。
# 本檔也會進公開倉，自己也要過私有字檢查：email 一律用 $AT 拼出來。
setup() {
  setup_project
  export FAKE_GITHUB="$PROJECT/.gh" FAKE_GH_AUTH=1 HOME="$PROJECT/.home"; mkdir -p "$FAKE_GITHUB" "$HOME"
  S="$DK_ROOT/.sessions"; URL=https://github.com/acme/shop.git; export FAKE_REMOTE="$PROJECT/.remote.git"; BARE="$FAKE_REMOTE"
  WORDS="做完就交付出去"; AT=@; I="$DK_ROOT/tasks/INDEX.md"; B="$DK_ROOT/tasks/BACKLOG.md"
  printf '%s\n' .gh/ .home/ .remote.git/ .herdr-calls.log .herdr-responses/ .account-state/ .xdg-state/ .worktrees/ .other/ .dkbo/.sessions/ .dkbo/settings.local.env > .git/info/exclude
  git init -q --bare "$BARE"; git config remote.origin.url "$URL"; git config "url.$BARE.insteadOf" "$URL"
  git config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
  echo 'DK_PR_BASE="beta"' >> "$DK_ROOT/settings.env"
  find "$DK_ROOT/tasks" -mindepth 1 -maxdepth 1 -type d -exec rm -r {} +
  printf '%s\n' '| 日期 | 名稱 | 型態 | 狀態 | 一句結論 |' '|---|---|---|---|---|' '| 2026-01-01 | 甲 | task | running | — |' '| 2026-01-02 | 乙 | task | done | merged abc |' > "$I"
  printf '%s\n' '| 日期 | 來源 | 描述 | 建議 |' '|---|---|---|---|' '| 2026-01-01 | x | 舊題 | y |' > "$B"
  echo v1 > app.txt; git add -A; git commit -q -m base
  git push -q origin main main:beta 2>/dev/null; git fetch -q; git remote set-head origin main
  git switch -q -c host/x --track origin/beta
}
teardown() {
  local p i
  for p in $(pgrep -f "$DK_ROOT/bin/dk-ship --" || true); do
    kill "$p" 2>/dev/null || true; i=0
    while [ "$i" -lt 30 ] && kill -0 "$p" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
  done
  teardown_project
}
commit() { echo "$1" >> "${2:-app.txt}"; git add -- "${2:-app.txt}"; git commit -q -m "$1"; }
rsha() { git --git-dir="$BARE" rev-parse -q --verify "refs/heads/$1"; }
other() { # 別台主機在 beta 上做一個 commit：stdin 是在那份 clone 裡跑的指令
  rm -rf .other; git clone -q -b beta "$BARE" .other 2>/dev/null
  ( cd .other && git config user.name o && git config user.email o && bash -e && git add -A && git commit -q -m "${1:-別台的}" && git push -q origin HEAD:beta 2>/dev/null )
}
is() { [ "$status" -eq "$1" ] || { echo "要 $1，得 $status：$output"; false; }; }
has() { local x; for x in "$@"; do [[ "$output" == *"$x"* ]] || { echo "缺「$x」：$output"; false; }; done; }
hasnt() { local x; for x in "$@"; do [[ "$output" != *"$x"* ]] || { echo "不該有「$x」：$output"; false; }; done; }
until_ok() { local i=0; while [ "$i" -lt 300 ]; do if "$@" >/dev/null 2>&1; then return 0; fi; sleep 0.1; i=$((i+1)); done; echo "until_ok 逾時：$*" >&2; cat "$S/ship.log" >&2 || true; dk-pending list >&2; return 1; }
RD() { echo "$S/ship/refs/refs%2Fheads%2Fhost%2Fx"; }
concl() { cat "$(RD)/conclusion" 2>/dev/null || true; }
ended() { [ -n "$(concl)" ]; }
is_concl() { [ "$(concl)" = "$1" ]; }
fast() { unset DK_NO_WATCH; export DK_SHIP_INTERVAL=0.2; }
runs() { # "<id>:<event>:<狀態>:<結論>"…
  printf '%s\n' "$@" | jq -Rn '[inputs | split(":") | {id: (.[0] | tonumber), name: "ci", event: .[1], status: .[2], conclusion: (if .[3] == "-" then null else .[3] end), html_url: "u"}]
    | {total_count: length, workflow_runs: .}' > "$FAKE_GITHUB/runs.1.json"
  for i in "$@"; do echo '{"total_count":1,"jobs":[{"id":11,"name":"bats","status":"completed","conclusion":"'"${i##*:}"'"}]}' > "$FAKE_GITHUB/jobs-${i%%:*}.1.json"; done
  echo '[{"path":".github","annotation_level":"failure","message":"第 3 條紅了"}]' > "$FAKE_GITHUB/ann-11.1.json"
}
green() { runs 1:push:completed:success 2:pull_request:completed:success; }
pr_ci() { mkdir -p .github/workflows; printf 'on:\n  push:\n  pull_request:\njobs: {}\n' > .github/workflows/ci.yml; git add .github; git commit -q -m ci; git push -q origin HEAD:beta 2>/dev/null; git fetch -q; }
npend() { dk-pending list | grep -c "$1" || true; }
unpushed() { refute rsha host/x; refute_grep '^pr create' "$FAKE_GITHUB/gh.log"; }
nmerge() { grep -c '^pr merge' "$FAKE_GITHUB/gh.log" || true; }

# --- AC1 設定 ---
@test "AC1: 夾具的 DK_PR_BASE 是空的、seed 是空的、本倉是 beta；空的時候 sync／deliver exit 2" {
  grep -q '^DK_PR_BASE=""' "$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"; grep -q '^DK_PR_BASE="beta"' "$REPO_ROOT/.dkbo/settings.env"
  grep -q '^DK_PR_BASE=""' "$DK_ROOT/settings.env"
  echo 'DK_PR_BASE=""' >> "$DK_ROOT/settings.env"
  run dk-ship sync; is 2; has DK_PR_BASE; run dk-ship deliver "$WORDS"; is 2; has DK_PR_BASE
}
@test "AC1: push 與 pr → exit 2 指到 deliver，什麼都沒推" {
  commit x; run dk-ship push "$WORDS"; is 2; has 'dk-ship deliver'; run dk-ship pr login "$WORDS"; is 2; has 'dk-ship deliver'; unpushed
}
@test "AC1: 主樹就在收件分支或主分支上 → deliver exit 2 印開工作分支的指令" {
  git switch -q -c beta origin/beta; run dk-ship deliver "$WORDS"; is 2; has 'git switch -c host/'
  git switch -q main; run dk-ship deliver "$WORDS"; is 2; has 'git switch -c host/'; run dk-ship sync; is 2
}
@test "AC1: 多 repo → sync／deliver exit 2 請清空 DK_PR_BASE；結案後不觸發" {
  setup_multirepo; local c
  for c in sync 'deliver 做完就交付出去'; do run dk-ship $c; is 2; has '多 repo' 'DK_PR_BASE'; done
  run dk-ship --after-close; is 0; [ -z "$output" ]
}
@test "AC1: DK_GH=off、DK_PUSH_MAIN=0 → deliver exit 2，sync 照用" {
  commit x; local l
  for l in 'DK_GH="off"' 'DK_PUSH_MAIN="0"'; do
    echo "$l" > "$DK_ROOT/settings.local.env"; run dk-ship deliver "$WORDS"; is 2; has "${l%%=*}"; run dk-ship sync; is 0
  done; unpushed
}

# --- AC2 拉回 ---
@test "AC2: 沒有本機 commit → 快轉；有 → 一般合併；已是最新 → 不動" {
  other <<< 'echo o > o.txt'; run dk-ship sync; is 0; [ "$(git rev-parse HEAD)" = "$(rsha beta)" ]
  local h; h=$(git rev-parse HEAD); run dk-ship sync; is 0; [ "$(git rev-parse HEAD)" = "$h" ]
  commit mine; other <<< 'echo p > p.txt'; run dk-ship sync; is 0
  [ "$(git rev-parse HEAD^2)" = "$(rsha beta)" ]; [ -f p.txt ]; [ -z "$(git status --porcelain)" ]; unpushed
}
@test "AC2: 衝突 → exit 3 列檔、工作分支與工作樹不變、沒有殘留的 merge" {
  commit mine; other <<< 'echo theirs >> app.txt'; local h; h=$(git rev-parse HEAD)
  run dk-ship sync; is 3; has app.txt; [ "$(git rev-parse HEAD)" = "$h" ]; [ ! -e .git/MERGE_HEAD ]; [ -z "$(git status --porcelain)" ]
}
@test "AC2: 主樹有會被覆蓋的未 commit 改動（已追蹤、未追蹤）→ exit 3 不動；不相干的不擋" {
  other <<< 'echo t >> app.txt; echo n > new.txt'; local h; h=$(git rev-parse HEAD)
  echo dirty >> app.txt; run dk-ship sync; is 3; has app.txt; [ "$(tail -1 app.txt)" = dirty ]
  git checkout -q app.txt; echo mine > new.txt; run dk-ship sync; is 3; has new.txt; [ "$(cat new.txt)" = mine ]; [ "$(git rev-parse HEAD)" = "$h" ]
  rm new.txt; echo z > z.txt; run dk-ship sync; is 0; [ "$(cat z.txt)" = z ]
}
@test "AC2: 進行中任務的未 commit 紀錄：不相干的原封不動；同檔先 commit 再合，遠端改成 done 而本機只加列 → 都在" {
  mkdir "$DK_ROOT/tasks/2026-02-02-run"; echo wip > "$DK_ROOT/tasks/2026-02-02-run/process.md"
  echo '| 2026-02-02 | 丙 | task | running | — |' >> "$I"; echo '| 2026-02-02 | 本機 | 新題 | y |' >> "$B"
  other <<< 'sed -i "s/甲 | task | running | —/甲 | task | done | merged fff/" .dkbo/tasks/INDEX.md; echo "| 2026-02-03 | 丁 | task | done | m |" >> .dkbo/tasks/INDEX.md; echo "| 2026-02-03 | 別台 | 別題 | y |" >> .dkbo/tasks/BACKLOG.md'
  run dk-ship sync; is 0
  grep -q '甲 | task | done | merged fff' "$I"; grep -q '丙 | task | running' "$I"; grep -q '丁 | task | done' "$I"; [ "$(grep -c 甲 "$I")" -eq 1 ]; [ "$(grep -c '^|---' "$I")" -eq 1 ]
  grep -q 新題 "$B"; grep -q 別題 "$B"; grep -q 舊題 "$B"; refute_grep '<<<<\|>>>>\|====' "$I" "$B"
  [ "$(cat "$DK_ROOT/tasks/2026-02-02-run/process.md")" = wip ]; [ "$(git status --porcelain -uall)" = '?? .dkbo/tasks/2026-02-02-run/process.md' ]
}
@test "AC2: INDEX 三方比較：兩邊都改過取本機、撞鍵兩列都留、一邊刪掉就刪" {
  sed -i '/乙/d; s/甲 | task | running | —/甲 | task | done | 本機的/' "$I"; echo '| 2026-03-01 | 同名 | chore | done | 本機 |' >> "$I"; git commit -qam i
  other <<< 'sed -i "s/甲 | task | running | —/甲 | task | done | 遠端的/" .dkbo/tasks/INDEX.md; echo "| 2026-03-01 | 同名 | chore | done | 遠端 |" >> .dkbo/tasks/INDEX.md'
  run dk-ship sync; is 0; grep -q 本機的 "$I"; refute_grep 遠端的 "$I"; refute_grep 乙 "$I"; [ "$(grep -c 同名 "$I")" -eq 2 ]
}
@test "AC2: BACKLOG 刪列：git 自己合得起來就照合；合不起來且有刪列 → 衝突 exit 3，不把刪掉的救回來" {
  for i in 1 2 3 4 5 6 7 8; do echo "| 2026-01-0$i | s | 題$i | y |" >> "$B"; done; git commit -qam b; git push -q origin HEAD:beta 2>/dev/null
  sed -i '/舊題/d' "$B"; git commit -qam del; other <<< 'echo "| 2026-02-01 | s | 尾 | y |" >> .dkbo/tasks/BACKLOG.md'
  run dk-ship sync; is 0; refute_grep 舊題 "$B"; grep -q 尾 "$B"
  sed -i '/尾/d' "$B"; git commit -qam del2; other <<< 'echo "| 2026-02-02 | s | 尾二 | y |" >> .dkbo/tasks/BACKLOG.md'
  run dk-ship sync; is 3; has BACKLOG.md; refute_grep 尾 "$B"; [ -z "$(git status --porcelain)" ]
}
@test "AC2: merge.lock 被佔用 → 等不到就 exit 1、主樹不動；fetch 失敗 → exit 1；員工 pane → exit 2；人自己的 merge 不碰" {
  other <<< 'echo o > o.txt'; local h; h=$(git rev-parse HEAD)
  exec 5>"$S/merge.lock"; flock 5; DK_MERGE_LOCK_WAIT=0 run dk-ship sync; is 1; exec 5>&-; [ "$(git rev-parse HEAD)" = "$h" ]
  DK_AGENT=x run dk-ship sync; is 2
  mv "$BARE" "$BARE.x"; run dk-ship sync; is 1; mv "$BARE.x" "$BARE"
  git rev-parse HEAD > .git/MERGE_HEAD; run dk-ship sync; is 3; [ -e .git/MERGE_HEAD ]; rm .git/MERGE_HEAD; [ "$(git rev-parse HEAD)" = "$h" ]
}
@test "AC2: 合併掛鉤留下的背景行程沒有繼承 merge.lock" {
  printf '#!/bin/sh\nsleep 2 >/dev/null 2>&1 3>&- &\n' > .git/hooks/post-merge; chmod +x .git/hooks/post-merge
  other <<< 'echo o > o.txt'; run dk-ship sync; is 0; exec 5>"$S/merge.lock"; flock -n 5; exec 5>&-
}

# --- AC3 交付 ---
@test "AC3: 沒有原話也沒有長期同意、壞原話、員工、沒登入 → exit 2 不推" {
  commit x; run dk-ship deliver; is 2; has auto-deliver; local w
  for w in '' 好 1A; do run dk-ship deliver "$w"; is 2; done
  DK_AGENT=x run dk-ship deliver "$WORDS"; is 2; FAKE_GH_AUTH='' run dk-ship deliver "$WORDS"; is 2; has 'gh auth login'
  run dk-ship deliver "$WORDS" --allow; is 2; run dk-ship deliver "$WORDS" 多的; is 2; unpushed
}
@test "AC3: 沒有新 commit → 印一句 exit 0，不推不開" { run dk-ship deliver "$WORDS"; is 0; has 沒有; unpushed; }
@test "AC3: 推工作分支、開 PR 進 beta；沒有 changes 慣例 → 內文只有任務名；再交付沿用同一個 PR 並更新" {
  sed -i 's/甲 | task | running/甲 | task | done/' "$I"; git add -A; commit x; local b; b=$(rsha beta)
  run dk-ship deliver "$WORDS"; is 0; has pull/7; [ "$(rsha host/x)" = "$(git rev-parse HEAD)" ]; [ "$(rsha beta)" = "$b" ]
  grep -q '^pr create .*--head host/x --base beta' "$FAKE_GITHUB/gh.log"; [ "$(cat "$FAKE_GITHUB/pr-title")" = 甲 ]
  grep -q '^- 甲$' "$FAKE_GITHUB/pr-body"; refute_grep 乙 "$FAKE_GITHUB/pr-body"; refute_grep "$WORDS" "$FAKE_GITHUB/pr-body"
  echo '| 2026-02-02 | 丙 | chore | done | m |' >> "$I"; commit y .dkbo/tasks/INDEX.md; run dk-ship deliver "$WORDS"; is 0; has 沿用
  [ "$(cat "$FAKE_GITHUB/pr-title")" = '甲等 2 項' ]; grep -q '^- 丙$' "$FAKE_GITHUB/pr-body"; [ "$(grep -c '^pr create' "$FAKE_GITHUB/gh.log")" -eq 1 ]
}
@test "AC3: 收件分支有 changes/README.md：動了程式沒附小檔 → exit 2；附了 → 內文帶小檔；只有紀錄不必附" {
  other <<< 'mkdir changes; echo r > changes/README.md'; dk-ship sync
  echo '| 2026-02-02 | 丙 | chore | done | m |' >> "$I"; commit 紀錄 .dkbo/tasks/INDEX.md; run dk-ship deliver "$WORDS"; is 0
  commit x; run dk-ship deliver "$WORDS"; is 2; has changes/; refute test "$(rsha host/x)" = "$(git rev-parse HEAD)"
  commit '- feat(x): 新功能' changes/a.md; run dk-ship deliver "$WORDS"; is 0; grep -q '新功能' "$FAKE_GITHUB/pr-body"; grep -q '^- 丙$' "$FAKE_GITHUB/pr-body"
}
@test "AC3: 同名遠端分支有本機沒有的 commit → exit 3；推送被拒、開 PR 失敗 → exit 1、沒有監看" {
  commit x; git push -q origin HEAD:host/x 2>/dev/null; git -c user.name=t commit -q --amend -m 改寫; local r; r=$(rsha host/x)
  run dk-ship deliver "$WORDS"; is 3; [ "$(rsha host/x)" = "$r" ]
  git --git-dir="$BARE" update-ref -d refs/heads/host/x; : > "$FAKE_GITHUB/create.fail"; run dk-ship deliver "$WORDS"; is 1; [ ! -e "$(RD)/pid" ]
  rm "$FAKE_GITHUB/create.fail"; commit y; printf '#!/bin/sh\nexit 1\n' > "$BARE/hooks/pre-receive"; chmod +x "$BARE/hooks/pre-receive"
  run dk-ship deliver "$WORDS"; is 1; [ ! -e "$(RD)/pid" ]; refute_grep -E '^[^#]*push .*(--force|-f |--no-verify|[ "]\+)' "$DK_ROOT/bin/dk-ship"
}

# --- AC4 監看 ---
deliver() { dk-ship deliver "$WORDS" --max-min "${1:-1}" >/dev/null; }
@test "AC4: 綠 → --merge --match-head-commit 合併、拉回、通知一則已交付；狀態列得出來；再跑一次沒有東西可交付" {
  pr_ci; fast; green; commit x; local h; h=$(git rev-parse HEAD); deliver; until_ok is_concl delivered
  grep -q "^pr merge 7 .*--merge --match-head-commit $h" "$FAKE_GITHUB/gh.log"; refute_grep -E '^pr merge.*--(squash|rebase|admin|auto|delete-branch)' "$FAKE_GITHUB/gh.log"
  [ "$(git rev-parse HEAD)" = "$(rsha beta)" ]; [ "$(git rev-parse HEAD^2)" = "$h" ]; [ "$(rsha host/x)" = "$h" ]; [ -z "$(git status --porcelain)" ]
  [ "$(grep -c '^notification show dkbo: 已交付' "$HERDR_STUB_LOG")" -eq 1 ]; [ "$(npend .)" -eq 1 ]; dk-pending list | grep -q 沒有待決事項
  run dk-ship; is 0; has 'host/x PR #7' 已交付; run dk-ship deliver "$WORDS"; is 0; has 沒有; [ "$(nmerge)" -eq 1 ]
}
@test "AC4: 只有 push 觸發的 run 綠 → 不合併，逾時建待決；收件分支沒有 pull_request workflow → 免這一條" {
  pr_ci; fast; runs 1:push:completed:success; commit x; deliver 0.02; until_ok ended; [ "$(nmerge)" -eq 0 ]; [ "$(npend 'PR #7.*pull_request')" -eq 1 ]
  git rm -q -r .github; git commit -q -m noci; git push -q origin HEAD:beta 2>/dev/null; commit y; deliver; until_ok is_concl delivered
}
@test "AC4: pull_request_target、if 條件裡的字樣不算 pull_request 觸發" {
  mkdir -p .github/workflows; printf 'on: [push, pull_request_target]\njobs:\n  a:\n    if: github.event_name == "pull_request"\n' > .github/workflows/a.yml; git add .github; git commit -qm c; git push -q origin HEAD:beta 2>/dev/null
  fast; runs 1:push:completed:success; commit x; deliver; until_ok is_concl delivered
}
@test "AC4: 紅 → 不合併、既有的 CI 紅待決項一條；重跑不重複建" {
  pr_ci; fast; runs 1:push:completed:success 2:pull_request:completed:failure; commit x; deliver; until_ok is_concl red
  [ "$(nmerge)" -eq 0 ]; [ "$(npend "\[-\] CI 紅：$(git rev-parse HEAD | cut -c1-7) ")" -eq 1 ]
  rm "$(RD)/conclusion"; deliver; until_ok is_concl red; [ "$(npend 'CI 紅')" -eq 1 ]
}
blocked() { # live.jq 說明字樣
  echo "$1" > "$FAKE_GITHUB/live.jq"; deliver "${3:-1}"; until_ok is_concl blocked; [ "$(nmerge)" -eq 0 ]; [ "$(npend "交付停下.*$2")" -eq 1 ] || { dk-pending list; false; }
}
@test "AC4: 要求修改、未解決留言、不能合併、需要審查、PR 被關 → 各建一條待決項不合併" {
  fast; green; commit x; local p='.data.repository.pullRequest'
  blocked "$p.reviews.nodes = [{author: {login: \"b\"}, state: \"CHANGES_REQUESTED\", commit: {oid: \"1\"}}]" 要求修改
  blocked "$p.reviewThreads.nodes = [{isResolved: false, comments: {nodes: []}}]" 未解決留言
  blocked "$p.mergeable = \"CONFLICTING\"" 不能合併; blocked "$p.reviewDecision = \"REVIEW_REQUIRED\"" 審查; blocked "$p.state = \"CLOSED\"" CLOSED
}
@test "AC4: mergeable UNKNOWN 就重查，變成可合併才合；一直 UNKNOWN → 逾時待決" {
  fast; green; commit x; echo UNKNOWN > "$FAKE_GITHUB/mergeable"; deliver; until_ok grep -q 'UNKNOWN' "$S/ship.log"; [ "$(npend 交付停下)" -eq 0 ]; [ "$(nmerge)" -eq 0 ]
  echo MERGEABLE > "$FAKE_GITHUB/mergeable"; until_ok is_concl delivered
  echo UNKNOWN > "$FAKE_GITHUB/mergeable"; commit y; deliver 0.02; until_ok is_concl blocked; [ "$(npend 逾時)" -eq 1 ]
}
@test "AC4: 查不到 PR 逾時、合併失敗、只進了 merge queue → 待決項，不說已交付" {
  fast; green; commit x; : > "$FAKE_GITHUB/pr.1.fail"; deliver 0.02; until_ok is_concl blocked; [ "$(npend 查不到)" -eq 1 ]; rm "$FAKE_GITHUB/pr.1.fail"
  : > "$FAKE_GITHUB/merge.fail"; deliver; until_ok is_concl blocked; [ "$(npend 'not mergeable')" -eq 1 ]; rm "$FAKE_GITHUB/merge.fail"
  : > "$FAKE_GITHUB/merge.queued"; deliver; until_ok is_concl blocked; [ "$(npend 'merge queue')" -eq 1 ]; refute_grep 已交付 "$HERDR_STUB_LOG"
}
@test "AC4: 監看期間又交付 → 舊監看結束、以最新的為準；PR 已在 GitHub 上合併 → 只補拉回" {
  fast; runs 1:push:in_progress:-; commit x; deliver; local a; a=$(cat "$(RD)/pid"); commit y; deliver
  until_ok refute kill -0 "$a"; [ "$(cat "$(RD)/sha")" = "$(git rev-parse HEAD)" ]; [ -z "$(concl)" ]
  gh pr merge 7 --match-head-commit "$(git rev-parse HEAD)"; run dk-ship deliver "$WORDS"; is 0; [ "$(git rev-parse HEAD)" = "$(rsha beta)" ]; is_concl delivered; [ "$(nmerge)" -eq 1 ]
}
@test "AC4: 用長期同意交付的，監看期間撤掉同意或改了 DK_PR_BASE → 不合併" {
  fast; dk-ship auto-deliver on "$WORDS"; runs 1:push:in_progress:-; commit x; dk-ship deliver; dk-ship auto-deliver off; green; rm -f "$FAKE_GITHUB/runs.count"
  until_ok is_concl blocked; [ "$(nmerge)" -eq 0 ]; [ "$(npend 長期同意)" -eq 1 ]
}

# --- AC5 私有字 ---
priv() { echo 'DK_PRIVATE_WORDS="SecretCo 小明公司"' > "$DK_ROOT/settings.local.env"; }
stopped() { run dk-ship deliver "$WORDS"; is 2; has "$@"; unpushed; }
@test "AC5: DK_PRIVATE_WORDS 只認本機檔；寫在 settings.env 忽略並警告；沒設就提醒一行" {
  echo 'DK_PRIVATE_WORDS="v1x"' >> "$DK_ROOT/settings.env"; commit v1x; run dk-ship deliver "$WORDS"; is 0; has settings.local.env '沒有設私有字，只查 email 與路徑'
  run dk-ship auto-deliver on "$WORDS"; is 0; has 沒有設私有字; priv; run dk-ship auto-deliver on "$WORDS"; hasnt 沒有設私有字
}
@test "AC5: 逐 commit：之後刪掉的內容也擋，印 commit、檔、行號；舊內容不查" {
  priv; echo 'secretco 舊的' > old.txt; git add old.txt; git commit -q -m o; git push -q origin HEAD:beta 2>/dev/null
  printf 'a\nb\nfor SECRETCO here\n' > n.txt; commit x n.txt; local c; c=$(git rev-parse --short HEAD); git rm -q n.txt; git commit -q -m rm; commit 尾 old.txt
  stopped "$c" n.txt:3 'git merge --squash' 'origin/beta' '--allow'; hasnt old.txt 'for SECRETCO here'
}
@test "AC5: commit 訊息、檔名（新增與改名）、分支名、email" {
  priv; commit '給小明公司的'; stopped "$(git rev-parse --short HEAD)" 訊息; git reset -q --hard origin/beta
  commit x secretco.txt; stopped secretco.txt 檔名; git reset -q --hard origin/beta
  git mv app.txt SecretCo.md; git commit -q -m mv; stopped SecretCo.md 檔名; git reset -q --hard origin/beta
  commit "找 a.b${AT}corp.io"; stopped email; git reset -q --hard origin/beta
  git branch -q -m host/secretco; commit z; run dk-ship deliver "$WORDS"; is 2; has 分支名 'git branch -m'; refute rsha host/secretco
}
@test "AC5: merge commit 裡對所有父 commit 都是新的內容要擋；合併進來的公開內容不擋" {
  priv; commit mine m.txt; other <<< "echo 'x${AT}corp.io' > pub.txt"; git fetch -q; git merge -q --no-commit --no-ff origin/beta; echo secretco > evil.txt; git add evil.txt; git commit -q -m mg
  stopped "$(git rev-parse --short HEAD)" evil.txt:1; hasnt pub.txt
}
@test "AC5: 不算 email 的都放行" {
  printf '%s\n' "git${AT}github.com:a/b.git ssh://git${AT}host.io:22/x 1+me${AT}users.noreply.github.com a${AT}example.com b${AT}x.example.org c${AT}d.invalid e${AT}f.test icon${AT}2x.png pkg${AT}1.2.3" > ok.txt; git add ok.txt
  git commit -q -m "$(printf 'ok\n\nCo-Authored-By: X <noreply%scorp.com>' "$AT")"; run dk-ship deliver "$WORDS"; is 0
}
@test "AC5: 二進位與 -diff 屬性的檔也查私有字" {
  priv; echo '*.lock -diff' > .gitattributes; echo SecretCo > a.lock; printf '\0\0secretco\0' > b.bin; git add -A; git commit -q -m b; stopped a.lock b.bin
}
@test "AC5: 家目錄與專案根只查最終差異；未結案任務的資料夾跳過，結案的不跳" {
  commit "見 $HOME/x" p.txt; sed -i 's#見.*#見 ~/x#' p.txt; git commit -qam clean
  local t="$DK_ROOT/tasks/2026-02-02-a"; mkdir "$t"; : > "$t/.panes"; echo "wt $PROJECT/.wt" > "$t/process.md"; echo "${PROJECT}y 不算" > q.txt; git add -A; git commit -q -m rec
  run dk-ship deliver "$WORDS"; is 0; rm "$t/.panes"; git commit -qam r2; run dk-ship deliver "$WORDS"; is 2; has 'tasks/2026-02-02-a/process.md:1' 路徑
}
@test "AC5: PR 標題與內文：指出哪一處、改哪個檔" {
  priv; other <<< 'mkdir changes; echo r > changes/README.md; echo "- feat: SecretCo" > changes/a.md; echo "| 2026-02-02 | 給 SecretCo | task | running | — |" >> .dkbo/tasks/INDEX.md'; dk-ship sync
  commit '- fix: b' changes/a.md; stopped PR 內文 changes/a.md:1; git reset -q --hard origin/beta
  sed -i 's/ running / done /' "$I"; git commit -qam d; stopped 標題 INDEX.md
}
@test "AC5: --allow 只放行列出的 commit、存檔後自動交付沿用；認不得的 sha、只有長期同意時 → exit 2" {
  priv; other <<< 'mkdir changes; echo r > changes/README.md'; dk-ship sync; commit '- feat: SecretCo' changes/a.md; local c; c=$(git rev-parse --short HEAD)
  dk-ship auto-deliver on "$WORDS"; run dk-ship deliver --allow "$c"; is 2; unpushed
  run dk-ship deliver "$WORDS" --allow deadbeef; is 2; run dk-ship deliver "$WORDS" --allow "$(git rev-parse --short origin/beta)"; is 2
  run dk-ship deliver "這是產品名可以公開" --allow "$c"; is 0; grep -rq "$(git rev-parse "$c")" "$S/ship"; grep -rq 這是產品名可以公開 "$S/ship"
  commit y; run dk-ship deliver; is 0
  commit 'secretco 另一處' other.txt; run dk-ship deliver; is 2; has other.txt; hasnt "$c"
}

# --- AC6 長期同意 ---
@test "AC6: on／off／狀態；原話檢查；員工不能開；DK_PR_BASE 改了就失效" {
  run dk-ship auto-deliver; is 0; has 沒有; local w; for w in '' 好 1A; do run dk-ship auto-deliver on "$w"; is 2; done
  run dk-ship auto-deliver on; is 2; DK_AGENT=x run dk-ship auto-deliver on "$WORDS"; is 2
  run dk-ship auto-deliver on "$WORDS"; is 0; has beta '不含'; run dk-ship auto-deliver; has "$WORDS" beta; [ -z "$(git status --porcelain)" ]
  commit x; run dk-ship deliver; is 0
  echo 'DK_PR_BASE="main"' >> "$DK_ROOT/settings.env"; run dk-ship auto-deliver; has 失效; run dk-ship deliver; is 2
  echo 'DK_PR_BASE="beta"' >> "$DK_ROOT/settings.env"; run dk-ship auto-deliver off; is 0; run dk-ship deliver; is 2
}

# --- AC7、AC8、AC11 串接 ---
task() { # 短名 顯示名 — 可以 --auto 結案的任務
  WORKTREE_PATH="$PROJECT/.worktrees/$1"; git branch -f main HEAD
  TD=$(fixture_task "$1" "$2"); echo "| $(date +%F) | $2 | task | running | — |" >> "$I"
  echo "$1" > "$WORKTREE_PATH/$1.txt"; git -C "$WORKTREE_PATH" add .; git -C "$WORKTREE_PATH" commit -q -m "$1"
  local c; c=$(git -C "$WORKTREE_PATH" rev-parse --short HEAD)
  printf '%s\n' '2026-01-01T00:00 wave-open 1 base abc members backend(M)' '2026-01-01T00:01 wave-close 1 tests ok (true)' "2026-01-01T00:01 commit $c wave 1" \
    '2026-01-01T00:02 review 1 verdict a: ok' '2026-01-01T00:02 review task skipped: 單波' > "$TD/process.md"
  printf '# %s 結案\n結果：merged\n## 完成\n- x\n' "$2" > "$TD/report.md"; echo 'DK_FINISH="merge"' >> "$TD/.task.env"
}
settled() { refute pgrep -f "$DK_ROOT/bin/dk-ship --deliver-auto"; }
@test "AC7: DK_PR_BASE 空 → 結案輸出不多一行；沒有長期同意 → 多印還沒交付；放棄的不觸發" {
  task a 任務甲; echo 'DK_PR_BASE=""' >> "$DK_ROOT/settings.env"; run dk-task-close --auto; is 0; hasnt 交付
  echo 'DK_PR_BASE="beta"' >> "$DK_ROOT/settings.env"; task b 任務乙; run dk-task-close; is 0; has '還沒交付：dk-ship deliver "<原話>"'
  dk-ship auto-deliver on "$WORDS"; task c 任務丙; run dk-task-close --abandon 不做; is 0; hasnt 交付; settled; unpushed
}
@test "AC7: 交付做不成 → 結案照樣 exit 0，待決項寫明原因與要做什麼；同一個原因不重複建" {
  dk-ship auto-deliver on "$WORDS"; export FAKE_GH_AUTH=''; task a 任務甲; run dk-task-close; is 0; has merged 已在背景交付
  until_ok settled; [ "$(npend '交付停下.*gh auth login')" -eq 1 ]; task b 任務乙; dk-task-close; until_ok settled; [ "$(npend 交付停下)" -eq 1 ]
  export FAKE_GH_AUTH=1; priv; commit secretco; dk-ship --after-close; until_ok settled; [ "$(npend 交付停下)" -eq 2 ]; [ "$(npend 私有字)" -ge 1 ]; unpushed
}
@test "AC7: 程式雜務合併後也交付；不是程式雜務的不觸發" {
  dk-ship auto-deliver on "$WORDS"; dk-chore frontend "寫字" >/dev/null; mkdir -p "$DK_ROOT/tasks/_chores"; echo "2026-01-01T00:00 chore-frontend-1 -> wB:p1 [DONE] 好" >> "$DK_ROOT/tasks/_chores/messages.log"
  run dk-chore-close chore-frontend-1; is 0; hasnt 交付
  dk-chore frontend "fix it" --code >/dev/null; echo c > .worktrees/chore-fix-it/c.txt; git -C .worktrees/chore-fix-it add .; git -C .worktrees/chore-fix-it commit -q -m c
  echo "2026-01-01T00:00 chore-frontend-1 -> wB:p1 [DONE] 好了，見 $PROJECT/x" >> "$DK_ROOT/tasks/_chores/messages.log"
  run dk-chore-close chore-frontend-1; is 0; has merged 已在背景交付; until_ok rsha host/x; until_ok settled; git --git-dir="$BARE" show host/x:.dkbo/tasks/INDEX.md | grep 'fix it' > row; grep -q done row; dk-pending list | grep -q 沒有待決事項
}
@test "AC7: 兩個同時交付 → 排隊，最後推上去的是最新的、只有一個 PR" {
  dk-ship auto-deliver on "$WORDS"; commit x; dk-ship --after-close; commit y; dk-ship --after-close; until_ok settled
  [ "$(rsha host/x)" = "$(git rev-parse HEAD)" ]; [ "$(grep -c '^pr create' "$FAKE_GITHUB/gh.log")" -eq 1 ]; dk-pending list | grep -q 沒有待決事項
}
@test "AC8: dk-leader --run 先拉再切 worktree；拉不到只警告照走；鎖最多等 30 秒" {
  other <<< 'echo o > o.txt'; mk() { dk-task-new "$1" "$2" >/dev/null; dk-process "brief-review skipped: 測試"; dk-task-new "$1" --gate1 >/dev/null; }
  mk login 登入; run dk-leader login --run; is 0; [ -f .worktrees/login/o.txt ]; grep -q '30' "$DK_ROOT/bin/dk-leader"
  other <<< 'echo p > p.txt'; mk pay 金流; exec 5>"$S/merge.lock"; flock 5; DK_MERGE_LOCK_WAIT=0 HERDR_PANE_ID=wB:p1 run dk-leader pay --run; exec 5>&-; is 0; has 警告; [ -d .worktrees/pay ]; [ ! -e .worktrees/pay/p.txt ]
}
@test "AC11: 端到端：結案 → 背景開 PR → 綠 → 合併 → 拉回與 beta 相同、主樹乾淨；下一輪紅 → 沒合併、有待決項" {
  pr_ci; fast; green; dk-ship auto-deliver on "$WORDS"; task a 任務甲; run dk-task-close --auto; is 0; has merged "已在背景交付"
  until_ok is_concl delivered; [ "$(git rev-parse HEAD)" = "$(rsha beta)" ]; [ -z "$(git status --porcelain)" ] || { git status; false; }
  git --git-dir="$BARE" show beta:a.txt; git --git-dir="$BARE" show beta:.dkbo/tasks/INDEX.md > idx; grep -q '任務甲 | task | done' idx; rm idx; [ "$(cat "$FAKE_GITHUB/pr-title")" = 任務甲 ]
  local b; b=$(rsha beta); runs 1:push:completed:success 2:pull_request:completed:failure; task b 任務乙; dk-task-close --auto; until_ok is_concl red
  [ "$(rsha beta)" = "$b" ]; [ "$(npend 'CI 紅')" -eq 1 ]; [ "$(cat "$FAKE_GITHUB/pr-title")" = 任務乙 ]
}
@test "AC11: beta 上別人已加 INDEX 與 BACKLOG 各一列 → 交付後兩邊都在" {
  fast; green; dk-ship auto-deliver on "$WORDS"; task a 任務甲; echo '| 2026-02-02 | 本機 | 新題 | y |' >> "$B"; git commit -q -m b -- "$B"
  other <<< 'echo "| 2026-02-03 | 別人 | task | done | m |" >> .dkbo/tasks/INDEX.md; echo "| 2026-02-03 | 別台 | 別題 | y |" >> .dkbo/tasks/BACKLOG.md'
  run dk-task-close --auto; is 0; until_ok is_concl delivered; git --git-dir="$BARE" show beta:.dkbo/tasks/INDEX.md > i.txt; git --git-dir="$BARE" show beta:.dkbo/tasks/BACKLOG.md > b.txt
  grep -q '別人 | task | done' i.txt; grep -q '任務甲 | task | done' i.txt; grep -q 新題 b.txt; grep -q 別題 b.txt
}
@test "AC5: A 被退回等人（紀錄帶著路徑也 commit 了）、B 結案 → B 照樣交付" {
  dk-ship auto-deliver on "$WORDS"; task a 任務甲; local a="$TD"; echo "見 $PROJECT/x" >> "$a/process.md"; sed -i 's/verdict a: ok/verdict a: important 1/' "$a/process.md"
  run dk-task-close --auto; is 6; hasnt 交付; [ -f "$a/.panes" ]; git grep -qF "$PROJECT" HEAD -- .dkbo/tasks
  task b 任務乙; run dk-task-close --auto; is 0; has 已在背景交付; until_ok settled
  [ "$(rsha host/x)" = "$(git rev-parse HEAD)" ]; dk-pending list | grep -q 沒有待決事項; [ "$(cat "$FAKE_GITHUB/pr-title")" = 任務乙 ]
}
@test "AC5: 放行後 CI 紅，再來一次自動交付 → 不被同一個 commit 擋；別的 commit 照擋" {
  pr_ci; priv; fast; runs 1:push:completed:success 2:pull_request:completed:failure; commit 'SecretCo 誤判'; local c; c=$(git rev-parse --short HEAD)
  dk-ship deliver "這是產品名可以公開" --allow "$c"; until_ok is_concl red; dk-ship auto-deliver on "$WORDS"
  green; task b 任務乙; run dk-task-close --auto; is 0; until_ok is_concl delivered; [ "$(npend 私有字)" -eq 0 ]
  commit '又一個 SecretCo'; run dk-ship deliver "$WORDS"; is 2; has "$(git rev-parse --short HEAD)"; hasnt "$c"
}

# --- REST（DK_GH=api：雲端只有 gh api 能用）---
rest() { echo 'DK_GH="api"' > "$DK_ROOT/settings.local.env"; unset FAKE_GH_AUTH; }
no_graphql() { refute_grep '^auth status' "$FAKE_GITHUB/gh.log"; refute_grep '^pr list' "$FAKE_GITHUB/gh.log"; }
@test "REST: 開 PR、更新、CI 綠了用檢查過的 sha 合併並拉回，不看 gh auth status" {
  rest; pr_ci; fast; green; commit x; local h; h=$(git rev-parse HEAD); deliver; until_ok is_concl delivered
  grep -q '^api --method POST --hostname github.com repos/acme/shop/pulls --input' "$FAKE_GITHUB/gh.log"
  grep -q "^api --method PUT --hostname github.com repos/acme/shop/pulls/7/merge -f merge_method=merge -f sha=$h" "$FAKE_GITHUB/gh.log"
  [ "$(git rev-parse HEAD)" = "$(rsha beta)" ]; [ "$(git rev-parse HEAD^2)" = "$h" ]; no_graphql
}
@test "REST: 第二次交付沿用開著的 PR" {
  rest; commit x; run dk-ship deliver "$WORDS"; is 0; commit y; run dk-ship deliver "$WORDS"; is 0; has 沿用
  [ "$(grep -c '^api --method POST' "$FAKE_GITHUB/gh.log")" -eq 1 ]; no_graphql
}
@test "REST: 要求修改、行內留言、衝突、GitHub 擋著 → 待決項不合併；同一人後來核准就不算" {
  rest; fast; green; commit x; local p='.data.repository.pullRequest'
  blocked "$p.reviews.nodes = [{author: {login: \"b\"}, state: \"CHANGES_REQUESTED\"}]" 要求修改
  blocked "$p.mergeable = \"CONFLICTING\"" 不能合併; blocked "$p.mergeable = \"BLOCKED\"" 等審查 0.02
  echo '[{"id":1,"in_reply_to_id":null},{"id":2,"in_reply_to_id":1}]' > "$FAKE_GITHUB/rest-comments.json"; blocked . '1 則未解決留言'
  rm "$FAKE_GITHUB/rest-comments.json"
  echo "$p.reviews.nodes = [{author: {login: \"b\"}, state: \"CHANGES_REQUESTED\"}, {author: {login: \"b\"}, state: \"APPROVED\"}]" > "$FAKE_GITHUB/live.jq"; deliver; until_ok is_concl delivered; no_graphql
}
@test "REST: Claude Code 雲端沒寫 DK_GH 就是 api；本機檔寫了照本機檔" {
  local g='. "$DK_ROOT/lib/common.sh"; dk_settings; echo "$DK_GH"'
  [ "$(bash -c "$g")" = auto ]; [ "$(CLAUDE_CODE_REMOTE=true bash -c "$g")" = api ]
  echo 'DK_GH="off"' > "$DK_ROOT/settings.local.env"; [ "$(CLAUDE_CODE_REMOTE=true bash -c "$g")" = off ]
}
