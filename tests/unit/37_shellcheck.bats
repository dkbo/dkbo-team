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
  ( cd "$REPO_ROOT" && printf '%s\n' .dkbo/bin/* .dkbo/lib/*.sh .dkbo/install.sh .dkbo/kinds/*.sh .dkbo/hooks/dk-guard .dkbo/hooks/dk-session tools/changelog-release tools/release tools/pr-policy tools/ci-dedupe tests/run.sh )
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
  grep -qx '.dkbo/hooks/dk-session' <<< "$t"
  grep -qx '.dkbo/lib/boss-seat.sh' <<< "$t"; grep -qx '.dkbo/bin/dk-boss' <<< "$t"
  echo "$t" | grep -qx 'tools/changelog-release'
  grep -qx 'tools/ci-dedupe' <<< "$t"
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

# ci.yml 的 test job：失敗時把紅掉的測試名稱印成公開註記（未登入也看得到）。下面三條把那個步驟的腳本取出來實跑。
ci_test_job() { sed -n '/^  test:$/,/^  shellcheck:$/p' "$REPO_ROOT/.github/workflows/ci.yml"; }
# test job 有好幾個步驟，只取跑測試的那一個（id: bats）；它的內容必須真的是 tests/run.sh，且整個 job 只有它在跑。
ci_bats_step() {
  [ "$(ci_test_job | grep -vE '^ *#' | grep -c 'tests/run\.sh')" -eq 1 ] || { echo "test job 要剛好一處跑 tests/run.sh" >&2; return 1; }
  ci_test_job | awk '/^      - / { on = ($0 == "      - id: bats") } on' | grep -vE '^      #'
}
ci_test_script() {
  ci_bats_step | awk '
    /^      (- |  )run: \|$/ { blk = 1; next }
    /^      (- |  )run: / { sub(/^      (- |  )run: /, ""); print; next }
    blk && (/^          / || /^$/) { sub(/^          /, ""); print; next }
    { blk = 0 }'
}
# 在暫存目錄放替身 tests/run.sh（內容讀 stdin），從那裡用與 GitHub runner 相同的旗標跑該步驟；
# stdout、stderr、退出碼分別落在 $CI_DIR/out、$CI_DIR/err、$CI_RC。
run_ci_test_step() {
  local sh flags
  CI_DIR="$BATS_TEST_TMPDIR/ci"
  mkdir -p "$CI_DIR/tests"
  { echo '#!/usr/bin/env bash'; cat; } > "$CI_DIR/tests/run.sh"
  chmod +x "$CI_DIR/tests/run.sh"
  ci_test_script > "$CI_DIR/step.sh"
  [ -s "$CI_DIR/step.sh" ]
  grep -q 'tests/run\.sh' "$CI_DIR/step.sh"
  sh=$(ci_bats_step | sed -nE 's/^      (- |  )shell: //p')
  case $sh in
    '') flags=(-e) ;;
    bash) flags=(--noprofile --norc -eo pipefail) ;;
    *) echo "沒處理的 shell：$sh"; return 1 ;;
  esac
  CI_RC=0
  ( cd "$CI_DIR" && TMPDIR="$CI_DIR" bash "${flags[@]}" step.sh > out 2> err ) || CI_RC=$?
}

@test "ci.yml 的測試步驟：紅的測試名稱印成一行 ::error::（% 轉 %25、明細行不算），退出碼照傳" {
  run_ci_test_step <<'STUB'
printf '%s\n' '1..2' 'ok 1 綠的' 'not ok 2 紅的 100% 重現' '# not ok 9 明細'
exit 1
STUB
  [ "$CI_RC" -eq 1 ]
  [ "$(grep -c '^::error::' "$CI_DIR/out")" -eq 1 ]
  grep -qx '::error::紅的 100%25 重現' "$CI_DIR/out"
}

@test "ci.yml 的測試步驟：沒跑完整的檔也印 ::error::，排在紅的前面，退出碼照傳" {
  run_ci_test_step <<'STUB'
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do echo "not ok $i 第 $i 條"; done
echo '# 不完整：tests/unit/x.bats：bats 退出碼 137（當掉或被砍）（應跑 3 條、拿到 1 條）'
exit 3
STUB
  [ "$CI_RC" -eq 3 ]
  [ "$(grep '^::error::' "$CI_DIR/out" | head -1)" = '::error::不完整：tests/unit/x.bats：bats 退出碼 137（當掉或被砍）（應跑 3 條、拿到 1 條）' ]
  [ "$(grep -c '^::error::' "$CI_DIR/out")" -eq 11 ]
}

@test "ci.yml 的測試步驟：紅 11 條以上只印 10 行 ::error::" {
  run_ci_test_step <<'STUB'
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do echo "not ok $i 第 $i 條"; done
exit 1
STUB
  [ "$CI_RC" -eq 1 ]
  [ "$(grep -c '^::error::' "$CI_DIR/out")" -eq 10 ]
}

@test "ci.yml 的測試步驟：全綠時沒有 ::error::、輸出逐字相同、退出碼 0" {
  # 分兩批印（中間停一下）：真的 bats 就是這樣，Ubuntu 26 的 uutils tee 遇到這種輸入會截掉後面。
  run_ci_test_step <<'STUB'
echo '1..2'
sleep 1
printf '%s\n' 'ok 1 綠的 100%' 'ok 2 也綠 # skip 沒裝'
echo '警告走 stderr' >&2
STUB
  [ "$CI_RC" -eq 0 ]
  "$CI_DIR/tests/run.sh" > "$CI_DIR/want.out" 2> "$CI_DIR/want.err"
  cmp "$CI_DIR/want.out" "$CI_DIR/out"
  cmp "$CI_DIR/want.err" "$CI_DIR/err"
  refute_grep '::error::' "$CI_DIR/out"
}
