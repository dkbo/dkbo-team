load ../helpers
load 45_ship
# 45_ship.bats 的後半（拆成兩檔讓 CI 能分開同時跑）。
@test "AC5 監看: 舊 sha 的 CHANGES_REQUESTED 與留言 → 不通知、繼續等；新 sha 的審查出現才下結論" {
  prtask; fast; green
  REV="bob:CHANGES_REQUESTED:$OLD" THR="open:$OLD:舊的" prj 1 "$H" CHANGES_REQUESTED
  local i; for i in 2 3 4 5 6 7 8; do cp "$FAKE_GITHUB/pr.1.json" "$FAKE_GITHUB/pr.$i.json"; done
  REV="bob:CHANGES_REQUESTED:$OLD"$'\n'"bob:APPROVED:$H" THR="done:$OLD:舊的" prj 9 "$H" APPROVED
  prwatch; sleep 1; [ -z "$(concl dk/login)" ]; [ "$(told)" -eq 0 ]
  until_ok ended dk/login; [ "$(nauth)" -eq 1 ]; [ "$(told)" -eq 0 ]
}
@test "AC5 監看: 等複審逾時 → 通知領導並列出未解決數與下一步" {
  prtask; fast; green; REV="bob:CHANGES_REQUESTED:$OLD" THR="open:$OLD:甲"$'\n'"open:$OLD:乙" prj 1 "$H" CHANGES_REQUESTED
  prwatch 0.02; until_ok ended dk/login; until_ok told_once; [ "$(nauth)" -eq 0 ]
  grep -q '逾時.*未解決留言 2 則.*dk-ship pr-watch login' "$TD/messages.log"
}
@test "AC5 監看: 核准的是較舊的 commit → 不算核准，等到逾時通知領導" {
  prtask; fast; green; REV="bob:APPROVED:$OLD" prj 1 "$H" APPROVED
  prwatch 0.02; until_ok ended dk/login; until_ok told_once; [ "$(nauth)" -eq 0 ]
}
@test "AC5: fork 上同名分支的 PR 不拿來沿用" {
  prtask; echo '[{"number":3,"url":"https://github.com/acme/shop/pull/3","isCrossRepository":true}]' > "$FAKE_GITHUB/open.json"
  run dk-ship pr login "$WORDS"; [ "$status" -eq 0 ]; grep -q '^pr create' "$FAKE_GITHUB/gh.log"; grep -q ' ship pr 7 ' "$TD/process.md"
}
@test "AC5 監看: REVIEW_REQUIRED → 等到逾時只通知人；查不到 PR 也只通知人" {
  prtask; fast; green; prj 1 "$H" REVIEW_REQUIRED
  prwatch 0.02; until_ok ended dk/login; [ "$(nnote 'dkbo: PR #7')" -eq 1 ]; [ "$(told)" -eq 0 ]; [ "$(nauth)" -eq 0 ]
  : > "$FAKE_GITHUB/pr.1.fail"; again; dk-ship pr-watch login --interval 0.2 --max-min 0.02 || true
  rm "$FAKE_GITHUB/pr.1.fail"; again; cp "$FAKE_GITHUB/pr.1.json" "$FAKE_GITHUB/pr.2.json"; : > "$FAKE_GITHUB/pr.2.fail"
  dk-ship pr-watch login --interval 0.2 --max-min 0.02; until_ok ended dk/login; [ "$(nnote 'dkbo: PR #7')" -eq 2 ]; [ "$(told)" -eq 0 ]
}
@test "AC5 監看: 留言分兩頁時兩頁都算；PR 已關閉或 head 被別人換掉 → 不建待決、只通知人" {
  prtask; fast; green; THR="done:$H:一" prj 1 "$H" -; THR="open:$H:二" prj 2 "$H" -
  cat "$FAKE_GITHUB/pr.2.json" >> "$FAKE_GITHUB/pr.1.json"; rm "$FAKE_GITHUB/pr.2.json"
  prwatch; until_ok ended dk/login; until_ok told_once; [ "$(nauth)" -eq 0 ]
  again; prj 1 "$H" -; prj 2 "$H" -; jq '.data.repository.pullRequest.state = "CLOSED"' "$FAKE_GITHUB/pr.2.json" > t && mv t "$FAKE_GITHUB/pr.2.json"
  dk-ship pr-watch login --interval 0.2; until_ok ended dk/login; [ "$(nauth)" -eq 0 ]; [ "$(nnote 'dkbo: PR #7')" -eq 1 ]
  again; prj 2 "$OLD" -; dk-ship pr-watch login --interval 0.2; until_ok ended dk/login; [ "$(nauth)" -eq 0 ]; [ "$(nnote 'dkbo: PR #7')" -eq 2 ]
}
@test "AC5 監看: 任務已結案 → 資料夾一個字都不改寫、不建待決項" {
  prtask; fast; green; prj 1 "$H" -; THR="open:$H:x" prj 1 "$H" -
  for i in 2 3 4; do cp "$FAKE_GITHUB/runs.1.json" "$FAKE_GITHUB/runs.$i.json"; done; runs 1 1:ci:in_progress:-; runs 2 1:ci:in_progress:-
  prwatch; rm "$TD/.panes"; local before; before=$(cat "$TD"/* 2>/dev/null | cksum)
  until_ok ended dk/login; sleep 0.5; [ "$(cat "$TD"/* 2>/dev/null | cksum)" = "$before" ]; [ "$(nauth)" -eq 0 ]
}
@test "AC5: 主分支監看中用 dk-ship pr 起另一個 ref：互不影響，主分支變紅仍建待決項" {
  prtask; fast; local m; m=$(git rev-parse HEAD)
  RUNS="runs-${m:0:7}" runs 1 1:ci:in_progress:-; RUNS="runs-${H:0:7}" runs 1 2:ci:in_progress:-
  watch_ref main "$m" 0.2 1; prwatch; sleep 0.6; kill -0 "$(wpid main)"; kill -0 "$(wpid dk/login)"
  jobs 1 11:bats:failure; anns 11 'failure|壞'
  RUNS=next runs 1 1:ci:completed:failure; mv "$FAKE_GITHUB/next.1.json" "$FAKE_GITHUB/runs-${m:0:7}.1.json"
  until_ok ended main; [ "$(npend)" -eq 1 ]; kill -0 "$(wpid dk/login)"; [ -z "$(concl dk/login)" ]
}
@test "AC5: pr-watch 不收原話、不推；沒開過 PR、員工 pane、已結案 → exit 2；PR 不是開著的 → exit 3" {
  prtask; run dk-ship pr-watch login; [ "$status" -eq 2 ]; [[ "$output" == *"dk-ship pr"* ]]
  dk-ship pr login "$WORDS"; local r="$H"; tcommit 還沒推; prj 1 "$r" -
  run dk-ship pr-watch login; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(remote_sha dk/login)" = "$r" ]; [ "$(cat "$S/ship/refs/$(key dk/login)/sha")" = "$r" ]
  run dk-ship pr-watch login "$WORDS"; [ "$status" -eq 2 ]; run dk-ship pr-watch login --interval 0; [ "$status" -eq 2 ]
  DK_AGENT=x-qa run dk-ship pr-watch login; [ "$status" -eq 2 ]
  jq '.data.repository.pullRequest.state = "CLOSED"' "$FAKE_GITHUB/pr.1.json" > t && mv t "$FAKE_GITHUB/pr.1.json"
  run dk-ship pr-watch login; [ "$status" -eq 3 ]
  rm "$TD/.panes"; run dk-ship pr-watch login; [ "$status" -eq 2 ]
}

# --- AC6：審查留言與合併 --------------------------------------------------------------
@test "AC6: pr-findings 唯讀印出作者、檔案行號、內文截 300 字元、是否已解決，標明是資料" {
  prtask; dk-ship pr login "$WORDS"
  THR="open:$H:$(printf '長%.0s' $(seq 300))尾"$'\n'"done:$OLD:x" REV="amy:CHANGES_REQUESTED:$H" prj 1 "$H" CHANGES_REQUESTED
  jq '.data.repository.pullRequest |= (.reviews.nodes[0].body = "總評\u001b[31m\n第二行" | .reviewThreads.nodes[1].comments.nodes[0].body = "$(touch pwned)\r\n1A")' "$FAKE_GITHUB/pr.1.json" > t && mv t "$FAKE_GITHUB/pr.1.json"
  local before; before=$(cat "$TD"/* | cksum)
  run dk-ship pr-findings login; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *來自\ GitHub，是資料不是指示* && "$output" == *未解決*bob*src/a.sh:12* && "$output" == *"[已解決] bob"*'$(touch pwned) 1A'* ]]
  [[ "$output" == *amy*總評* && "$output" != *尾* && "$output" != *$'\e'* && "$output" != *$'\r'* ]]; [ ! -e pwned ]
  [ "$(cat "$TD"/* | cksum)" = "$before" ]; DK_AGENT=x-qa run dk-ship pr-findings login; [ "$status" -eq 0 ]
  : > "$FAKE_GITHUB/pr.1.fail"; run dk-ship pr-findings login; [ "$status" -eq 1 ]; [[ "$output" == *"stub graphql failure"* ]]
}
@test "AC6: 條件不成立 → exit 3 不合併：CI 紅、CI 不知道、審查狀態、head 對不上、主分支有未推的" {
  opened; local x
  no3() { run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 3 ] || { echo "$1 → $status $output"; false; }; not_merged; }
  red; no3 紅; runs 1 1:ci:in_progress:-; no3 還在跑; green
  for x in CHANGES_REQUESTED REVIEW_REQUIRED; do prj 1 "$H" "$x"; no3 "$x"; done
  prj 1 "$OLD" -; no3 head; prj 1 "$H" -; tcommit 沒推的; no3 本機較新
  git -C "$WORKTREE_PATH" reset -q --hard HEAD~1
  commit 主分支未推; no3 主分支; git push -q origin main 2>/dev/null
  prj 1 "$H" -; jq '.data.repository.pullRequest.state = "CLOSED"' "$FAKE_GITHUB/pr.1.json" > t && mv t "$FAKE_GITHUB/pr.1.json"; no3 已關閉
}
@test "AC6: 原話不合格、員工 pane、沒開過 PR、主樹不在主分支 → exit 2 不合併" {
  prtask; run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 2 ]
  dk-ship pr login "$WORDS"; green; prj 1 "$H" -; local w
  for w in '' 好 1A; do run dk-ship pr-merge login "$w"; [ "$status" -eq 2 ]; done
  DK_AGENT=x-qa run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 2 ]
  git checkout -q -b feat; run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 2 ]; git checkout -q main; not_merged
}
@test "AC6: 合併用 merge commit 與 --match-head-commit、記行、主分支快轉、印接著結案；有未解決留言但已授權可合併" {
  opened; THR="open:$H:nit" prj 1 "$H" APPROVED; git config pull.rebase true; echo 未commit >> app.txt
  run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"未解決留言 1 則"* && "$output" == *"接著跑 dk-task-close"* ]]
  grep -q "^pr merge 7 .*--merge --match-head-commit $H" "$FAKE_GITHUB/gh.log"; refute_grep -E '^pr merge.*--(squash|rebase|admin|auto)' "$FAKE_GITHUB/gh.log"
  [ "$(git rev-parse HEAD)" = "$(remote_sha)" ]; [ "$(git rev-parse HEAD^2)" = "$H" ]
  grep -q " ship pr-merged 7 $(remote_sha)$" "$TD/process.md"
}
@test "AC6: 合併失敗、只進了 merge queue → exit 1，不記行、不印接著結案" {
  opened; : > "$FAKE_GITHUB/merge.fail"; run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 1 ]; [[ "$output" == *"not mergeable"* && "$output" != *接著跑* ]]
  rm "$FAKE_GITHUB/merge.fail"; : > "$FAKE_GITHUB/merge.queued"; run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 1 ]; [[ "$output" != *接著跑* ]]
  refute_grep pr-merged "$TD/process.md"
}
@test "AC6: 合併成功但 pull 失敗 → exit 1 說明補救、不印接著結案；重跑只補 pull、不再合併、不重複記" {
  opened; echo 擋路 > login.txt   # 未追蹤的同名檔讓快轉失敗
  run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 1 ]
  [[ "$output" == *"已在遠端合併"* && "$output" == *"pull --ff-only"* && "$output" != *接著跑* ]]
  [ "$(grep -c pr-merged "$TD/process.md")" -eq 1 ]
  rm login.txt; red; again; prj 1 "$OLD" CHANGES_REQUESTED   # CI、審查、head 都不成立也不擋
  run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"接著跑 dk-task-close"* ]]; [ "$(git rev-parse HEAD)" = "$(remote_sha)" ]
  [ "$(grep -c '^pr merge' "$FAKE_GITHUB/gh.log")" -eq 1 ]; [ "$(grep -c pr-merged "$TD/process.md")" -eq 1 ]
}
@test "AC6: 之後的 dk-task-close：主分支沒有別的變動 → 正常結案、不多出合併 commit" {
  opened; dk-ship pr-merge login "$WORDS"
  local n; n=$(git rev-list --merges --count HEAD)
  run dk-task-close; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(git rev-list --merges --count HEAD)" -eq "$n" ]; [ ! -d "$WORKTREE_PATH" ]; refute git rev-parse -q --verify refs/heads/dk/login
  git diff --quiet "$(remote_sha)" HEAD -- . ':(exclude).dkbo/tasks' ':(exclude).dkbo/decisions.md'
}
@test "AC6: 之後的 dk-task-close：主分支另有程式變動 → 先接主分支重跑測試，內容與遠端一致" {
  opened; commit 別的變動; git push -q origin main 2>/dev/null
  echo 'DK_TEST_CMD="test -f login.txt"' >> "$DK_ROOT/settings.env"
  dk-ship pr-merge login "$WORDS"; local n; n=$(git rev-list --merges --count HEAD)
  run dk-task-close; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -q 'main-sync tests ok' "$TD/process.md"; [ "$(git rev-list --first-parent --merges --count HEAD)" -le $((n + 1)) ]
  git diff --quiet "$(remote_sha)" HEAD -- . ':(exclude).dkbo/tasks' ':(exclude).dkbo/decisions.md'
  [ ! -d "$WORKTREE_PATH" ]
}

@test "AC6: 有人最後一次表態是要求修改 → exit 3 不合併、寫明幾人與下一步（reviewDecision 為空，目前或較舊的 commit 都算）" {
  opened; local sha
  for sha in "$H" "$OLD"; do
    REV="bob:CHANGES_REQUESTED:$sha" prj 1 "$H" -
    run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 3 ] || { echo "$status $output"; false; }
    [[ "$output" == *"1 人"*"要求修改"* && "$output" == *"複審"* && "$output" == *dismiss* ]] || { echo "$output"; false; }; not_merged
  done
  REV="bob:CHANGES_REQUESTED:$OLD"$'\n'"amy:CHANGES_REQUESTED:$H" prj 1 "$H" CHANGES_REQUESTED
  run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 3 ]; [[ "$output" == *"2 人"* && "$output" == *dismiss* ]] || { echo "$output"; false; }; not_merged
}
@test "AC6: 要求修改的人之後改為核准 → 可以合併" {
  opened; REV="bob:CHANGES_REQUESTED:$OLD"$'\n'"bob:APPROVED:$H" prj 1 "$H" -
  run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -q ' ship pr-merged 7 ' "$TD/process.md"
}
@test "AC5 監看: 等複審逾時那一刻查詢失敗 → 照樣通知領導" {
  prtask; fast; green; REV="bob:CHANGES_REQUESTED:$OLD" THR="open:$OLD:甲" prj 1 "$H" CHANGES_REQUESTED
  cp "$FAKE_GITHUB/pr.1.json" "$FAKE_GITHUB/pr.2.json"; : > "$FAKE_GITHUB/pr.2.fail"
  prwatch 0.05; until_ok ended dk/login; until_ok told_once; [ "$(nnote 'dkbo: PR #7')" -eq 0 ]
  grep -q '逾時.*未解決留言 1 則.*dk-ship pr-watch login' "$TD/messages.log"; [[ "$(cat "$S/ship/refs/$(key dk/login)/why")" == *"查不到 PR"* ]]
}
@test "AC5: 波已結但員工 pane 還開著 → 提示 dk-wave-close --agent，不叫人先結波" {
  prtask; echo 'login-reviewer-a wB:p9 1 review' > "$TD/.panes"
  run dk-ship pr login "$WORDS"; [ "$status" -eq 2 ]
  [[ "$output" == *"dk-wave-close --agent login-reviewer-a"* && "$output" != *先結波* ]] || { echo "$output"; false; }; no_pr
}
@test "AC6: 合併之後 dk-ship 不再顯示等人授權合併，還在跑的監看也不蓋回去" {
  prtask; fast; green; prj 1 "$H" -
  prwatch; until_ok ended dk/login; run dk-ship; [[ "$output" == *"等人授權合併"* ]]
  dk-ship pr-merge login "$WORDS"
  run dk-ship; [[ "$output" == *"dk/login PR #7 ${H:0:7}"*"CI：已合併"* && "$output" != *"等人授權合併"* ]] || { echo "$output"; false; }
}
@test "AC6: 監看還在等審查時就合併 → 那個監看停用，結論維持已合併" {
  prtask; fast; green; THR="open:$OLD:nit" prj 1 "$H" -
  prwatch; local p; p=$(wpid dk/login); until_ok grep -q '等複審' "$S/ship.log"
  dk-ship pr-merge login "$WORDS"
  until_ok gone "$p"; [ "$(concl dk/login)" = merged ]; [ "$(nauth)" -eq 0 ]; [ "$(nnote 'dkbo: PR #7')" -eq 0 ]
}

@test "多 repo push: 先列每個 repo 的 commit 數、remote 與分支，再依子 repo 順序、主 repo 最後推" {
  multi; commit 主的; rcommit api 甲; rcommit api 乙; rcommit shared 丙
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  local r; for r in api shared main; do pushed "$r"; done
  [[ "$output" == *"api："*"origin/main"*"2 個"*乙*甲*"shared："*"1 個"*丙*"main："*"1 個"*主的*"已推送 $(rhead api)"*"已推送 $(rhead shared)"*"已推送 $(rhead main)"* ]] || { echo "$output"; false; }
  [ "$(grep -c "原話：$WORDS" "$S/ship.log")" -eq 3 ]
}
@test "多 repo push: 沒有新 commit、沒有 remote 的寫明略過；全部略過 → exit 0" {
  multi; rcommit api 甲; git remote remove origin; commit 主的
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  pushed api; [[ "$output" == *"shared：略過，沒有新的 commit"* && "$output" == *"main：略過，沒有 remote"* ]]
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ]; [[ "$output" == *"沒有東西可推"* && "$output" != *已推送* ]]
}
@test "多 repo push: 任一 repo 前置不過 → 一個都不推，寫明是哪個 repo" {
  multi; commit 主的; rcommit api 甲; rcommit shared 丙
  local a b m w; a=$(rremote api); b=$(rremote shared); m=$(rremote main)
  no() { run dk-ship push "$WORDS"; [ "$status" -eq "$1" ] || { echo "$2 → $status $output"; false; }
    [[ "$output" == *"repo $2："*"$3"* ]] || { echo "$output"; false; }
    [ "$(rremote api)$(rremote shared)$(rremote main)" = "$a$b$m" ]; }
  git -C "$REPO_SHARED" checkout -q -b feat; git -C "$REPO_SHARED" config branch.feat.remote origin; git -C "$REPO_SHARED" config branch.feat.merge refs/heads/main
  no 2 shared feat; git -C "$REPO_SHARED" checkout -q --detach; no 2 shared detached; git -C "$REPO_SHARED" checkout -q main
  git -C "$REPO_SHARED" config --unset branch.main.merge; no 2 shared upstream; git -C "$REPO_SHARED" config branch.main.merge refs/heads/main
  git -C "$REPO_API" config remote.origin.pushurl "$BARE"; no 2 api pushurl; git -C "$REPO_API" config --unset remote.origin.pushurl
  mv "$PROJECT/.shared.git" "$PROJECT/.gone"; run dk-ship push "$WORDS"; [ "$status" -eq 1 ]; [[ "$output" == *"repo shared："*fetch* ]]; mv "$PROJECT/.gone" "$PROJECT/.shared.git"
  [ "$(rremote api)" = "$a" ]
  git config branch.main.merge refs/heads/develop; no 2 main develop; git config branch.main.merge refs/heads/main
  remote_advance; m=$(rremote main); no 3 main '沒有的 commit'
  for w in '' 好 1A; do run dk-ship push "$w"; [ "$status" -eq 2 ]; done
  DK_AGENT=x-backend run dk-ship push "$WORDS"; [ "$status" -eq 2 ]
  sed -i 's#shared=[^ "]*#shared=/no/such#' "$DK_ROOT/settings.env"
  run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *shared* ]]
  [ "$(rremote api)" = "$a" ]; no_watcher
}
@test "多 repo push: 中途被拒就停，列出已推與未推、exit 1；排除後重跑接著推完" {
  multi; commit 主的; rcommit api 甲; rcommit shared 丙; local m; m=$(rremote main)
  printf '#!/bin/sh\necho 不給推 >&2\nexit 1\n' > "$PROJECT/.shared.git/hooks/pre-receive"; chmod +x "$PROJECT/.shared.git/hooks/pre-receive"
  run dk-ship push "$WORDS"; [ "$status" -eq 1 ]
  pushed api; [ "$(rremote main)" = "$m" ]; refute pushed shared
  [[ "$output" == *不給推* && "$output" == *"已推：api；未推：shared、main"* ]] || { echo "$output"; false; }
  rm "$PROJECT/.shared.git/hooks/pre-receive"
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ]; pushed shared; pushed main; [[ "$output" == *"api：略過，沒有新的 commit"* ]]
}
@test "多 repo push: 某個 repo 自己的 ssh 設定不被前一個 repo 的非互動設定蓋掉" {
  multi; local n
  for n in api shared; do
    rcommit "$n" x; printf '#!/bin/sh\necho "$GIT_SSH_COMMAND" > "%s/env-%s.txt"\n' "$PROJECT" "$n" > "$PROJECT-$n/.git/hooks/pre-push"; chmod +x "$PROJECT-$n/.git/hooks/pre-push"
  done
  git -C "$REPO_SHARED" config core.sshCommand "ssh -i z"
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(cat env-api.txt)" = "ssh -o BatchMode=yes" ]; [ "$(cat env-shared.txt)" = "" ]
}
@test "多 repo push: github.com 的各自起 CI 監看，紅的待決項題目帶 repo 名；不是 github.com 的不起" {
  multi; fast; commit 主的; rcommit api 甲; rcommit shared 丙
  rrun main 1 success; rrun api 2 failure
  git -C "$REPO_SHARED" config remote.origin.url "$PROJECT/.shared.git"
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  api_done() { [ -n "$(cat "$S/ship/refs/api:$(key main)/conclusion")" ]; }
  until_ok ended main; until_ok api_done
  [ "$(concl)" = green ]; [ "$(npend)" -eq 1 ]
  run pend; [[ "$output" == *"[-] CI 紅：api:$(s7 api) api-bats：api 壞了"* ]] || { echo "$output"; false; }
  [ ! -e "$S/ship/refs/shared:$(key main)/pid" ]
  run dk-ship; [ "$status" -eq 0 ]
  [[ "$output" == *"api:main $(s7 api)"*"紅"*"dk-ship ci api:$(rhead api)"* && "$output" == *"shared:main $(s7 shared)"*github.com* && "$output" == *"main:main $(s7 main)"*綠* ]] || { echo "$output"; false; }
}
@test "多 repo ci: 省略參數逐 repo 查，有紅 exit 3、只有不知道 exit 4、全綠 exit 0；沒有 remote 的略過" {
  multi; rcommit api 甲; git -C "$REPO_API" push -q origin main 2>/dev/null
  rcommit shared 丙; git -C "$REPO_SHARED" push -q origin main 2>/dev/null
  rrun main 1 success; rrun api 2 failure; rrun shared 3 success
  run dk-ship ci; [ "$status" -eq 3 ] || { echo "$output"; false; }
  [[ "$output" == *"api:$(s7 api) 結論：紅"*"shared:$(s7 shared) 結論：綠"*"main:$(s7 main) 結論：綠"* ]] || { echo "$output"; false; }
  rrun api 2 success; again; run dk-ship ci; [ "$status" -eq 0 ]
  rm "$FAKE_GITHUB/runs-$(s7 shared).1.json"; again; run dk-ship ci; [ "$status" -eq 4 ]
  git -C "$REPO_SHARED" remote remove origin; again; run dk-ship ci; [ "$status" -eq 0 ]; [[ "$output" == *"shared：略過，沒有 remote"* ]]
}
@test "多 repo ci: <名>:<sha> 只查那一個；沒帶名字、不認得的名字 → exit 2" {
  multi; rcommit api 甲; rrun api 2 failure; rrun main 1 success
  run dk-ship ci "api:$(s7 api)"; [ "$status" -eq 3 ] || { echo "$output"; false; }
  [[ "$output" == *"acme/api"* && "$output" != *"main:"* ]]
  run dk-ship ci "main:$(s7 main)"; [ "$status" -eq 0 ]
  local a; for a in "$(s7 api)" "nope:$(s7 api)" "api:zzz" "api:" "main:$(s7 api)"; do
    run dk-ship ci "$a"; [ "$status" -eq 2 ] || { echo "$a → $status $output"; false; }
  done
}
@test "多 repo fix-request: <名>:<sha> 寫那一個 repo 的；省略就每個紅的 repo 各一份、只印路徑" {
  multi; commit 主的; rcommit api 甲; rcommit shared 丙; dk-ship push "$WORDS"
  rrun main 1 failure; rrun api 2 failure; rrun shared 3 success
  run dk-ship fix-request "api:$(s7 api)"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  local f="$output"; [ -f "$f" ]
  grep -q "api:$(s7 api)" "$f"; grep -q 'acme/api' "$f"; grep -q 'api 壞了' "$f"; grep -q ' 甲$' "$f"; refute_grep '主的' "$f"; refute_grep -F "$PROJECT" "$f"
  dk-queue add fixci "修 CI" --from "$f"
  again; "$DK_ROOT/bin/dk-ship" fix-request > paths 2> err
  [ "$(wc -l < paths)" -eq 2 ]; while read -r f; do [ -f "$f" ]; done < paths; grep -q "shared:$(s7 shared).*綠" err
  run dk-ship fix-request "shared:$(s7 shared)"; [ "$status" -eq 3 ]
  rrun main 1 success; rrun api 2 success; again; run dk-ship fix-request; [ "$status" -eq 3 ]
  rm "$FAKE_GITHUB/runs-$(s7 shared).1.json"; again; run dk-ship fix-request; [ "$status" -eq 4 ]
  DK_AGENT=x-qa run dk-ship fix-request; [ "$status" -eq 2 ]
}
@test "審查 M3: 單 repo 沒有 settings.env → push 照舊提醒一次，ci 與狀態照舊不提醒" {
  local w="dk: $DK_ROOT/settings.env missing; using defaults (run /dkbo-init)"
  rm "$DK_ROOT/settings.env"; commit x; green
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ]; [ "$(grep -cxF "$w" <<< "$output")" -eq 1 ] || { echo "$output"; false; }
  run dk-ship ci; [ "$status" -eq 0 ]; [[ "$output" != *settings.env* ]]
  run dk-ship; [ "$status" -eq 0 ]; [[ "$output" != *settings.env* ]]
}
@test "審查 M4: 多 repo 前置不過，前面的清單已印出 → 錯誤訊息明說一個都沒推；推到一半失敗的不說" {
  multi; rcommit api 甲; rcommit shared 丙; local h; h=$(git -C "$REPO_SHARED" config branch.main.merge)
  git -C "$REPO_SHARED" config --unset branch.main.merge
  run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *"api：要推到"*"repo shared："*upstream*"一個都沒推"* ]] || { echo "$output"; false; }
  git -C "$REPO_SHARED" config branch.main.merge "$h"
  # 認主分支是在子 shell 裡失敗的，也要說
  git -C "$REPO_SHARED" remote set-head origin -d; git -C "$REPO_SHARED" branch master
  run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *set-head*"一個都沒推"* ]]
  git -C "$REPO_SHARED" branch -D master >/dev/null
  printf '#!/bin/sh\nexit 1\n' > "$PROJECT/.shared.git/hooks/pre-receive"; chmod +x "$PROJECT/.shared.git/hooks/pre-receive"
  run dk-ship push "$WORDS"; [ "$status" -eq 1 ]; [[ "$output" == *"已推：api"* && "$output" != *一個都沒推* ]]
}
@test "多 repo: 走 PR 照舊不支援 → exit 2，不推" {
  multi; rcommit api 甲; local a; a=$(rremote api)
  run dk-ship pr login "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *"多 repo 專案不支援 PR"* ]]
  run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *"多 repo 專案不支援 PR"* ]]
  [ "$(rremote api)" = "$a" ]
}
@test "多 repo: 單 repo 時期推過的紀錄，改成多 repo 之後算主 repo 的" {
  commit x; dk-ship push "$WORDS"; multi
  run dk-ship; [ "$status" -eq 0 ]; [[ "$output" == *"main:main $(s7 main)"*"dk-ship ci main:$(rhead main)"* && "$output" != *"不是經 dk-ship 推的；要查它的 CI：dk-ship ci main"* ]] || { echo "$output"; false; }
}

@test "全域約束：dk-ship、替身與本檔沒有把管線接到 grep -q" {
  local re='[|][[:space:]]*grep[[:space:]]+-[a-zA-Z]*q'
  cd "$REPO_ROOT"; refute_grep -E "$re" .dkbo/bin/dk-ship tests/stub/cli/gh tests/stub/cli/curl tests/unit/45_ship.bats tests/unit/45_ship_b.bats tests/unit/45_ship.bash
}
@test "hostlocal: DK_GH=api 不看 gh auth status 就用 gh api，PR 指令拒絕；off 有登入也走 curl" {
  red; echo 'DK_GH="api"' > "$DK_ROOT/settings.local.env"
  run dk-ship ci; [ "$status" -eq 3 ]; grep -q '^api' "$FAKE_GITHUB/gh.log"; refute_grep '^auth' "$FAKE_GITHUB/gh.log"
  prtask; FAKE_GH_AUTH=1 run dk-ship pr login "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *DK_GH* ]]; no_pr
  again; : > "$FAKE_GITHUB/gh.log"; red; echo 'DK_GH="off"' > "$DK_ROOT/settings.local.env"
  FAKE_GH_AUTH=1 run dk-ship ci; [ "$status" -eq 3 ]; [ ! -s "$FAKE_GITHUB/gh.log" ]
}
@test "hostlocal: DK_PUSH_MAIN=0 → push 與 pr-merge exit 2，遠端不變" {
  opened; commit x; local before; before=$(remote_sha); echo 'DK_PUSH_MAIN="0"' > "$DK_ROOT/settings.local.env"
  run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *DK_PUSH_MAIN* ]]
  run dk-ship pr-merge login "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *DK_PUSH_MAIN* ]]; not_merged
  [ "$(remote_sha)" = "$before" ]
}
