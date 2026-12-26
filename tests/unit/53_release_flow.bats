load ../helpers
# tools/release 與 tools/pr-policy：在暫存的真 git 倉（bare 遠端＋master、beta）上跑整條發布流程。不連網、不碰真的倉。
setup() {
  T="$(mktemp -d)"; R="$T/r"; B="$T/remote.git"
  git init -q --bare "$B"; git init -q -b master "$R"; cd "$R"
  git config user.name t; git config user.email t@t; git remote add origin "$B"
  mkdir -p tools changes .dkbo tests/unit; cp "$REPO_ROOT"/tools/{release,pr-policy,changelog-release} tools/
  echo 0.22.0 > .dkbo/VERSION; echo 說明 > changes/README.md; echo v1 > app.txt
  printf 'VER=v0.22.0\nherdr 0.22.0 不動\n' | tee README.md README.en.md > .dkbo/README.md
  printf '# Changelog\n\n## 0.22.0 — 2026-12-25\n\n- feat(a): 甲\n- 測試：10 bats（+1；x）\n' > CHANGELOG.md
  git add -A; git commit -qm base; git tag -a -m x v0.22.0; git branch beta; git push -q origin master beta v0.22.0
}
teardown() { cd /; rm -rf "$T"; }
frag() { echo "- $2: $3" > "changes/2026-12-25-chore-$1.md"; echo "$1" > "$1.txt"; git add -A; git commit -qm "$1"; }
on() { git fetch -q origin; git checkout -q -B "$1" "origin/$1"; }
rel() { tools/release "$@"; }
publish_master() { # 模擬 publish.yml 的 stable
  local v; on master; v=$(cat .dkbo/VERSION); rel notes "$v" >/dev/null; git tag -a -m x "v$v"
}
merge_to_master() { git checkout -q master; git merge -q --no-ff -m "merge $1" "$1"; git push -q origin master; publish_master; }

