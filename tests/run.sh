#!/usr/bin/env bash
# tests/run.sh [bats 參數…] — 不帶參數跑整套 tests/unit。
# tests/run.sh [--changed <base>] [--shard I/N] [--list]
#   --shard I/N       只跑第 I 份（1..N）。以檔為單位，依各檔的 @test 數分配，N 份合起來剛好是全部。
#   --changed <base>  精簡：只跑固定的快速檢查，加上跟 <base>...HEAD、還沒 commit 與未追蹤的改動有關的測試檔。
#   --list            只印檔名，不跑。
# tests/run.sh [--changed <base>] --parallel [N]
#   同時跑 N 份（預設 4），全部跑完才印：stdout 是合起來重新編號的一份 TAP，stderr 最後是通過數、
#   紅的清單、沒跑完的份。有紅或有一份沒跑完就 exit 1。不能跟 --shard、--list 或指定檔案併用。
set -euo pipefail
cd "$(dirname "$0")/.."

changed_files() { # <base>：印出要跑的測試檔
  local base="$1" diff dirty new f key
  diff=$(git -c core.quotePath=false diff --name-only --no-renames "$base...HEAD") || return 1
  # 本機結波是 commit 之前跑的；CI 的乾淨 checkout 這兩份是空的
  dirty=$(git -c core.quotePath=false diff --name-only --no-renames HEAD) || return 1
  new=$(git -c core.quotePath=false ls-files --others --exclude-standard) || return 1
  diff+=$'\n'$dirty$'\n'$new
  # 測試的共用底座動了，每一檔都有關
  if grep -qE '^tests/(helpers\.bash|run\.sh|stub/)' <<< "$diff"; then printf '%s\n' tests/unit/*.bats; return; fi
  {
    # 每次都跑，加起來不到一分鐘
    printf '%s\n' tests/unit/{00_harness,02_whoami,04_docs,14_install,21_version,24_portability,35_test_hygiene,40_guard,42_changelog_release,53_release_flow,54_shard,55_slim_records}.bats
    while IFS= read -r f; do
      case "$f" in
        ''|.dkbo/tasks/*|.dkbo/decisions.md|changes/*) continue;;
        tests/unit/*.bats) if [ -f "$f" ]; then echo "$f"; fi; continue;;
        .dkbo/bin/*|.dkbo/lib/*|.dkbo/hooks/*|.dkbo/kinds/*|tools/*) key=${f##*/};;
        *.md) key=${f#.dkbo/}; printf '%s\n' tests/unit/25_docs_*.bats;;
        *) key=${f#.dkbo/};;
      esac
      grep -lF -- "$key" tests/unit/*.bats || true   # 提到這個檔的測試
    done <<< "$diff"
  } | LC_ALL=C sort -u
}

split_files() { # <I> <N> <檔…>：印第 I 份。測試多的檔先放，每次放進目前最少的那一份
  local i="$1" n="$2"; shift 2
  grep -Hc '^@test ' "$@" | LC_ALL=C sort -t: -k2,2nr -k1,1 | awk -F: -v i="$i" -v n="$n" '
    { m = 1; for (k = 2; k <= n; k++) if (sum[k] + 0 < sum[m] + 0) m = k; sum[m] += $2; if (m == i) print $1 }'
}

run_parallel() { # <N> <檔…>
  local n="$1" i k part rc plan got red total=0 all_ok=0 all_red=0 at=0 skipped lost=() pids=() used=() mine; shift
  par_tmp=$(mktemp -d); trap 'rm -rf "$par_tmp"' EXIT
  trap 'kill $(jobs -p) 2>/dev/null || true; exit 130' INT TERM
  for ((i = 1; i <= n; i++)); do
    part=$(split_files "$i" "$n" "$@")
    [ -n "$part" ] || continue   # 份數比檔多
    printf '%s\n' "$part" > "$par_tmp/$i.files"
    mapfile -t mine <<< "$part"
    tests/lib/bats-core/bin/bats --formatter tap "${mine[@]}" > "$par_tmp/$i.tap" 2> "$par_tmp/$i.err" < /dev/null &
    pids+=("$!"); used+=("$i")
  done
  for k in "${!used[@]}"; do
    i=${used[k]}; rc=0; wait "${pids[k]}" || rc=$?
    plan=$(sed -nE 's/^1\.\.([0-9]+)$/\1/p' "$par_tmp/$i.tap" | head -1)
    got=$(grep -cE '^(not )?ok [0-9]+' "$par_tmp/$i.tap" || true)
    red=$(grep -cE '^not ok [0-9]+' "$par_tmp/$i.tap" || true)
    if [ -z "$plan" ]; then
      lost+=("第 $i 份（沒有計畫行，exit $rc）：$(tr '\n' ' ' < "$par_tmp/$i.files")")
      mapfile -t mine < "$par_tmp/$i.files"
      plan=$(cat "${mine[@]}" | grep -c '^@test ' || true)
    elif [ "$plan" != "$got" ]; then lost+=("第 $i 份（該有 $plan 條，只有 $got 條，exit $rc）：$(tr '\n' ' ' < "$par_tmp/$i.files")")
    elif [ "$rc" != 0 ] && [ "$red" = 0 ]; then lost+=("第 $i 份（沒有紅卻 exit $rc）：$(tr '\n' ' ' < "$par_tmp/$i.files")")
    fi
    total=$((total + plan)); all_red=$((all_red + red)); all_ok=$((all_ok + got - red))
  done
  {
    echo "1..$total"
    for i in "${used[@]}"; do
      # 只換行首的編號；說明行（# 開頭）原樣留在那一條後面
      awk -v at="$at" '
        /^1\.\.[0-9]+$/ { next }
        /^(not )?ok [0-9]+/ { at++; pre = ($1 == "not") ? "not ok " : "ok "; sub(/^(not )?ok [0-9]+/, ""); print pre at $0; next }
        { print }' "$par_tmp/$i.tap"
      at=$((at + $(grep -cE '^(not )?ok [0-9]+' "$par_tmp/$i.tap" || true)))
    done
    # 只看 stdout 的人（如 dk-known-red）也要知道這次不算數
    [ "${#lost[@]}" = 0 ] || echo "Bail out! ${#lost[@]} 份沒跑完"
  } > "$par_tmp/all.tap"
  cat "$par_tmp/all.tap"
  for i in "${used[@]}"; do cat "$par_tmp/$i.err" >&2; done
  skipped=$(grep -cE '^ok [0-9]+ .*# skip' "$par_tmp/all.tap" || true)
  {
    echo "tests/run.sh: 通過 $all_ok／$total（其中跳過 $skipped 條），紅 $all_red 條，同時跑 ${#used[@]} 份"
    grep -E '^not ok ' "$par_tmp/all.tap" | sed 's/^/  /' || true
    if [ "${#lost[@]}" != 0 ]; then printf 'tests/run.sh: 沒跑完：%s\n' "${lost[@]}"; fi
  } >&2
  [ "$all_red" = 0 ] && [ "${#lost[@]}" = 0 ]
}

shard='' base='' list=0 par=''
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
    --parallel)
      par=4; shift
      if [[ "${1:-}" =~ ^[1-9][0-9]?$ ]]; then par=$1; shift; fi;;
    *) break;;
  esac
done
if [ -n "$par" ] && { [ -n "$shard" ] || [ "$list" = 1 ] || [ "$#" != 0 ]; }; then
  echo "tests/run.sh: --parallel [N]（N 是 1–99）只能跟 --changed 併用" >&2; exit 2
fi
if [ -n "$shard$base$par" ] || [ "$list" = 1 ]; then
  if [ -n "$base" ]; then files=$(changed_files "$base"); else files=$(printf '%s\n' tests/unit/*.bats); fi
  if [ -n "$shard" ]; then
    mapfile -t arr <<< "$files"
    files=$(split_files "${shard%/*}" "${shard#*/}" "${arr[@]}")
  fi
  [ -n "$files" ] || { echo "tests/run.sh: 第 $shard 份沒有測試檔" >&2; exit 2; }
  if [ "$list" = 1 ]; then printf '%s\n' "$files"; exit 0; fi
  mapfile -t arr <<< "$files"
  set -- "${arr[@]}"
fi
if [ ! -x tests/lib/bats-core/bin/bats ]; then
  git clone -q --depth 1 https://github.com/bats-core/bats-core tests/lib/bats-core
fi
chmod +x tests/stub/herdr tests/stub/cli/* .dkbo/bin/* 2>/dev/null || true
if [ -n "$par" ]; then
  [ -x tests/lib/bats-core/bin/bats ] || { echo "tests/run.sh: 沒有 bats-core，下載沒成功" >&2; exit 1; }
  rc=0; run_parallel "$par" "$@" || rc=$?
  exit "$rc"
fi
exec tests/lib/bats-core/bin/bats "${@:-tests/unit}"
