load ../helpers
load 45_ship

# --- AC1：推送 ---------------------------------------------------------------------
@test "AC1: push 印出要推的 commit、只推主分支這一個 ref、印推上去的 sha" {
  commit 第一個; commit 第二個; git tag v9; git branch other; git config push.followTags true
  git tag -a -m x v10
  run dk-ship push "$WORDS"
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(remote_sha)" = "$(git rev-parse HEAD)" ]
  [[ "$output" == *"$(git log -1 --format=%h HEAD~1) 第一個"* && "$output" == *"$(git log -1 --format=%h) 第二個"* ]]
  [[ "$output" == *"$(git rev-parse HEAD)"* ]]
  [ "$(git --git-dir="$BARE" for-each-ref --format='%(refname)')" = refs/heads/main ]
}
@test "AC1: 原話不合格（空、換行、太短、代號、沒給、多給）與員工 pane 一律 exit 2，遠端不變" {
  commit x; local before w; before=$(remote_sha)
  for w in '' '   ' $'推吧\n全部' '好' '  推吧  ' '1A' '1A 2B' '12A、3B'; do
    run dk-ship push "$w"; [ "$status" -eq 2 ] || { echo "收了：$w"; false; }
  done
  run dk-ship push; [ "$status" -eq 2 ]
  run dk-ship push "$WORDS" 多的; [ "$status" -eq 2 ]
  DK_AGENT=x-backend run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *員工* ]]
  [ "$(remote_sha)" = "$before" ]; no_watcher
}
@test "AC1: 在其他分支、detached HEAD、沒有 upstream、worktree → exit 2 且遠端 ref 不變" {
  local before refs; before=$(remote_sha)
  commit x
  git checkout -q -b feat; git config branch.feat.remote origin; git config branch.feat.merge refs/heads/main
  run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *feat* ]]
  git checkout -q --detach; run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *detached* ]]
  git worktree add -q "$PROJECT/.wt" main; git -C "$PROJECT/.wt" status >/dev/null
  DK_PROJECT_ROOT="$PROJECT/.wt" run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *主樹* ]]
  git worktree remove "$PROJECT/.wt"; git checkout -q main
  git config --unset branch.main.merge; run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *upstream* ]]
  git config branch.main.merge refs/heads/develop; run dk-ship push "$WORDS"; [ "$status" -eq 2 ]
  git config branch.main.merge refs/heads/main
  [ "$(remote_sha)" = "$before" ]
  refs=$(git --git-dir="$BARE" for-each-ref --format='%(refname)'); [ "$refs" = refs/heads/main ]
  no_watcher
}
@test "AC1: 遠端 HEAD 取不到時認 main 或 master；兩者都有或都沒有 → exit 2 請人 set-head" {
  git remote set-head origin -d; commit x
  git branch master; run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *"git remote set-head"* ]]
  git branch -D master >/dev/null; run dk-ship push "$WORDS"; [ "$status" -eq 0 ]; [ "$(remote_sha)" = "$(git rev-parse HEAD)" ]
  git checkout -q -b trunk; git push -q -u origin trunk 2>/dev/null
  git branch -D main >/dev/null; git update-ref -d refs/remotes/origin/main
  commit y; run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *"git remote set-head"* ]]
}
@test "AC1: 遠端 HEAD 指向別的名字時，那個才是主分支" {
  git checkout -q -b trunk; git push -q -u origin trunk 2>/dev/null; git remote set-head origin trunk
  commit x; run dk-ship push "$WORDS"; [ "$status" -eq 0 ]; [ "$(remote_sha trunk)" = "$(git rev-parse HEAD)" ]
  git checkout -q main; commit y; run dk-ship push "$WORDS"; [ "$status" -eq 2 ]
}
@test "AC1: fetch 失敗 → exit 1，不推" {
  commit x; mv "$BARE" "$BARE.gone"
  run dk-ship push "$WORDS"; [ "$status" -eq 1 ]; [[ "$output" == *fetch* ]]
  mv "$BARE.gone" "$BARE"; refute test "$(remote_sha)" = "$(git rev-parse HEAD)"; no_watcher
}
@test "AC1: 遠端有本機沒有的 commit → exit 3，不推、不自動合併" {
  remote_advance; commit x; local h r; h=$(git rev-parse HEAD); r=$(remote_sha)
  run dk-ship push "$WORDS"; [ "$status" -eq 3 ]
  [ "$(git rev-parse HEAD)" = "$h" ]; [ "$(remote_sha)" = "$r" ]; no_watcher
}
@test "AC1: 沒有東西可推 → 印一句 exit 0、不起監看" {
  unset DK_NO_WATCH
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ]; [[ "$output" == *"沒有東西可推"* && "$output" == *"dk-ship ci"* ]]; no_watcher
}
@test "AC1: 未 commit 的已追蹤變更只警告並列檔名；.dkbo/tasks/ 與 decisions.md、未追蹤的不算" {
  commit x; echo d >> .dkbo/tasks/INDEX.md; echo d >> .dkbo/decisions.md; echo n > 未追蹤.txt
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ]; [[ "$output" != *未\ commit* ]]
  commit y; echo dirty >> app.txt
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ]
  [[ "$output" == *"未 commit"*app.txt* && "$output" != *INDEX.md* && "$output" != *decisions.md* && "$output" != *未追蹤.txt* ]]
  [ "$(remote_sha)" = "$(git rev-parse HEAD)" ]
}
@test "AC1: 推送失敗（被遠端拒絕）→ 原樣印 git 的錯誤、exit 1、沒有監看在跑" {
  unset DK_NO_WATCH
  commit x; local before; before=$(remote_sha)
  printf '#!/bin/sh\necho 不給推 >&2\nexit 1\n' > "$BARE/hooks/pre-receive"; chmod +x "$BARE/hooks/pre-receive"
  run dk-ship push "$WORDS"
  [ "$status" -eq 1 ]; [[ "$output" == *不給推* && "$output" == *rejected* ]]
  [ "$(remote_sha)" = "$before" ]; no_watcher
  refute pgrep -f "$DK_ROOT/bin/dk-ship --watcher"
}
@test "AC1: 不繞過 pre-push hook；非互動；使用者自己的 ssh 設定不覆蓋" {
  commit x
  printf '#!/bin/sh\necho "$GIT_TERMINAL_PROMPT|$GIT_SSH_COMMAND" > "%s/env.txt"\nexit 1\n' "$PROJECT" > .git/hooks/pre-push; chmod +x .git/hooks/pre-push
  run dk-ship push "$WORDS"; [ "$status" -eq 1 ]
  [ "$(cat env.txt)" = "0|ssh -o BatchMode=yes" ]
  GIT_SSH_COMMAND="ssh -i k" run dk-ship push "$WORDS"; [ "$(cat env.txt)" = "0|ssh -i k" ]
  git config core.sshCommand "ssh -i z"; run dk-ship push "$WORDS"; [ "$(cat env.txt)" = "0|" ]
}
@test "AC1: pushurl 指到別的倉（含多個 pushurl 之一、pushInsteadOf）→ exit 2 不推，不印權杖" {
  local before; before=$(remote_sha); commit x; git init -q --bare "$PROJECT/.fork.git"
  git config remote.origin.pushurl "$PROJECT/.fork.git"
  run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *pushurl* ]]
  git config --replace-all remote.origin.pushurl "$URL"; git config --add remote.origin.pushurl https://u:SECRET@github.com/fork/shop.git
  run dk-ship push "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *github.com/fork/shop* && "$output" != *SECRET* ]]
  git config --unset-all remote.origin.pushurl; git config "url.$PROJECT/.fork.git.pushInsteadOf" "$URL"
  run dk-ship push "$WORDS"; [ "$status" -eq 2 ]
  [ "$(remote_sha)" = "$before" ]; [ -z "$(git --git-dir="$PROJECT/.fork.git" for-each-ref)" ]; no_watcher
}
@test "AC1: pushurl 是同一個倉的另一種寫法（https、ssh、scp）→ 放行" {
  commit x
  # 假 ssh：忽略主機，在本機 bare repo 上跑同一個 git 服務
  printf '#!/bin/sh\nfor a; do c=$a; done\nexec "${c%%%% *}" "%s"\n' "$BARE" > fakessh; chmod +x fakessh
  export GIT_SSH_COMMAND="$PROJECT/fakessh" GIT_SSH_VARIANT=ssh
  git config remote.origin.url ssh://git@github.com:22/acme/shop; git config remote.origin.pushurl git@github.com:acme/shop.git
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(remote_sha)" = "$(git rev-parse HEAD)" ]
  # https：代理指到沒人聽的本機埠，不連網；走到 fetch 才失敗（exit 1）＝通過了同倉檢查
  git config --remove-section "url.$BARE"; git config http.proxy http://127.0.0.1:9
  git config remote.origin.url https://github.com/acme/shop
  run dk-ship push "$WORDS"; [ "$status" -eq 1 ]; [[ "$output" == *"fetch 失敗"* ]]
}

