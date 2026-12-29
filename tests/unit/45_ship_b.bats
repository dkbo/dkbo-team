load ../helpers
load 45_ship
# 45_ship.bats 的後半（拆成兩檔讓 CI 能分開同時跑）。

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
@test "多 repo: 單 repo 時期推過的紀錄，改成多 repo 之後算主 repo 的" {
  commit x; dk-ship push "$WORDS"; multi
  run dk-ship; [ "$status" -eq 0 ]; [[ "$output" == *"main:main $(s7 main)"*"dk-ship ci main:$(rhead main)"* && "$output" != *"不是經 dk-ship 推的；要查它的 CI：dk-ship ci main"* ]] || { echo "$output"; false; }
}

@test "全域約束：dk-ship、替身與本檔沒有把管線接到 grep -q" {
  local re='[|][[:space:]]*grep[[:space:]]+-[a-zA-Z]*q'
  cd "$REPO_ROOT"; refute_grep -E "$re" .dkbo/bin/dk-ship tests/stub/cli/gh tests/stub/cli/curl tests/unit/45_ship.bats tests/unit/45_ship_b.bats tests/unit/45_ship.bash
}
@test "hostlocal: DK_GH=api 不看 gh auth status 就用 gh api；off 有登入也走 curl" {
  red; echo 'DK_GH="api"' > "$DK_ROOT/settings.local.env"
  run dk-ship ci; [ "$status" -eq 3 ]; grep -q '^api' "$FAKE_GITHUB/gh.log"; refute_grep '^auth' "$FAKE_GITHUB/gh.log"
  again; : > "$FAKE_GITHUB/gh.log"; red; echo 'DK_GH="off"' > "$DK_ROOT/settings.local.env"
  FAKE_GH_AUTH=1 run dk-ship ci; [ "$status" -eq 3 ]; [ ! -s "$FAKE_GITHUB/gh.log" ]
}
@test "hostlocal: DK_PUSH_MAIN=0 → push exit 2，遠端不變" {
  commit x; local before; before=$(remote_sha); echo 'DK_PUSH_MAIN="0"' > "$DK_ROOT/settings.local.env"
  run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *DK_PUSH_MAIN* ]]
  [ "$(remote_sha)" = "$before" ]
}
@test "移除的一任務一 PR 指令：exit 2 指到收件分支的做法，什麼都沒推" {
  commit x; local before c; before=$(remote_sha)
  for c in pr pr-watch pr-findings pr-merge; do
    run dk-ship "$c" login "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *DK_PR_BASE*"dk-ship deliver"* ]] || { echo "$output"; false; }
  done
  [ "$(remote_sha)" = "$before" ]; no_watcher
}
