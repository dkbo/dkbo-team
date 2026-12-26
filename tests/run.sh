#!/usr/bin/env bash
# tests/run.sh [bats 參數…] — 不帶參數跑整套 tests/unit。
# tests/run.sh [--changed <base>] [--shard I/N] [--list]
#   --shard I/N       只跑第 I 份（1..N）。以檔為單位，依各檔的 @test 數分配，N 份合起來剛好是全部。
#   --changed <base>  精簡：只跑固定的快速檢查，加上跟 <base>...HEAD、還沒 commit 與未追蹤的改動有關的測試檔。
#   --list            只印檔名，不跑。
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

shard='' base='' list=0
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
    *) break;;
  esac
done
if [ -n "$shard$base" ] || [ "$list" = 1 ]; then
  if [ -n "$base" ]; then files=$(changed_files "$base"); else files=$(printf '%s\n' tests/unit/*.bats); fi
  if [ -n "$shard" ]; then
    mapfile -t arr <<< "$files"
    # 測試多的檔先放，每次放進目前最少的那一份
    files=$(grep -Hc '^@test ' "${arr[@]}" | LC_ALL=C sort -t: -k2,2nr -k1,1 | awk -F: -v i="${shard%/*}" -v n="${shard#*/}" '
      { m = 1; for (k = 2; k <= n; k++) if (sum[k] + 0 < sum[m] + 0) m = k; sum[m] += $2; if (m == i) print $1 }')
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
exec tests/lib/bats-core/bin/bats "${@:-tests/unit}"
