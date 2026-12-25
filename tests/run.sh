#!/usr/bin/env bash
# tests/run.sh [bats 參數…] — 不帶參數跑整套 tests/unit。
# tests/run.sh --shard I/N   — 只跑第 I 份（1..N）。以檔為單位，依各檔的 @test 數分配，N 份合起來剛好是整套。
# tests/run.sh --shard I/N --list — 只印那一份的檔名，不跑。
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "${1:-}" = --shard ]; then
  if ! [[ "${2:-}" =~ ^([1-9][0-9]?)/([1-9][0-9]?)$ ]] || [ "${BASH_REMATCH[1]}" -gt "${BASH_REMATCH[2]}" ]; then
    echo "tests/run.sh: --shard 要 I/N（1 ≤ I ≤ N），收到 '${2:-}'" >&2; exit 2
  fi
  i=${BASH_REMATCH[1]}; n=${BASH_REMATCH[2]}
  # 測試多的檔先放，每次放進目前最少的那一份
  files=$(grep -c '^@test ' tests/unit/*.bats | LC_ALL=C sort -t: -k2,2nr -k1,1 | awk -F: -v i="$i" -v n="$n" '
    { m = 1; for (k = 2; k <= n; k++) if (sum[k] + 0 < sum[m] + 0) m = k; sum[m] += $2; if (m == i) print $1 }')
  [ -n "$files" ] || { echo "tests/run.sh: 第 $i/$n 份沒有測試檔" >&2; exit 2; }
  if [ "${3:-}" = --list ]; then printf '%s\n' "$files"; exit 0; fi
  mapfile -t files <<< "$files"
  set -- "${files[@]}"
fi
if [ ! -x tests/lib/bats-core/bin/bats ]; then
  git clone -q --depth 1 https://github.com/bats-core/bats-core tests/lib/bats-core
fi
chmod +x tests/stub/herdr tests/stub/cli/* .dkbo/bin/* 2>/dev/null || true
exec tests/lib/bats-core/bin/bats "${@:-tests/unit}"
