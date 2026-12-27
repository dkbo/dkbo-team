#!/usr/bin/env bash
# tests/run.sh [bats 參數…] — 不帶參數跑整套 tests/unit。
# tests/run.sh [--changed <base>] [--shard I/N] [--list] [--jobs N [--record]] [測試檔…]
#   --jobs N          同時跑 N 個 bats，一個行程一個測試檔，久的先跑。每檔跑完才整段印出（TAP，全部重新編號），
#                     最後印彙總。退出碼：0 全綠且條數齊；1 只有測試紅；3 有檔案當掉、逾時或條數對不上。
#                     只收測試檔或資料夾，不收 bats 參數。每檔上限 TESTS_FILE_TIMEOUT 秒（預設 900）。
#   --record          跑完把各檔實際秒數寫回 tests/durations.tsv（要搭 --jobs；有檔案沒跑完整就不寫）。
#   --shard I/N       只跑第 I 份（1..N）。以檔為單位，依 tests/durations.tsv 的秒數分配，N 份合起來剛好是全部；
#                     表裡沒有的檔照 @test 數估。
#   --changed <base>  精簡：只跑固定的快速檢查，加上跟 <base>...HEAD、還沒 commit 與未追蹤的改動有關的測試檔。
#   --list            只印檔名，不跑。
set -euo pipefail
cd "$(dirname "$0")/.."

