load ../helpers
# tests/run.sh --jobs：並行跑最怕「綠著少測」，所以反例比正例多。
# 在暫存目錄放一份 run.sh 與幾個小測試檔，bats 用本倉那一份（連結過去）。
setup() {
  local v
  for v in ${!BATS_@}; do case "$v" in BATS_TEST_TMPDIR) ;; *) export -n "${v?}";; esac; done   # 裡面那層 bats 不能看到外層的
  R="$BATS_TEST_TMPDIR/r"; mkdir -p "$R/tests/unit" "$R/tests/lib"
  cp "$REPO_ROOT/tests/run.sh" "$R/tests/"
  ln -s "$REPO_ROOT/tests/lib/bats-core" "$R/tests/lib/bats-core"
}
mk() { # 檔名（不含 .bats） 測試本體…：一個參數一條
  local f="$R/tests/unit/$1.bats" i=0 b
  shift; : > "$f"
  for b in "$@"; do i=$((i + 1)); printf '@test "%s-%s" {\n  %s\n}\n' "$(basename "$f" .bats)" "$i" "$b" >> "$f"; done
}
jobs_run() { run env -u TESTS_FILE_TIMEOUT "$R/tests/run.sh" --jobs "$@"; echo "status=$status"; echo "$output"; }
line() { grep -qxF -- "$1" <<< "$output"; }

@test "--jobs：全綠 exit 0；TAP 編號連續、1..N 一行、每檔的行不互相穿插、有彙總" {
  local f
  for f in a b c d e; do mk "$f" 'sleep 0.2; true' 'echo "# x" ; true' true; done
  jobs_run 3
  [ "$status" -eq 0 ]
  [ "$(grep -cx '1\.\.15' <<< "$output")" = 1 ]
  [ "$(grep -E '^ok [0-9]+ ' <<< "$output" | awk '{print $2}' | tr '\n' ' ')" = "$(seq 1 15 | tr '\n' ' ')" ]
  # 一個檔的三條連在一起，後面接它自己的檔案行
  for f in a b c d e; do
    [ "$(grep -E "^ok [0-9]+ $f-|^# tests/unit/$f.bats：" <<< "$output" | wc -l)" = 4 ]
    grep -A3 -E "^ok [0-9]+ $f-1$" <<< "$output" | tail -1 | grep -qF "# tests/unit/$f.bats：3 條"
  done
  grep -qF '# 彙總：應跑 15 條，通過 15（含跳過 0）、不過 0；5 個檔' <<< "$output"
}
@test "--jobs：真的同時跑" {
  mk a 'touch "$BATS_TEST_DIRNAME/a.on"; for _ in $(seq 50); do [ -e "$BATS_TEST_DIRNAME/b.on" ] && return 0; sleep 0.1; done; false'
  mk b 'touch "$BATS_TEST_DIRNAME/b.on"; for _ in $(seq 50); do [ -e "$BATS_TEST_DIRNAME/a.on" ] && return 0; sleep 0.1; done; false'
  jobs_run 2; [ "$status" -eq 0 ]
}
@test "--jobs：有紅的 exit 1，彙總列出檔與名稱，堆疊行照印" {
  mk a true false; mk b true; mk c 'skip 不跑'
  jobs_run 2
  [ "$status" -eq 1 ]
  grep -qE '^not ok [0-9]+ a-2$' <<< "$output"
  grep -qE 'in test file .*a\.bats, line' <<< "$output"
  line '# 紅：tests/unit/a.bats: a-2'
  grep -qF '# 彙總：應跑 4 條，通過 3（含跳過 1）、不過 1' <<< "$output"
  refute_grep '# 不完整' <<< "$output"
}
@test "--jobs：某個 bats 行程中途死掉 → 非 0、指名那個檔，其他檔照跑完" {
  mk a true 'kill -KILL "$(ps -o ppid= -p "$BATS_ROOT_PID" | tr -d " ")" 2>/dev/null; kill -KILL "$BATS_ROOT_PID"; sleep 5' true
  mk b true true
  jobs_run 2
  [ "$status" -eq 3 ]
  grep -qE '^# 不完整：tests/unit/a\.bats：' <<< "$output"
  grep -qE '^ok [0-9]+ b-2$' <<< "$output"
  refute_grep '^# 不完整：tests/unit/b' <<< "$output"
}
@test "--jobs：少幾條結果就算 bats 退出 0 也是紅的；多印的假 ok 行補不回來" {
  # 假的 bats：--count 說 3 條，實際只印 2 條就正常退出
  rm "$R/tests/lib/bats-core"; mkdir -p "$R/tests/lib/bats-core/bin"
  cat > "$R/tests/lib/bats-core/bin/bats" <<'S'
#!/usr/bin/env bash
[ "$1" != --count ] || { echo 3; exit 0; }
case "$1" in
  *short*) printf '1..3\nok 1 甲\nok 2 乙\n';;
  *dup*) printf '1..3\nok 1 甲\nok 1 甲\nok 2 乙\n';;
  *plan*) printf '1..2\nok 1 甲\nok 2 乙\n';;
  *silent*) :;;
  *rc1*) printf '1..3\nok 1 甲\nok 2 乙\nok 3 丙\n'; exit 1;;
  *) printf '1..3\nok 1 甲\nok 2 乙\nok 3 丙\n';;