@test "next：feat 升中間位、只有 fix 升最後一位、沒有小檔不印" {
  [ -z "$(rel next)" ]; [ -z "$(rel next-beta)" ]
  frag a 'fix(x)' 修; [ "$(rel next)" = 0.22.1 ]
  frag b 'feat(x)' 加; [ "$(rel next)" = 0.23.0 ]
}
@test "beta：版號只在 tag 的 commit，beta 分支不動；連出兩個會遞增，照數字排" {
  git checkout -q beta; frag b 'feat(x)' 加; local h; h=$(git rev-parse beta)
  [ "$(rel beta --tests 11 --notes "$T/n")" = 0.23.0-beta.1 ]; grep -q '^- feat(x): 加$' "$T/n"
  [ "$(git rev-parse beta)" = "$h" ]; [ "$(git show v0.23.0-beta.1:.dkbo/VERSION)" = 0.23.0-beta.1 ]; [ "$(git show beta:.dkbo/VERSION)" = 0.22.0 ]
  git show v0.23.0-beta.1:changes/2026-12-25-chore-b.md >/dev/null
  git checkout -q beta; [ "$(rel next-beta)" = 0.23.0-beta.2 ]
  git tag v0.23.0-beta.9; git tag v0.23.0-beta.10; [ "$(rel next-beta)" = 0.23.0-beta.11 ]
}
@test "beta：沒有小檔就什麼都不做" {
  git checkout -q beta; run rel beta --tests 11 --notes "$T/n"; [ "$status" -eq 0 ]; [ -z "$output" ]; [ "$(git symbolic-ref --short HEAD)" = beta ]
}
@test "prepare：開 release 分支，升 VERSION 與 README（herdr 那行不動）、合成 CHANGELOG、清掉小檔" {
  git checkout -q beta; frag b 'feat(x)' 加
  [ "$(rel prepare --tests 11 2>/dev/null)" = 0.23.0 ]; [ "$(git symbolic-ref --short HEAD)" = release/0.23.0 ]
  [ "$(cat .dkbo/VERSION)" = 0.23.0 ]; for f in README.md README.en.md .dkbo/README.md; do grep -qx VER=v0.23.0 "$f"; grep -qx 'herdr 0.22.0 不動' "$f"; done
  [[ "$(rel notes 0.23.0)" == "- feat(x): 加"* ]]; [ "$(ls changes)" = README.md ]; [ -z "$(git status --porcelain)" ]
}
@test "整條走一遍：beta → 正式版 → 自動合回；期間進 beta 的新東西留著，下一個 beta 接新版號" {
  git checkout -q beta; frag b 'feat(x)' 加; git push -q origin beta
  rel prepare --tests 11 >/dev/null 2>&1
  on beta; frag c 'fix(y)' 晚到; git push -q origin beta
  merge_to_master release/0.23.0
  [ "$(rel sync)" = pushed ]; on beta
  [ "$(cat .dkbo/VERSION)" = 0.23.0 ]; [ -f c.txt ]; [ "$(ls changes)" = "2026-12-25-chore-c.md
README.md" ]; [ "$(rel next-beta)" = 0.23.1-beta.1 ]; [ "$(rel sync)" = none ]
}
@test "hotfix：合進 master 後自動回到 beta，beta 上還沒發布的功能與小檔都在" {
  git checkout -q beta; frag b 'feat(x)' 加; git push -q origin beta
  git checkout -q -b hotfix/crash master; echo 修好 > app.txt; frag crash 'fix(z)' 當機
  [ "$(rel prepare --hotfix --tests 11 2>/dev/null)" = 0.22.1 ]; merge_to_master release/0.22.1
  [ ! -e b.txt ]; [ "$(rel sync)" = pushed ]; on beta
  [ "$(cat app.txt)" = 修好 ]; [ -f b.txt ]; [ -f changes/2026-12-25-chore-b.md ]; [ ! -e changes/2026-12-25-chore-crash.md ]
  [ "$(cat .dkbo/VERSION)" = 0.22.1 ]; [ "$(rel next-beta)" = 0.23.0-beta.1 ]
}
@test "hotfix 帶新功能 → 報錯，不留分支" {
  git checkout -q -b hotfix/x master; frag x 'feat(z)' 新功能
  run rel prepare --hotfix --tests 11; [ "$status" -eq 1 ]; [[ "$output" == *新功能* ]]; refute git rev-parse -q --verify release/0.22.1
}
@test "sync 有衝突或推不上去 → exit 3，beta 不變，工作樹乾淨" {
  git checkout -q beta; echo 甲 > app.txt; git commit -qam 甲; git push -q origin beta
  git checkout -q master; echo 乙 > app.txt; git commit -qam 乙; git push -q origin master
  local h; h=$(git --git-dir="$B" rev-parse beta); run rel sync; [ "$status" -eq 3 ]; [[ "$output" == *衝突* ]]
  [ "$(git --git-dir="$B" rev-parse beta)" = "$h" ]; [ -z "$(git status --porcelain)" ]
  git checkout -q beta; echo 乙 > app.txt; git commit -qam 同; git push -q origin beta; h=$(git rev-parse beta)
  printf '#!/bin/sh\nexit 1\n' > "$B/hooks/pre-receive"; chmod +x "$B/hooks/pre-receive"
  run rel sync; [ "$status" -eq 3 ]; [ "$(git --git-dir="$B" rev-parse beta)" = "$h" ]
}
@test "同一版已發布但分支沒接上 → 報錯，不重複出版號" {
  git checkout -q beta; frag a 'fix(x)' 修; git tag v0.22.1; run rel next; [ "$status" -eq 1 ]; [[ "$output" == *已經發布過* ]]
}
@test "pr-policy：master 只收 release/；beta 要小檔、不得改版號；fork 冒名 sync/、release/ 無效" {
  local b; b=$(git rev-parse master); git checkout -q -b w; pol() { run tools/pr-policy "$1" "$2" "$b"; }
  echo x > x; git add x; git commit -qm x
  pol beta w; [ "$status" -eq 1 ]; [[ "$output" == *小檔* ]]
  pol beta sync/master-1; [ "$status" -eq 0 ]; pol beta fork:sync/master-1; [ "$status" -eq 1 ]
  frag x 'fix(x)' 修; pol beta w; [ "$status" -eq 0 ]
  pol master w; [ "$status" -eq 1 ]; pol master release/0.22.1; [ "$status" -eq 0 ]; pol master fork:release/0.22.1; [ "$status" -eq 1 ]
  echo 9.9.9 > .dkbo/VERSION; git commit -qam v; pol beta w; [ "$status" -eq 1 ]; [[ "$output" == *VERSION* ]]
  git reset -q --hard "$b"; mkdir -p .dkbo/tasks; echo m > .dkbo/tasks/INDEX.md; git add -A; git commit -qm m; pol beta w; [ "$status" -eq 0 ]
}