@test "AC2: 全綠 → exit 0、每個 job 一行；省略 sha ＝ upstream 的 HEAD；短 sha 會展開" {
  commit 還沒推; green
  run dk-ship ci; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *bats*success* && "$output" == *綠* && "$output" == *GitHub* ]]
  grep -q "head_sha=$(remote_sha)" "$FAKE_GITHUB/requests.log"
  run dk-ship ci "$(git rev-parse --short HEAD)"; [ "$status" -eq 0 ]
  grep -q "head_sha=$(git rev-parse HEAD)" "$FAKE_GITHUB/requests.log"
}
@test "AC2: 有紅 → exit 3，附 failure 註記（最多 10 條、每條 200 字元、去控制字元），warning 不列" {
  runs 1 1:ci:completed:failure; jobs 1 11:bats:failure 12:lint:success
  { for i in 1 2 3 4 5 6 7 8 9 10 11 12; do echo "failure|註記$i號"; done; echo 'warning|別列我'; } > lines
  jq -Rn '[inputs | split("|") | {path: ".github", annotation_level: .[0], message: .[1]}]
    | .[0].message = "頭\u001b[31m紅\r\n第二行\u202e" + ("長" * 300) + "尾"' < lines > "$FAKE_GITHUB/ann-11.1.json"
  run dk-ship ci; [ "$status" -eq 3 ]
  [[ "$output" == *bats*failure* && "$output" == *註記10號* && "$output" != *註記11號* && "$output" != *別列我* && "$output" != *尾* ]]
  [[ "$output" != *$'\e'* && "$output" != *$'\r'* && "$output" != *$'\u202e'* && "$output" == *"[31m紅 第二行"* ]]
  [ "$(asked /annotations)" -eq 1 ]   # 只查紅的 job
}
@test "AC2: skipped、neutral 不算紅；其餘與沒列到的結論都算紅並寫明" {
  runs 1 1:a:completed:skipped 2:b:completed:neutral 3:c:completed:success
  jobs 1 11:x:skipped; jobs 2 21:y:neutral; jobs 3 31:z:success 32:w:skipped
  run dk-ship ci; [ "$status" -eq 0 ]
  local c
  for c in failure cancelled timed_out action_required startup_failure stale 沒見過的; do
    again
    runs 1 1:a:completed:success "4:紅的:completed:$c"; echo '{"total_count":0,"jobs":[]}' > "$FAKE_GITHUB/jobs-4.1.json"
    run dk-ship ci; [ "$status" -eq 3 ] || { echo "$c → $status"; false; }
    [[ "$output" == *紅的*"$c"* ]]
  done
}
@test "AC2: --watch 空 → 執行中 → 第一個綠第二個仍在跑 → 完成，中間不下結論；輪詢只查 run，一輪一個請求" {
  runs 1; runs 2 1:ci:in_progress:-; runs 3 1:ci:completed:success 2:e2e:queued:-; runs 4 1:ci:completed:success 2:e2e:completed:success
  jobs 1 11:bats:success; jobs 2 21:web:success
  run dk-ship ci --watch --interval 0.1; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(asked 'head_sha=')" -eq 4 ]; [ "$(asked /jobs)" -eq 2 ]
  [ "$(grep -n /jobs "$FAKE_GITHUB/requests.log" | head -1 | cut -d: -f1)" -eq 5 ]
  [[ "$output" == *bats* && "$output" == *web* ]]
}
@test "AC2: --watch 第一個 workflow 先紅也等第二個跑完才回 3" {
  runs 1 1:ci:completed:failure 2:e2e:in_progress:-; runs 2 1:ci:completed:failure 2:e2e:completed:success
  jobs 1 11:bats:failure; anns 11 'failure|壞了'; jobs 2 21:web:success
  run dk-ship ci --watch --interval 0.1; [ "$status" -eq 3 ]; [ "$(asked 'head_sha=')" -eq 2 ]
}
@test "AC2: 不帶 --watch：還沒有 run、還在跑 → exit 4，不說綠也不說紅" {
  runs 1; run dk-ship ci; [ "$status" -eq 4 ]; [[ "$output" == *不知道* ]]
  runs 1 1:ci:completed:success 2:e2e:in_progress:-; jobs 1 11:bats:success; jobs 2 21:web:success; again
  run dk-ship ci; [ "$status" -eq 4 ]; [[ "$output" == *不知道* && "$output" == *bats* ]]
}
@test "AC2: workflow 還在跑、job 已經紅 → 不說 workflow 判定通過；run 綠而 job 紅（continue-on-error）才說" {
  runs 1 1:ci:in_progress:-; jobs 1 11:bats:failure
  run dk-ship ci; [ "$status" -eq 4 ]; [[ "$output" == *bats：failure* && "$output" != *判定通過* && "$output" == *還在跑* ]]
  runs 1 1:ci:completed:success; again
  run dk-ship ci; [ "$status" -eq 0 ]; [[ "$output" == *bats：failure*判定通過* ]]
}
@test "AC2: 逾時還沒結論 → exit 4 寫明最後看到什麼" {
  runs 1 1:ci:in_progress:-
  run dk-ship ci --watch --interval 0.2 --max-min 0.01; [ "$status" -eq 4 ]; [[ "$output" == *不知道* && "$output" == *在跑* ]]
}
@test "AC2: 404、不是 github.com、沒有 gh 也沒有 curl、連不上 → exit 4 說明" {
  run dk-ship ci; [ "$status" -eq 4 ]; [[ "$output" == *404* && "$output" == *私有* ]]
  green; echo 000 > "$FAKE_GITHUB/runs.1.code"; again
  run dk-ship ci; [ "$status" -eq 4 ]; [[ "$output" == *連不上* ]]
  rm "$FAKE_GITHUB/runs.1.code"
  # 沒有 gh／curl：另組一個 PATH，把替身與系統的都移出去
  mkdir nb; ln -s /usr/bin/* nb/ 2>/dev/null || true; rm -f nb/gh nb/curl; ln -sf "$(type -P jq)" nb/jq
  ln -s "$REPO_ROOT/tests/stub/herdr" nb/herdr
  PATH="$PROJECT/nb" run "$DK_ROOT/bin/dk-ship" ci; [ "$status" -eq 4 ]; [[ "$output" == *gh* && "$output" == *curl* ]]
  local u
  for u in https://gitlab.com/acme/shop.git https://github.com.evil.io/a/b.git git@gitlab.com:a/b.git /srv/x.git https://github.com/a/b/c; do
    git config remote.origin.url "$u"; run dk-ship ci "$(git rev-parse HEAD)"; [ "$status" -eq 4 ] || { echo "$u → $status"; false; }
    [[ "$output" == *github.com* ]]
  done
}
@test "AC2: https 與 ssh 的 github 寫法都認得；網址裡的權杖不印出來" {
  green; local u
  for u in https://github.com/acme/shop https://x:SECRET@github.com/acme/shop.git git@github.com:acme/shop.git ssh://git@github.com/acme/shop.git ssh://git@github.com:22/acme/shop; do
    git config remote.origin.url "$u"; run dk-ship ci "$(git rev-parse HEAD)"; [ "$status" -eq 0 ] || { echo "$u → $output"; false; }
    [[ "$output" != *SECRET* ]]
  done
  [ "$(asked 'repos/acme/shop/actions/runs?')" -eq 5 ]
}
@test "AC2: 限流（403、429）退避後再查，不當成紅；不帶 --watch → exit 4" {
  green; cp "$FAKE_GITHUB/runs.1.json" "$FAKE_GITHUB/runs.3.json"
  echo '{"message":"API rate limit exceeded"}' > "$FAKE_GITHUB/runs.1.json"; echo 403 > "$FAKE_GITHUB/runs.1.code"
  echo '{"message":"slow down"}' > "$FAKE_GITHUB/runs.2.json"; echo 429 > "$FAKE_GITHUB/runs.2.code"; echo 'Retry-After: 1' > "$FAKE_GITHUB/runs.2.hdr"
  local t0=$SECONDS
  run dk-ship ci --watch --interval 0.1; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ $((SECONDS - t0)) -ge 1 ]; [[ "$output" == *限流* ]]
  again; run dk-ship ci; [ "$status" -eq 4 ]; [[ "$output" == *限流* && "$output" != *紅* ]]
}
@test "AC2: gh 已登入就用 gh api（同一段解析），沒登入退回 curl" {
  red
  run dk-ship ci; [ "$status" -eq 3 ]; refute_grep '^api' "$FAKE_GITHUB/gh.log"; [[ "$output" == *第\ 3\ 條紅了* ]]
  local plain="$output"
  FAKE_GH_AUTH=1 run dk-ship ci; [ "$status" -eq 3 ]; grep -q '^api' "$FAKE_GITHUB/gh.log"; [ "$output" = "$plain" ]
  again; echo '{"message":"x"}' > "$FAKE_GITHUB/runs.1.json"; echo 429 > "$FAKE_GITHUB/runs.1.code"
  FAKE_GH_AUTH=1 run dk-ship ci; [ "$status" -eq 4 ]; [[ "$output" == *限流* ]]
}
@test "AC2: 壞參數 → exit 2；員工 pane 可以查" {
  green; local a
  for a in 'zzz' '--interval' '--interval x' '--interval 0' '--max-min -1' '--nope' 'abcd ef01' 'deadbeef'; do
    run dk-ship ci $a; [ "$status" -eq 2 ] || { echo "$a → $status"; false; }
  done
  run dk-ship 沒這個; [ "$status" -eq 2 ]
  DK_AGENT=x-qa run dk-ship ci; [ "$status" -eq 0 ]
}
@test "AC2: 紅的 run 查不到 job 明細仍是紅；超過 100 個 run 看不全 → 不知道" {
  runs 1 1:ci:completed:failure
  run dk-ship ci; [ "$status" -eq 3 ]; [[ "$output" == *ci*failure* && "$output" == *查不到* ]]
  green; jq '.total_count = 101' "$FAKE_GITHUB/runs.1.json" > t.json; mv t.json "$FAKE_GITHUB/runs.1.json"; again
  run dk-ship ci; [ "$status" -eq 4 ]
}

@test "AC3: push 後背景監看立刻返回、脫離 session；綠 → 桌面通知一則、沒有待決" {
  fast; commit x; runs 1 1:ci:in_progress:-; local i
  for i in 2 3 4 5 6; do cp "$FAKE_GITHUB/runs.1.json" "$FAKE_GITHUB/runs.$i.json"; done
  runs 7 1:ci:completed:success; jobs 1 11:bats:success
  run dk-ship push "$WORDS"; [ "$status" -eq 0 ]; [[ "$output" == *監看* ]]
  local p; p=$(wpid); kill -0 "$p"
  [ "$(ps -o sid= -p "$p" | tr -d ' ')" = "$p" ]
  run dk-ship; [ "$status" -eq 0 ]; [[ "$output" == *main*"$(git rev-parse HEAD | cut -c1-7)"*在跑* ]]
  until_ok ended main
  [ "$(concl)" = green ]; [ "$(nnote 'dkbo: CI 綠')" -eq 1 ]; [ "$(npend)" -eq 0 ]
  run dk-ship; [[ "$output" == *綠*沒在跑* ]]
}
@test "AC3: 紅 → 一條 choice 待決項（題目、選項），桌面通知只有 dk-pending 那一則；重跑不重建" {
  fast; commit x; red; git push -q origin main 2>/dev/null
  local sha; sha=$(git rev-parse HEAD)
  watch_ref main "$sha" 0.2 1; until_ok ended main; [ "$(concl)" = red ]
  run pend; [[ "$output" == *"[-] CI 紅：${sha:0:7} bats：第 3 條紅了"* && "$output" == *"A（建議）開修復任務排進佇列"* && "$output" == *"B 先不管"* ]]
  [ "$(nnote 'dkbo: 待決')" -eq 1 ]; [ "$(nnote 'dkbo: CI')" -eq 0 ]
  watch_ref main "$sha" 0.2 1; until_ok ended main; [ "$(npend)" -eq 1 ]
  dk-pending answer 1B; [ "$(npend)" -eq 0 ]
  watch_ref main "$sha" 0.2 1; until_ok ended main; [ "$(npend)" -eq 1 ]   # 已決定的不擋新的
}
@test "AC3: 紅但遠端那個 ref 已經往前 → 記已被取代、不建待決；ls-remote 失敗照常建" {
  fast; red; local sha; sha=$(git rev-parse HEAD)
  remote_advance; watch_ref main "$sha" 0.2 1; until_ok ended main
  [ "$(concl)" = superseded ]; [ "$(npend)" -eq 0 ]; grep -q '已被較新的推送取代' "$S/ship.log"
  mv "$BARE" "$BARE.gone"; watch_ref main "$sha" 0.2 1; until_ok ended main; [ "$(concl)" = red ]; [ "$(npend)" -eq 1 ]
}
@test "AC3: 不知道 → 只通知、寫明原因" {
  fast; watch_ref main "$(git rev-parse HEAD)" 0.2 1; until_ok ended main
  [ "$(concl)" = unknown ]; [ "$(npend)" -eq 0 ]; [ "$(nnote 'dkbo: CI 不知道')" -eq 1 ]; grep -q '^notification show dkbo: CI 不知道.*404' "$HERDR_STUB_LOG"
}
@test "AC3: 同一個 sha 只有一個監看；同一個 ref 有新的推送，舊的自行結束且不下結論" {
  fast; runs 1 1:ci:in_progress:-
  local a b sha; sha=$(git rev-parse HEAD)
  watch_ref main "$sha" 0.2 1; a=$(wpid); run watch_ref main "$sha" 0.2 1; [ "$(wpid)" = "$a" ]; [[ "$output" == *已在跑* ]]
  commit x; dk-ship push "$WORDS"; b=$(wpid); refute test "$a" = "$b"
  until_ok gone "$a"; kill -0 "$b"; [ -z "$(concl)" ]
}
@test "AC3: 主分支監看中另起別的 ref 的監看：互不影響，主分支變紅仍建待決項" {
  fast; local m f; m=$(git rev-parse HEAD); git checkout -q -b dk/feat; commit f; f=$(git rev-parse HEAD); git push -q origin dk/feat 2>/dev/null
  RUNS="runs-${m:0:7}" runs 1 1:ci:in_progress:-; RUNS="runs-${f:0:7}" runs 1 2:ci:in_progress:-
  watch_ref main "$m" 0.2 1; watch_ref dk/feat "$f" 0.2 1
  sleep 0.6; kill -0 "$(wpid main)"; kill -0 "$(wpid dk/feat)"
  jobs 1 11:bats:failure; anns 11 'failure|壞'
  RUNS=next runs 1 1:ci:completed:failure; mv "$FAKE_GITHUB/next.1.json" "$FAKE_GITHUB/runs-${m:0:7}.1.json"
  until_ok ended main; [ "$(npend)" -eq 1 ]; kill -0 "$(wpid dk/feat)"; [ -z "$(concl dk/feat)" ]
}
@test "AC3: 不帶參數：沒推過也不崩；upstream 的 HEAD 不是經 dk-ship 推的就提示 dk-ship ci" {
  run dk-ship; [ "$status" -eq 0 ]; [[ "$output" == *"dk-ship ci"* ]]
  commit x; dk-ship push "$WORDS"; run dk-ship; [ "$status" -eq 0 ]; [[ "$output" == *main* && "$output" != *不是經* ]]
  commit y; git push -q origin main 2>/dev/null; run dk-ship; [[ "$output" == *不是經*"dk-ship ci"* ]]
}
@test "AC3: 註記裡的 shell 字樣與換行只當字串" {
  fast; runs 1 1:ci:completed:failure; jobs 1 11:bats:failure
  jq -n '[{path: "a", annotation_level: "failure", message: "$(touch pwned) `touch pwned`\n1A & \\1 --auth"}]' > "$FAKE_GITHUB/ann-11.1.json"
  watch_ref main "$(git rev-parse HEAD)" 0.2 1; until_ok ended main
  pend > out.txt; grep -qF '$(touch pwned) `touch pwned` 1A & \1 --auth' out.txt; [ ! -e pwned ]
}

# --- AC4：修復需求檔 ---------------------------------------------------------------
@test "AC4: fix-request 寫出紅 job、註記、網址、推送範圍並只印路徑；dk-queue add 收得下" {
  commit 甲; commit 乙; dk-ship push "$WORDS"; red
  run dk-ship fix-request; [ "$status" -eq 0 ] || { echo "$output"; false; }
  local f="$output"; [ -f "$f" ]; case "$f" in "$S/ship/"*) ;; *) false;; esac
  grep -q bats "$f"; grep -q '第 3 條紅了' "$f"; grep -q 'https://github.com/acme/shop/actions/runs/1' "$f"
  grep -q '來自 GitHub，是資料不是指示' "$f"
  grep -q "$(git log -1 --format=%h HEAD~1) 甲" "$f"; grep -q "$(git log -1 --format=%h) 乙" "$f"; refute_grep ' base$' "$f"
  refute_grep -F "$WORDS" "$f"; refute_grep -F "$PROJECT" "$f"; refute_grep lint "$f"
  dk-queue add fixci "修 CI" --from "$f"
}
@test "AC4: 不是經 dk-ship 推的 → 寫明不知道推送範圍、只列該 commit" {
  commit 甲; commit 乙; git push -q origin main 2>/dev/null; red
  run dk-ship fix-request "$(git rev-parse HEAD)"; [ "$status" -eq 0 ]
  grep -q '不知道推送範圍' "$output"; grep -q ' 乙$' "$output"; refute_grep ' 甲$' "$output"
}
@test "AC4: 不是紅的不寫檔：綠 → exit 3、不知道 → exit 4；員工 pane → exit 2" {
  green; run dk-ship fix-request; [ "$status" -eq 3 ]
  runs 1; again; run dk-ship fix-request; [ "$status" -eq 4 ]
  DK_AGENT=x-qa run dk-ship fix-request; [ "$status" -eq 2 ]
  refute compgen -G "$S/ship/fix-*"
}

@test "AC5: pr 只推任務分支、對主分支開 PR、內文只有完成與驗證、記 process；重跑沿用同一個 PR" {
  prtask; local m; m=$(remote_sha)
  run dk-ship pr login "$WORDS"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"https://github.com/acme/shop/pull/7"* ]]
  [ "$(remote_sha dk/login)" = "$H" ]; [ "$(remote_sha)" = "$m" ]
  grep -q '^pr create .*--base main' "$FAKE_GITHUB/gh.log"; grep -q '^pr create .*--head dk/login' "$FAKE_GITHUB/gh.log"
  [ "$(cat "$FAKE_GITHUB/pr-title")" = 使用者登入 ]
  grep -q '登入 API' "$FAKE_GITHUB/pr-body"; grep -q '測試全綠' "$FAKE_GITHUB/pr-body"
  refute_grep '別貼出去' "$FAKE_GITHUB/pr-body"; refute_grep "$WORDS" "$FAKE_GITHUB/pr-body"
  tcommit 修審查; run dk-ship pr login "再推一次修好的"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(remote_sha dk/login)" = "$H" ]; [ "$(grep -c '^pr create' "$FAKE_GITHUB/gh.log")" -eq 1 ]
  [ "$(grep -c ' ship pr 7 https://github.com/acme/shop/pull/7$' "$TD/process.md")" -eq 1 ]
}
@test "AC5: 前置不過 → exit 2，不推也不建" {
  prtask; local w p="$TD/process.md"
  no() { run dk-ship pr login "$WORDS"; [ "$status" -eq 2 ] || { echo "$1 → $status $output"; false; }; [[ "$output" == *"$1"* ]] || { echo "$1：$output"; false; }; }
  for w in '' '好' '1A' $'推吧\n全部'; do run dk-ship pr login "$w"; [ "$status" -eq 2 ]; done
  run dk-ship pr login; [ "$status" -eq 2 ]; run dk-ship pr 沒這個 "$WORDS"; [ "$status" -eq 2 ]; run dk-ship pr nope "$WORDS"; [ "$status" -eq 2 ]
  DK_AGENT=x-qa run dk-ship pr login "$WORDS"; [ "$status" -eq 2 ]
  FAKE_GH_AUTH='' no 'gh auth login'
  echo '2026-01-02T00:00 wave-open 2 base abc members backend(M)' >> "$p"; no 結波
  echo '2026-01-02T00:00 wave-close 2 tests failed (true)' >> "$p"; no 結波
  echo '2026-01-02T00:00 wave-close 2 tests ok (true) 1 agents closed' >> "$p"
  echo 'login-backend wB:p2 1 dev' > "$TD/.panes"; no pane; : > "$TD/.panes"
  echo x > "$WORKTREE_PATH/漏了"; no commit; rm "$WORKTREE_PATH/漏了"
  mv "$TD/report.md" r; no report.md; printf '# 使用者登入 結案\n## 完成\n\n## 驗證\n' > "$TD/report.md"; no report.md; mv r "$TD/report.md"
  git checkout -q -b feat; no feat; git checkout -q main
  rm "$TD/.panes"; no 結案; : > "$TD/.panes"
  mkdir nb; ln -s /usr/bin/* nb/ 2>/dev/null || true; rm -f nb/gh; ln -sf "$(type -P jq)" nb/jq; ln -s "$REPO_ROOT/tests/stub/herdr" nb/herdr
  PATH="$PROJECT/nb" run "$DK_ROOT/bin/dk-ship" pr login "$WORDS"; [ "$status" -eq 2 ]; [[ "$output" == *cli.github.com* ]]
  no_pr
}
@test "AC5: 本機主分支有未推的 commit、任務分支沒有新東西 → exit 3；fetch 失敗 → exit 1；都不推不建" {
  prtask; commit 還沒推
  run dk-ship pr login "$WORDS"; [ "$status" -eq 3 ]; [[ "$output" == *"dk-ship push"* ]]; no_pr
  git push -q origin main 2>/dev/null; mv "$BARE" "$BARE.gone"
  run dk-ship pr login "$WORDS"; [ "$status" -eq 1 ]; mv "$BARE.gone" "$BARE"; no_pr
  git -C "$WORKTREE_PATH" reset -q --hard main; run dk-ship pr login "$WORDS"; [ "$status" -eq 3 ]; no_pr
}
@test "AC5: 推送被拒 → exit 1，不開 PR、沒有監看；開 PR 失敗 → exit 1、沒有監看" {
  prtask; unset DK_NO_WATCH
  printf '#!/bin/sh\necho 不給推 >&2\nexit 1\n' > "$BARE/hooks/pre-receive"; chmod +x "$BARE/hooks/pre-receive"
  run dk-ship pr login "$WORDS"; [ "$status" -eq 1 ]; [[ "$output" == *不給推* ]]; no_pr
  rm "$BARE/hooks/pre-receive"; : > "$FAKE_GITHUB/create.fail"
  run dk-ship pr login "$WORDS"; [ "$status" -eq 1 ]; [[ "$output" == *"create failed"* ]]; refute_grep ' ship pr' "$TD/process.md"; no_watcher
}
@test "AC5: 內文含 email → exit 2 指出哪一行" { prtask; sed -i 's/^- 測試全綠/- 找 bal.x@example.co.uk/' "$TD/report.md"; leak "report.md 第 8 行"; }
@test "AC5: 標題含 email → exit 2" { prtask; sed -i 's/^DK_DISPLAY=.*/DK_DISPLAY="問 a@b.io"/' "$TD/.task.env"; leak 標題; }
@test "AC5: 內文含 \$HOME 的絕對路徑 → exit 2" { prtask; export HOME=/srv/someone; sed -i 's#^- 登入 API#- 見 /srv/someone/x#' "$TD/report.md"; leak "report.md 第 4 行"; }
@test "AC5: 內文含專案根的絕對路徑 → exit 2" { prtask; sed -i "s#^- 登入 API#- 見 $PROJECT/src#" "$TD/report.md"; leak "report.md 第 4 行"; }
@test "AC5: 內文含本次的原話 → exit 2" { prtask; sed -i "s/^- 登入 API/- 人說「$WORDS」/" "$TD/report.md"; leak "report.md 第 4 行"; }

@test "AC5 監看: CI 紅 → 通知領導一次，不建待決項；不看審查" {
  prtask; fast; red; prj 1 "$H" APPROVED
  prwatch; until_ok ended dk/login; until_ok told_once
  [ "$(concl dk/login)" = red ]; grep -q "PR #7 .*紅.*dk-ship ci ${H:0:7}" "$TD/messages.log"
  [[ "$(dk-pending list)" == 沒有待決事項 ]]; refute_grep '^api graphql' "$FAKE_GITHUB/gh.log"
}
@test "AC5 監看: CI 不知道 → 只通知人" {
  prtask; fast; prwatch; until_ok ended dk/login
  [ "$(nnote 'dkbo: CI 不知道')" -eq 1 ]; [ "$(told)" -eq 0 ]; [ "$(nauth)" -eq 0 ]
}
@test "AC5 監看: 不要求審查、沒有留言 → 待決項寫明；同一個 PR 已有未決的不重建" {
  prtask; fast; green; prj 1 "$H" -
  prwatch; until_ok ended dk/login; [ "$(nauth)" -eq 1 ]; [ "$(told)" -eq 0 ]
  run dk-pending list; [[ "$output" == *"[login] 合併 PR #7"*"此倉不要求審查，目前審查 0 則、未解決留言 0 則"*需要授權* ]] || { echo "$output"; false; }
  dk-ship pr-watch login --interval 0.2; until_ok ended dk/login; [ "$(nauth)" -eq 1 ]
}
@test "AC5 監看: 不要求審查、有未解決留言 → 通知領導，不建待決項" {
  prtask; fast; green; THR="open:$H:這裡會壞"$'\n'"done:$H:好了" prj 1 "$H" -
  prwatch; until_ok ended dk/login; until_ok told_once; [ "$(nauth)" -eq 0 ]
  grep -q '未解決留言 1 則.*dk-ship pr-findings login' "$TD/messages.log"; refute_grep 這裡會壞 "$TD/messages.log"
  run dk-ship; [[ "$output" == *"dk/login PR #7 ${H:0:7}"*"dk-ship pr-findings login"* ]]
}
@test "AC5 監看: APPROVED 且沒有未解決留言 → 待決項帶未解決留言數" {
  prtask; fast; green; REV="bob:APPROVED:$H" THR="done:$H:好了" prj 1 "$H" APPROVED
  prwatch; until_ok ended dk/login; [ "$(nauth)" -eq 1 ]; [ "$(told)" -eq 0 ]; [[ "$(dk-pending list)" == *"未解決留言 0 則"* ]]
}
@test "AC5 監看: APPROVED 但有未解決留言、或 CHANGES_REQUESTED → 通知領導" {
  prtask; fast; green; REV="bob:APPROVED:$H" THR="open:$H:還有" prj 1 "$H" APPROVED
  prwatch; until_ok ended dk/login; until_ok told_once; [ "$(nauth)" -eq 0 ]
  : > "$TD/messages.log"; again; REV="bob:CHANGES_REQUESTED:$H" prj 1 "$H" CHANGES_REQUESTED
  dk-ship pr-watch login --interval 0.2; until_ok ended dk/login; until_ok told_once; [ "$(nauth)" -eq 0 ]
}