esac
S
  chmod +x "$R/tests/lib/bats-core/bin/bats"
  local f
  for f in short dup plan silent rc1; do
    rm -f "$R"/tests/unit/*; mk "$f" true; mk good true
    echo "# $f"; jobs_run 2; [ "$status" -eq 3 ]; grep -qF "# 不完整：tests/unit/$f.bats：" <<< "$output"
  done
  rm -f "$R"/tests/unit/*; mk good true; jobs_run 2; [ "$status" -eq 0 ]
}
@test "--jobs：逾時的檔紅、被收掉，不會等它" {
  mk a 'sleep 37.3'; mk b true
  local t0=$SECONDS
  run env TESTS_FILE_TIMEOUT=2 "$R/tests/run.sh" --jobs 2
  echo "$output"
  [ "$status" -eq 3 ]
  grep -qF '# 不完整：tests/unit/a.bats：超過 2 秒逾時' <<< "$output"
  [ $((SECONDS - t0)) -lt 30 ]
  refute pgrep -f 'sleep 37\.3'
}
@test "--jobs：沒有測試的檔、語法壞掉的檔都是紅的" {
  mk good true; : > "$R/tests/unit/empty.bats"
  jobs_run 2; [ "$status" -eq 3 ]; grep -qF '# 不完整：tests/unit/empty.bats：' <<< "$output"
  rm "$R/tests/unit/empty.bats"; printf '@test "x" {\n  if\n}\n' > "$R/tests/unit/broken.bats"
  jobs_run 2; [ "$status" -ne 0 ]; grep -qF 'tests/unit/broken.bats' <<< "$output"
}
@test "--jobs：參數不對 exit 2；bats 參數不收、檔不存在不收" {
  local a
  mk a true
  for a in 0 '' x 100; do jobs_run "$a"; [ "$status" -eq 2 ]; done
  jobs_run 2 -f a; [ "$status" -eq 2 ]
  jobs_run 2 tests/unit/nope.bats; [ "$status" -eq 2 ]
  run "$R/tests/run.sh" --record; [ "$status" -eq 2 ]
  run env TESTS_FILE_TIMEOUT=abc "$R/tests/run.sh" --jobs 2; [ "$status" -eq 2 ]
}
@test "--jobs：只跑指名的檔；搭 --shard 時各份合起來每條剛好一次" {
  local i out=''
  for i in a b c d e f g h i j; do mk "$i" true true; done
  jobs_run 2 tests/unit/c.bats; [ "$status" -eq 0 ]; grep -qF '應跑 2 條' <<< "$output"
  for i in 1 2 3 4 5 6 7 8; do
    run "$R/tests/run.sh" --shard "$i/8" --jobs 2; [ "$status" -eq 0 ]
    out+=$(grep -E '^ok ' <<< "$output" | awk '{print $3}')$'\n'
  done
  [ "$(grep . <<< "$out" | LC_ALL=C sort)" = "$(for i in a b c d e f g h i j; do echo "$i-1"; echo "$i-2"; done | LC_ALL=C sort)" ]
}
@test "--jobs：bats-core 只下載一次，下載好才起跑" {
  rm "$R/tests/lib/bats-core"
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cat > "$BATS_TEST_TMPDIR/bin/git" <<S
#!/usr/bin/env bash
[ "\$1" = clone ] || exec "$(command -v git)" "\$@"
echo clone >> "$BATS_TEST_TMPDIR/clones"; sleep 0.5
cp -r "$REPO_ROOT/tests/lib/bats-core" "\${!#}"
S
  chmod +x "$BATS_TEST_TMPDIR/bin/git"
  mk a true; mk b true; mk c true
  run env PATH="$BATS_TEST_TMPDIR/bin:$PATH" "$R/tests/run.sh" --jobs 3
  echo "$output"
  [ "$status" -eq 0 ]; [ "$(grep -c . "$BATS_TEST_TMPDIR/clones")" = 1 ]
}
@test "秒數表：照秒數分份、久的先跑；沒記錄的檔照 @test 數估，不會漏" {
  local i
  mk big true; mk s1 true; mk s2 true; mk s3 true; mk new true true true
  printf '# 註解\ntests/unit/big.bats 90\ntests/unit/s1.bats 30\ntests/unit/s2.bats 30\ntests/unit/s3.bats 30\ntests/unit/gone.bats 500\n壞行\n' > "$R/tests/durations.tsv"
  diff <(for i in 1 2; do "$R/tests/run.sh" --shard "$i/2" --list; done | LC_ALL=C sort) \
       <(cd "$R" && printf '%s\n' tests/unit/*.bats | LC_ALL=C sort)
  # new 沒紀錄：3 條 × 平均 45 秒＝135，比 big 的 90 久；第 1 份只放得下 new 和最後一個 30 秒的
  [ "$("$R/tests/run.sh" --shard 1/2 --list | tr '\n' ' ')" = 'tests/unit/new.bats tests/unit/s3.bats ' ]
  jobs_run 1; [ "$status" -eq 0 ]
  [ "$(grep -E '^# tests/unit/' <<< "$output" | head -2 | sed 's/：.*//' | tr '\n' ' ')" = '# tests/unit/new.bats # tests/unit/big.bats ' ]
}
@test "--record：寫回實際秒數，沒跑到的舊值保留、不存在的檔拿掉；有檔沒跑完整就不寫" {
  mk a 'sleep 1.2'; mk b true
  printf 'tests/unit/b.bats 77\ntests/unit/gone.bats 5\n' > "$R/tests/durations.tsv"
  jobs_run 2 --record tests/unit/a.bats; [ "$status" -eq 0 ]
  grep -qE '^tests/unit/a\.bats [1-9]' "$R/tests/durations.tsv"
  grep -qx 'tests/unit/b.bats 77' "$R/tests/durations.tsv"
  refute_grep gone "$R/tests/durations.tsv"
  local w
  for w in tests/unit/ ./tests/unit "$(cd "$R" && pwd)/tests/unit/a.bats"; do
    jobs_run 2 --record "$w"; [ "$status" -eq 0 ]
    refute_grep -vE '^(#|tests/unit/[ab]\.bats [0-9]+$)' "$R/tests/durations.tsv"
  done
  printf 'tests/unit/b.bats 77\n' > "$R/tests/durations.tsv"; jobs_run 2 --record tests/unit/a.bats
  cp "$R/tests/durations.tsv" "$BATS_TEST_TMPDIR/before"
  : > "$R/tests/unit/empty.bats"
  jobs_run 2 --record; [ "$status" -eq 3 ]; cmp "$BATS_TEST_TMPDIR/before" "$R/tests/durations.tsv"
}
@test "秒數表：版控裡的每一行都是「檔 秒數」" {
  refute_grep -vE '^(#|tests/unit/[A-Za-z0-9_]+\.bats [1-9][0-9]*$)' "$REPO_ROOT/tests/durations.tsv"
}
@test "--jobs 的輸出 known-red 認得（並行版可以直接當 DK_TEST_CMD）；沒跑完整的退出 3，不會被放行" {
  mk a true false; mk b true
  local rc=0
  "$R/tests/run.sh" --jobs 2 > "$BATS_TEST_TMPDIR/out" 2>/dev/null || rc=$?
  . "$REPO_ROOT/.dkbo/lib/known-red.sh"
  dk_kr_parse "$BATS_TEST_TMPDIR/out" "$rc" "$R" || { echo "$KR_WHY"; cat "$BATS_TEST_TMPDIR/out"; false; }
  [ "$KR_RED" = $'tests/unit/a.bats\ta-2' ]; [ "$KR_GREEN" = 2 ]
  : > "$R/tests/unit/empty.bats"; rc=0
  "$R/tests/run.sh" --jobs 2 > "$BATS_TEST_TMPDIR/out" 2>/dev/null || rc=$?
  refute dk_kr_parse "$BATS_TEST_TMPDIR/out" "$rc" "$R"
}
@test "不帶 --jobs：參數原樣交給 bats，一次 exec，不印彙總" {
  mk a true false
  run "$R/tests/run.sh" tests/unit/a.bats -f a-1
  [ "$status" -eq 0 ]; [ "$output" = $'1..1\nok 1 a-1' ]
}
