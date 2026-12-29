load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }
# beta（x.y.z-beta.N）只升 .dkbo/VERSION：README 的安裝版本與 CHANGELOG 首節留在上一個正式版。
top_release() { grep -m1 -oE '^## [0-9]+\.[0-9]+\.[0-9]+' "$REPO_ROOT/CHANGELOG.md" | awk '{print $2}'; }

@test "VERSION is semver and dk-version prints it" {
  v=$(cat "$DK_ROOT/VERSION"); [[ "$v" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-beta\.[1-9][0-9]*)?$ ]]
  run dk-version; [ "$status" -eq 0 ]; [ "$output" = "dkbo $v" ]
}
@test "every dkbo version string in the READMEs matches .dkbo/VERSION" {
  v=$(tr -d '[:space:]' < "$REPO_ROOT/.dkbo/VERSION"); n=0
  case "$v" in *-beta.*) v=$(top_release);; esac
  for f in README.md README.en.md .dkbo/README.md; do
    # herdr 有自己的版號；2.1.277／281／285／292 是 Claude Code 的版號（直讀 AGENTS.md 的門檻與外掛改名、子代理模式的最低版本），都不是 dkbo 的
    found=$(grep -vF herdr "$REPO_ROOT/$f" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | grep -vxE '2\.1\.(277|281|285|292)' || true)
    [ -n "$found" ] || { echo "no version string in $f"; false; }
    while IFS= read -r got; do
      [ "$got" = "$v" ] || { echo "$f: '$got' != .dkbo/VERSION '$v'"; false; }
      n=$((n+1))
    done <<< "$found"
  done
  # 版本行 ×2、install.sh 與 dk-version 的範例輸出（安裝與更新指令抓 master＝最新正式版，不寫版號）。加減一處請一起改這個數字。
  [ "$n" -eq 4 ] || { echo "expected 4 version strings across the three READMEs, found $n"; false; }
}
@test "READMEs 引用的 herdr 版號都等於 lib/common.sh 的 DK_HERDR_MIN" {
  min=$(sed -n 's/^DK_HERDR_MIN="\([0-9.]*\)".*/\1/p' "$REPO_ROOT/.dkbo/lib/common.sh"); n=0
  [ -n "$min" ] || { echo "找不到 DK_HERDR_MIN"; false; }
  for f in README.md README.en.md .dkbo/README.md; do
    found=$(grep -oE 'herdr[^0-9]*[0-9]+\.[0-9]+\.[0-9]+' "$REPO_ROOT/$f" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' || true)
    [ -n "$found" ] || { echo "no herdr version string in $f"; false; }
    while IFS= read -r got; do
      [ "$got" = "$min" ] || { echo "$f: herdr '$got' != DK_HERDR_MIN '$min'"; false; }
      n=$((n+1))
    done <<< "$found"
  done
  # 0.9.1 的 docs 那條把六處 herdr 版號（手冊拆出去後這三份剩五處）誤標成 dkbo 的版號。數字寫死在這裡，少一處或多一處都要有人回來看。
  [ "$n" -eq 5 ] || { echo "expected 5 herdr version strings across the three READMEs, found $n"; false; }
}
@test "dk-version tolerates a missing VERSION file" {
  rm "$DK_ROOT/VERSION"; run dk-version; [ "$status" -eq 0 ]; [ "$output" = "dkbo unknown" ]
}
@test "the newest CHANGELOG section matches .dkbo/VERSION" {
  v=$(tr -d '[:space:]' < "$REPO_ROOT/.dkbo/VERSION")
  top=$(top_release)
  case "$v" in *-beta.*) . "$DK_ROOT/lib/common.sh"; refute dk_release_ge "$top" "$v"; return 0;; esac   # 正式版已出就不該還是 beta
  [ "$top" = "$v" ] || { echo "CHANGELOG top is '$top' but .dkbo/VERSION is '$v'"; false; }
}
@test "CHANGELOG 首節有變更條目與實跑的測試條數" {
  sec=$(awk '/^## [0-9]/{n++} n==1' "$REPO_ROOT/CHANGELOG.md")
  grep -qE '^- (feat|fix|docs|refactor|test|chore|perf)(\(|:)' <<< "$sec" || { echo "CHANGELOG 首節沒有任何變更條目"; false; }
  # 測試條數是實跑值，不留 N 佔位
  grep -qE '^- 測試：[0-9]+ bats（\+[0-9]+；' <<< "$sec" || { echo "CHANGELOG 首節測試條數仍是佔位"; false; }
}