changed_files() { # <base>：印出要跑的測試檔
  local base="$1" diff dirty new f key pat b t libs
  libs=(tests/unit/*.bash); [ -f "${libs[0]}" ] || libs=()   # 拆檔共用的函式：提到被改檔的也要算
  diff=$(git -c core.quotePath=false diff --name-only --no-renames "$base...HEAD") || return 1
  # 本機結波是 commit 之前跑的；CI 的乾淨 checkout 這兩份是空的
  dirty=$(git -c core.quotePath=false diff --name-only --no-renames HEAD) || return 1
  new=$(git -c core.quotePath=false ls-files --others --exclude-standard) || return 1
  diff+=$'\n'$dirty$'\n'$new
  # 測試的共用底座動了，每一檔都有關
  if grep -qE '^tests/(helpers\.bash|run\.sh|stub/)' <<< "$diff"; then printf '%s\n' tests/unit/*.bats; return; fi
  {
    # 每次都跑，加起來不到一分鐘
    printf '%s\n' tests/unit/{00_harness,02_whoami,04_docs,14_install,21_version,24_portability,35_test_hygiene,40_guard,42_changelog_release,53_release_flow,54_shard,55_slim_records,61_run_jobs}.bats
    while IFS= read -r f; do
      case "$f" in
        ''|.dkbo/tasks/*|.dkbo/decisions.md|changes/*) continue;;
        tests/unit/*.bats|tests/unit/*.bash) if [ -f "$f" ]; then echo "$f"; fi; continue;;
        .dkbo/bin/*|.dkbo/lib/*|.dkbo/hooks/*|.dkbo/kinds/*|tools/*) key=${f##*/};;
        # 常被提到的設定與說明檔：很多測試只是在夾具裡寫自己的那一份，提到不等於有關。只選真的讀本倉這個檔的；
        # 漏掉的由 PR 的 CI 整套補上。
        .dkbo/settings.env) grep -lE 'REPO_ROOT[^ ]*settings\.env' tests/unit/*.bats ${libs[@]+"${libs[@]}"} || true; continue;;
        README*.md|*/README*.md|CHANGELOG.md|.dkbo/skills/*/SKILL.md|\
        .dkbo/PROTOCOL.md|.dkbo/SUBAGENTS.md|.dkbo/LEADER.md|.dkbo/PROJECT.md|.dkbo/CLOUD.md|.dkbo/status-schema.md)
          key=${f#.dkbo/}; printf '%s\n' tests/unit/25_docs_*.bats
          pat=${key//./\\.}
          grep -lE "(REPO_ROOT|DK_ROOT)[^ ]*$pat" tests/unit/*.bats ${libs[@]+"${libs[@]}"} || true
          # 檔名在 for 清單、下一行才用 "$REPO_ROOT/$f" 讀的寫法
          { grep -lE "^[[:space:]]*for [a-z_]+ in [^;]*$pat" tests/unit/*.bats ${libs[@]+"${libs[@]}"} || true; } |
            while IFS= read -r t; do grep -lE '(REPO_ROOT|DK_ROOT)\}?/[^ ]*\$' "$t" || true; done
          continue;;
        *.md) key=${f#.dkbo/}; printf '%s\n' tests/unit/25_docs_*.bats;;
        *) key=${f#.dkbo/};;
      esac
      grep -lF -- "$key" tests/unit/*.bats ${libs[@]+"${libs[@]}"} || true   # 提到這個檔的測試
    done <<< "$diff"
  } | while IFS= read -r f; do   # 拆檔整組跑：x.bats、x_b.bats、x.bash 任一個中了，兩半都選
    case "$f" in
      tests/unit/*.bats|tests/unit/*.bash) b=${f%.*}; b=${b%_b}; for t in "$b.bats" "${b}_b.bats"; do if [ -f "$t" ]; then echo "$t"; fi; done;;
      *) echo "$f";;
    esac
  done | LC_ALL=C sort -u
}

DURATIONS=tests/durations.tsv
BATS=tests/lib/bats-core/bin/bats

by_seconds() { # FILE…：印「秒數 檔」，久的在前。表裡沒有的檔＝@test 數 × 表裡各檔平均一條幾秒
  { grep -Hc '^@test ' "$@" /dev/null || [ $? = 1 ]; } | awk -F: -v table="$DURATIONS" '
    BEGIN { while ((getline line < table) > 0) { split(line, a, /[ \t]+/); if (a[2] ~ /^[0-9]+$/) sec[a[1]] = a[2] } }
    $1 == "/dev/null" { next }
    { file[++k] = $1; cnt[k] = $2; if ($1 in sec) { s += sec[$1]; c += $2 } }
    END { rate = (s > 0 && c > 0) ? s / c : 1
      for (i = 1; i <= k; i++) printf "%.1f %s\n", (file[i] in sec) ? sec[file[i]] : cnt[i] * rate, file[i] }' |
    LC_ALL=C sort -k1,1nr -k2,2
}

JOBS_TMP=''
jobs_cleanup() { # 中斷時把還在跑的 bats 整組收掉
  local p
  for p in $(jobs -p); do kill -TERM -- "-$p" 2>/dev/null || true; done
  rm -rf "$JOBS_TMP"
}

run_parallel() { # N FILE…
  local n=$1 limit=${TESTS_FILE_TIMEOUT:-900} to tmp i f c rc why next=0 total=0 printed=0 failed=0 skipped=0 bad=0
  local seen reds skips broken plan
  local -a jfiles=() want=() pid=() t0=() took=() incomplete=()
  shift
  [[ "$limit" =~ ^[1-9][0-9]*$ ]] || { echo "tests/run.sh: TESTS_FILE_TIMEOUT 要正整數，收到 '$limit'" >&2; exit 2; }
  f=$(by_seconds "$@")
  mapfile -t jfiles < <(printf '%s\n' "$f" | cut -d' ' -f2-)
  to=$(command -v timeout || command -v gtimeout || true)
  [ -n "$to" ] || echo "tests/run.sh: 找不到 timeout，卡住的測試檔不會被中斷" >&2
  # 應跑幾條先數好：之後少一條都算失敗
  for i in "${!jfiles[@]}"; do
    c=$("$BATS" --count "${jfiles[i]}") || c=0
    [[ "$c" =~ ^[0-9]+$ ]] || c=0
    want[i]=$c; total=$((total + c))
  done
  tmp=$(mktemp -d)
  JOBS_TMP=$tmp
  : > "$tmp/red"
  trap jobs_cleanup EXIT
  trap 'exit 130' INT; trap 'exit 143' TERM; trap 'exit 129' HUP
  echo "1..$total"
  while [ "$next" -lt "${#jfiles[@]}" ] || [ "${#pid[@]}" -gt 0 ]; do
    while [ "$next" -lt "${#jfiles[@]}" ] && [ "${#pid[@]}" -lt "$n" ]; do
      # set -m：各自一個行程群組（中斷時整組收掉），背景行程也不會忽略 INT
      set -m
      ${to:+"$to" -k 10 "$limit"} "$BATS" "${jfiles[next]}" > "$tmp/$next.out" 2> "$tmp/$next.err" < /dev/null &
      pid[next]=$!; t0[next]=$SECONDS
      set +m
      next=$((next + 1))
    done
    sleep 0.2
    for i in "${!pid[@]}"; do
      if kill -0 "${pid[i]}" 2>/dev/null; then continue; fi
      rc=0; wait "${pid[i]}" || rc=$?
      unset "pid[i]"
      f=${jfiles[i]}; took[i]=$((SECONDS - t0[i]))
      : > "$tmp/stat"
      awk -v off="$printed" -v file="$f" -v redlist="$tmp/red" -v stat="$tmp/stat" '
        /^1\.\.[0-9]+$/ { plans++; plan = substr($0, 4) + 0; next }
        /^(not )?ok [0-9]+( |$)/ {
          red = ($1 == "not"); if ((red ? $3 : $2) + 0 != ++seen) broken = 1
          rest = $0; sub(/^(not )?ok [0-9]+/, "", rest)
          printf "%sok %d%s\n", red ? "not " : "", off + seen, rest
          if (red) { reds++; sub(/^ /, "", rest); print file ": " rest >> redlist }
          else if (rest ~ /# skip/) skips++
          next }
        { print }
        END { printf "%d %d %d %d %d\n", seen, reds, skips, broken, plans == 1 ? plan : -1 > stat }' "$tmp/$i.out"
      cat "$tmp/$i.err" >&2
      read -r seen reds skips broken plan < "$tmp/stat"
      printed=$((printed + seen)); failed=$((failed + reds)); skipped=$((skipped + skips))
      why=''
      if [ "$rc" = 124 ]; then why="超過 $limit 秒逾時"
      elif [ "$rc" -gt 1 ]; then why="bats 退出碼 $rc（當掉或被砍）"
      elif [ "${want[i]}" = 0 ]; then why="數不出有幾條測試"
      elif [ "$seen" != "${want[i]}" ] || [ "$plan" != "${want[i]}" ] || [ "$broken" = 1 ]; then why="應跑 ${want[i]} 條，拿到 $seen 條結果"
      elif [ "$rc" = 1 ] && [ "$reds" = 0 ]; then why="退出碼 1 卻沒有紅的測試"
      elif [ "$rc" = 0 ] && [ "$reds" != 0 ]; then why="有紅的測試卻退出 0"
      fi
      [ -z "$why" ] || { bad=$((bad + 1)); incomplete+=("$f：$why（應跑 ${want[i]} 條、拿到 $seen 條）"); }
      echo "# $f：$seen 條、${took[i]} 秒"
    done
  done
  echo "# 彙總：應跑 $total 條，通過 $((printed - failed))（含跳過 $skipped）、不過 $failed；${#jfiles[@]} 個檔、$SECONDS 秒"
  while IFS= read -r f; do echo "# 紅：$f"; done < "$tmp/red"
  for f in ${incomplete[@]+"${incomplete[@]}"}; do echo "# 不完整：$f"; done
  if [ "$bad" != 0 ] || [ "$printed" != "$total" ] || [ "$total" = 0 ]; then exit 3; fi
  if [ "$record" = 1 ]; then record_seconds; fi
  if [ "$failed" != 0 ]; then exit 1; fi
  exit 0
}

record_seconds() { # 用 run_parallel 的 jfiles、took：跑過的檔換新秒數，沒跑到但還在的檔留舊值
  local i f s
  {
    # shellcheck disable=SC2016  # $(nproc) 是要寫進檔裡的字面字串
    echo '# 各測試檔的秒數（--shard 分份與 --jobs 排序用）。更新：tests/run.sh --jobs "$(nproc)" --record'
    {
      for i in "${!jfiles[@]}"; do printf '%s %s\n' "${jfiles[i]}" "$((took[i] > 0 ? took[i] : 1))"; done
      if [ -f "$DURATIONS" ]; then
        while read -r f s; do
          case "$f" in '#'*|'') continue;; esac
          if [ -f "$f" ]; then printf '%s %s\n' "$f" "$s"; fi
        done < "$DURATIONS"
      fi
    } | awk '!seen[$1]++' | LC_ALL=C sort
  } > "$DURATIONS.tmp"
  mv "$DURATIONS.tmp" "$DURATIONS"
}

shard='' base='' list=0 jobs='' record=0
while :; do
  case "${1:-}" in
    --shard)
      if ! [[ "${2:-}" =~ ^([1-9][0-9]?)/([1-9][0-9]?)$ ]] || [ "${BASH_REMATCH[1]}" -gt "${BASH_REMATCH[2]}" ]; then
        echo "tests/run.sh: --shard 要 I/N（1 ≤ I ≤ N），收到 '${2:-}'" >&2; exit 2
      fi
      shard=$2; shift 2;;
    --changed)
      git rev-parse -q --verify "${2:-}^{commit}" >/dev/null || { echo "tests/run.sh: --changed 要一個 commit，收到 '${2:-}'" >&2; exit 2; }
      base=$2; shift 2;;
    --list) list=1; shift;;
    --jobs)
      [[ "${2:-}" =~ ^[1-9][0-9]?$ ]] || { echo "tests/run.sh: --jobs 要 1..99，收到 '${2:-}'" >&2; exit 2; }
      jobs=$2; shift 2;;
    --record) record=1; shift;;
    *) break;;
  esac
done
if [ "$record" = 1 ] && [ -z "$jobs" ]; then echo "tests/run.sh: --record 要搭 --jobs" >&2; exit 2; fi
if [ -n "$shard$base" ] || [ "$list" = 1 ]; then
  if [ -n "$base" ]; then files=$(changed_files "$base"); else files=$(printf '%s\n' tests/unit/*.bats); fi
  if [ -n "$shard" ]; then
    mapfile -t arr <<< "$files"
    # 久的檔先放，每次放進目前最少的那一份
    files=$(by_seconds "${arr[@]}" | awk -v i="${shard%/*}" -v n="${shard#*/}" '
      { m = 1; for (k = 2; k <= n; k++) if (sum[k] + 0 < sum[m] + 0) m = k; sum[m] += $1; if (m == i) print $2 }')
  fi
  [ -n "$files" ] || { echo "tests/run.sh: 第 $shard 份沒有測試檔" >&2; exit 2; }
  if [ "$list" = 1 ]; then printf '%s\n' "$files"; exit 0; fi
  mapfile -t arr <<< "$files"
  set -- "${arr[@]}"
fi
if [ -n "$jobs" ]; then   # 檔案清單在下載前就驗完
  [ $# -gt 0 ] || set -- tests/unit
  arr=()
  for a in "$@"; do
    a=${a#./}; a=${a%/}; a=${a#"$PWD"/}   # 寫法正規化：秒數表用 tests/unit/x.bats 當鍵
    if [ -d "$a" ]; then
      for f in "$a"/*.bats; do [ -f "$f" ] || { echo "tests/run.sh: $a 裡沒有測試檔" >&2; exit 2; }; arr+=("$f"); done
    elif [ -f "$a" ]; then arr+=("$a")
    else echo "tests/run.sh: --jobs 只收測試檔或資料夾，收到 '$a'" >&2; exit 2; fi
  done
  set -- "${arr[@]}"
fi
if [ ! -x "$BATS" ]; then
  git clone -q --depth 1 https://github.com/bats-core/bats-core tests/lib/bats-core
fi
chmod +x tests/stub/herdr tests/stub/cli/* .dkbo/bin/* 2>/dev/null || true
[ -z "$jobs" ] || run_parallel "$jobs" "$@"
exec "$BATS" "${@:-tests/unit}"
