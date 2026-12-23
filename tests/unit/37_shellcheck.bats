load ../helpers
# shellcheck 零警告是全域約束，但過去只靠人記得另外跑。這一檔把它收進 tests/run.sh 的完整套件。
# 不必 setup_project：shellcheck 只讀檔，不碰 herdr、不 source common.sh。
# skip 不放 setup：最後那條只讀檔，沒裝 shellcheck 也要跑。
need_shellcheck() {
  command -v shellcheck >/dev/null 2>&1 || skip "shellcheck 未安裝，跳過（CI 與開發機請裝）"
}

# 檔案集合只寫這一處（同全域約束那一行）。相對 REPO_ROOT 展開；沒命中的 glob 會原樣留下，
# 由 sc_run 交給 shellcheck 報「不存在」—— 不會靜悄悄少掃一類檔。
sc_targets() {
  ( cd "$REPO_ROOT" && printf '%s\n' .dkbo/bin/* .dkbo/lib/*.sh .dkbo/install.sh .dkbo/kinds/*.sh .dkbo/hooks/dk-guard tools/changelog-release tests/run.sh )
}
# ②③ 共用的呼叫：零警告回 0，否則回非零並把 shellcheck 原文印出來（bats 失敗時會顯示）。
sc_run() { # FILE…（相對 REPO_ROOT 或絕對路徑）
  ( cd "$REPO_ROOT" && shellcheck "$@" )
}

@test "全域約束的檔案集合 shellcheck 零警告" {
  need_shellcheck
  local files=() f
  while IFS= read -r f; do files+=("$f"); done < <(sc_targets)
  [ "${#files[@]}" -gt 5 ]
  run sc_run "${files[@]}"
  [ "$status" -eq 0 ] || { echo "$output"; false; }
}

@test "檔案集合涵蓋 bin、lib、install.sh、kinds、hooks/dk-guard 與 tests/run.sh" {
  need_shellcheck
  local t; t=$(sc_targets)
  echo "$t" | grep -qx '.dkbo/bin/dk-msg'
  echo "$t" | grep -qx '.dkbo/lib/common.sh'
  echo "$t" | grep -qx '.dkbo/install.sh'
  echo "$t" | grep -q '^\.dkbo/kinds/.*\.sh$'
  echo "$t" | grep -qx '.dkbo/hooks/dk-guard'
  echo "$t" | grep -qx 'tools/changelog-release'
  echo "$t" | grep -qx 'tests/run.sh'
}

@test "自我驗證：同一個 sc_run 對含 SC2086（未加引號的 \$x）的腳本回非零、印出原文" {
  need_shellcheck
  local t; t=$(mktemp)
  printf '#!/usr/bin/env bash\nx="a b"\necho $x\n' > "$t"
  run sc_run "$t"
  rm -f "$t"
  [ "$status" -ne 0 ]
  [[ "$output" == *SC2086* ]]
}

# ci.yml 的 shellcheck 指令是另一份手寫清單；漏列一個檔，本機綠而 CI 少掃。
@test "ci.yml 的 shellcheck 清單與 sc_targets 同一個集合" {
  local line ci want
  line=$(sed -nE 's/^[[:space:]]*(- )?run: shellcheck //p' "$REPO_ROOT/.github/workflows/ci.yml" | grep -v '^--version')
  [ -n "$line" ]
  [ "$(wc -l <<< "$line")" -eq 1 ]
  ci=$(cd "$REPO_ROOT" && printf '%s\n' $line | LC_ALL=C sort)   # 不加引號：就是要分詞並展開 glob
  want=$(sc_targets | LC_ALL=C sort)
  [ "$ci" = "$want" ] || { echo "sc_targets（<）與 ci.yml（>）不一致："; diff <(echo "$want") <(echo "$ci"); false; }
}

# README「開發與測試」的指令是再一份手寫清單（中英各一）。
@test "README.md 與 README.en.md 的 shellcheck 清單與 sc_targets 同一個集合" {
  local f line got want
  want=$(sc_targets | LC_ALL=C sort)
  for f in README.md README.en.md; do
    line=$(sed -nE 's/^shellcheck (\.dkbo\/[^#]*)(#.*)?$/\1/p' "$REPO_ROOT/$f")
    [ -n "$line" ]
    [ "$(wc -l <<< "$line")" -eq 1 ]
    got=$(cd "$REPO_ROOT" && printf '%s\n' $line | LC_ALL=C sort)   # 不加引號：就是要分詞並展開 glob
    [ "$got" = "$want" ] || { echo "sc_targets（<）與 $f（>）不一致："; diff <(echo "$want") <(echo "$got"); false; }
  done
}
