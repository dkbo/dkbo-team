# shellcheck shell=bash
# 審查分級的規則：哪些檔算程式、門檻、危險類別、哪些檔是一般文件。全倉只有這一份；
# 要等級或危險類別就跑 bin/dk-tier，不要另寫清單。需要先 source common.sh 與 repos.sh。
# shellcheck disable=SC2034  # 前三個門檻給 bin/dk-tier 用
{
DK_TIER_SMALL=130          # 程式行數（增＋刪）≤ 這個數才可能是 small
DK_TIER_HEAVY=400          # > 這個數就是 heavy
DK_TIER_FILES=20           # 程式檔 > 這個數就是 heavy
DK_TIER_PROJECT="專案指定路徑"   # DK_RISK_PATHS 命中時印的類別名
}

# ── 檔案分類 ──────────────────────────────────────────────────────────────────
dk_tier_class() { # PATH → code｜lock（算行數，內容不看）｜media（圖片字型：不算程式）｜skip（測試、文件、紀錄）
  local b="${1##*/}"
  case "$1" in changes/*|.dkbo/tasks/*) echo skip; return 0;; esac
  case "/$1" in */tests/*|*/test/*|*/__tests__/*|*/e2e/*|*/testdata/*) echo skip; return 0;; esac
  case "$b" in
    *.bats|*.test.*|*.spec.*|*_test.*|*_spec.*|test_*.py|conftest.py) echo skip;;
    *.md|*.mdx|*.rst|*.adoc|LICENSE*|NOTICE*|README) echo skip;;
    package-lock.json|npm-shrinkwrap.json|pnpm-lock.yaml|yarn.lock|bun.lock|bun.lockb|Cargo.lock|poetry.lock|uv.lock|Pipfile.lock|Gemfile.lock|composer.lock|go.sum) echo lock;;
    *.png|*.jpg|*.jpeg|*.gif|*.webp|*.svg|*.ico|*.pdf|*.woff|*.woff2|*.ttf|*.otf|*.mp3|*.mp4|*.webm|*.wav)
      case "$1" in docs/*) echo skip;; *) echo media;; esac;;
    *) case "$1" in docs/*.txt) echo skip;; *) echo code;; esac;;
  esac
}
dk_doc_plain() { # PATH → 0＝一般文件（審查後只改它們不用重審）。會影響 AI 行為的文件一律不算
  local lp b="${1##*/}"
  lp=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')   # 不分大小寫：有的檔案系統上 Claude.md 就是 CLAUDE.md
  case "/$lp" in
    */roles/*|*/templates/*|*/methods/*|*/skills/*) return 1;;
    */skill.md|*/leader.md|*/protocol.md|*/entry.md|*/agents.md|*/claude.md) return 1;;
  esac
  case "$b" in README|README*.md|README*.rst|README*.txt) return 0;; esac
  case "$1" in
    changes/*/*) return 1;;
    changes/*.md|.dkbo/MANUAL.md) return 0;;
    docs/*) case "$lp" in *.md|*.rst|*.adoc|*.txt|*.png|*.jpg|*.jpeg|*.gif|*.webp|*.svg|*.pdf) return 0;; esac;;
  esac
  return 1
}
dk_docs_only() { # stdin 每行一個路徑 → 0＝至少一個，而且全部都是一般文件
  local p any=1
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    dk_doc_plain "$p" || return 1
    any=0
  done
  return "$any"
}

# ── 通用危險類別 ──────────────────────────────────────────────────────────────
# p[i] 比路徑、c[i] 比新增與刪除的行。比對前 camelCase 已拆成 camel-case、全部轉小寫，所以詞界是
# 「非英數字」。註解裡的字也算：各語言的註解判不準，寧可多判。只看程式檔，測試與文件不看。
# 要加詞先想它在前端與腳本裡的一般用法（checkout、truncate、role、thread、token 就是因此沒單獨列）。
# shellcheck disable=SC2016  # awk 程式本體
dk__tier_awk='
function w(s) { return "(^|[^a-z0-9])(" s ")([^a-z0-9]|$)" }
function hit(i, k) { if (!((i, k) in seen)) { seen[i, k] = 1; print name[i] "\t" k } }
BEGIN {
  name[1] = "登入與權限"
  p[1] = w("auth|authn|authz|authentication|authorization|oauth2?|oidc|saml|sso|login|logout|sign-?(in|up|out)|sessions?|passwords?|permissions?|roles?|rbac|acl|jwt|polic(y|ies)|guards?")
  c[1] = w("auth|authn|authz|authenticat(e|es|ed|ion|or)|authori[sz](e|es|ed|ation|er)|unauthori[sz]ed|unauthenticated|oauth2?|oidc|saml|sso|login|logout|sign-(in|out)|passwords?|passwd|permissions?|rbac|acl|jwt|csrf|sudo|setuid|is[-_]admin")
  name[2] = "金流"
  p[2] = w("pay|payments?|payouts?|billing|invoices?|checkout|refunds?|stripe|paypal|ecpay|newebpay|wallets?|subscriptions?")
  c[2] = w("payments?|payouts?|billing|invoices?|refunds?|stripe|paypal|ecpay|newebpay|(line|apple|google)[-_]?pay|wallets?|credit[-_ ]?cards?|charges?")
  name[3] = "資料庫 migration"
  p[3] = w("migrations?|migrate|alembic|flyway|liquibase") "|[.]sql$|(^|/)schema[.](prisma|rb)$"
  c[3] = w("(create|alter|drop|rename)[-_ ]+(table|(unique[-_ ]+)?index|column|database|schema|view)|add[-_ ]+column|run[-_ ]?migrations?|migrate[-_: ](deploy|up|down|latest)|db[-_:]migrate")
  name[4] = "刪除或覆蓋資料"
  p[4] = w("delete|purge|cleanup|prune|retention")
  c[4] = w("rm +(-[-a-z]+ +)*-[a-z]*r[a-z]*|rm +.*--recursive|rmtree|rimraf|rm[-_]sync|unlink|unlink[-_]?sync|remove[-_]?all|(delete|destroy)[-_]?(many|all)|overwrit(e|es|ing|ten)|purge|drop[-_ ]+(table|database|column|schema)|delete +from|truncate +(table|-s)|update +[^ ]+ +set|reset +--hard|clean +-[a-z]*f[a-z]*|branch +(-d|--delete)|push +.*(--force|--force-with-lease|-f|--delete|--mirror)|worktree +remove|find +.*-delete|mkfs|dd +.*of") "|[.](delete|destroy|truncate)[(]|(^|[^a-z0-9])fs[.](promises[.])?rm(dir)?[(]"
  name[5] = "併發與鎖"
  p[5] = w("mutex|semaphores?|concurrency|locking") "|(^|/)locks?([/._-]|$)"
  c[5] = w("flock|mutex(es)?|semaphores?|(spin|rw|dead|try)[-_]?locks?|locks?|locked|locking|unlock(s|ed)?|atomic(ally)?|concurren(t|cy|tly)|race[-_ ]conditions?|threading|thread[-_ ]?(pool|safe|local)|goroutines?|go +func|synchronized|set[-_]?nx|compare[-_ ]and[-_ ]swap|transactions?|isolation[-_ ]level|for +update")
  name[6] = "密鑰"
  p[6] = "(^|/)[.]env([._-]|$)|[.](pem|key|p12|pfx|jks)$|(^|/)id_(rsa|dsa|ecdsa|ed25519)|" w("secrets?|credentials?|keystore|vault|kms|crypto|encryption")
  c[6] = w("secrets?|(api|private|access|secret|signing|encryption)[-_ ]?keys?|(access|refresh|auth|id|gh|github|bearer)[-_ ]?tokens?|bearer|credentials?|(en|de)crypt(s|ed|ion)?|hmac|kms|keystore") "|-----begin "
  name[7] = "CI 設定"
  p[7] = "(^|/)[.](github|gitlab|circleci|buildkite|woodpecker)/|(^|/)([.](gitlab-ci|travis|drone|woodpecker)|azure-pipelines|bitbucket-pipelines|cloudbuild|appveyor)[^/]*[.]ya?ml$|(^|/)jenkinsfile"
}
NR == FNR {   # 第一個檔：每個變更檔一行「旗標 路徑」，順序同 patch
  n = FNR; flag[n] = substr($0, 1, 1); f = substr($0, 3)
  if (flag[n] != "s") for (i = 1; i <= 7; i++) if (f ~ p[i]) hit(i, n)
  next
}
/^diff --git / { k++; h = 0; next }
/^@@/ { h = 1; next }
h && flag[k] == "c" && /^[-+]/ {
  s = " " substr($0, 2); gsub(/(package-lock|pnpm-lock|yarn[.]lock|cargo[.]lock|poetry[.]lock|uv[.]lock)/, "", s)
  for (i = 1; i <= 6; i++) if (!((i, k) in seen) && s ~ c[i]) hit(i, k)
}
END { if (k != n) exit 3 }   # 對不齊（例如檔案換成 symlink 會拆成兩段）就是判不出來
'
dk__tier_norm() { LC_ALL=C sed -E 's/([a-z0-9])([A-Z])/\1-\2/g; s/([A-Z])([A-Z][a-z])/\1-\2/g' | LC_ALL=C tr '[:upper:]' '[:lower:]'; }

dk_tier_path_risks() { # PATH 或 GLOB → 命中的內建危險類別，一行一個。只看名字，沒有 diff 可看時用（開工前）
  local c; c=$(dk_tier_class "$1")
  printf '%s %s\n' "${c:0:1}" "${1//$'\n'/ }" | dk__tier_norm | LC_ALL=C awk "$dk__tier_awk" - /dev/null | cut -f1 || true
}

dk_tier_tree_risks() { # ROOT GLOB → 這個範圍裡現有的程式檔命中哪些內建危險類別，一行一個「<類別>\t<路徑>」（每類舉一個）
  # GLOB 是路徑或「目錄/**」，相對於 ROOT。只看檔名、不看內容；測試與文件不算。列不出檔案回 1，呼叫的人要當成有風險。
  local list hits k f seen=$'\n'
  list=$(git -C "$1" --literal-pathspecs -c core.quotePath=false ls-files -co --exclude-standard -- "${2%/\*\*}" 2>/dev/null) || return 1
  [ -n "$list" ] || return 0
  # 檔可能上萬個：先一次比完檔名，再只對命中的逐一看是不是測試或文件
  hits=$(printf '%s\n' "$list" | sed 's/^/c /' | dk__tier_norm | LC_ALL=C awk "$dk__tier_awk" - /dev/null || true)
  [ -n "$hits" ] || return 0
  hits=$(awk 'NR == FNR { p[FNR] = $0; next } { split($0, a, "\t"); print a[1] "\t" p[a[2]] }' <(printf '%s\n' "$list") <(printf '%s\n' "$hits"))
  while IFS=$'\t' read -r k f; do
    case "$seen" in *$'\n'"$k"$'\n'*) continue;; esac
    [ "$(dk_tier_class "$f")" != skip ] || continue
    seen="$seen$k"$'\n'; printf '%s\t%s\n' "$k" "$f"
  done <<< "$hits"
}

# ── 專案自己的危險路徑（settings.env 的 DK_RISK_PATHS）────────────────────────
dk_risk_path() { # REPO PATH → 0＝命中。glob 的 * 會跨 /；多 repo 可寫 <名>:<glob>，沒前綴就每個 repo 都比
  local g s name
  local -a gs=()
  read -r -a gs <<< "$(printf '%s' "${DK_RISK_PATHS:-}" | tr '\n\t' '  ')"   # 不用 for g in $…：會被當檔名展開
  [ "${#gs[@]}" -gt 0 ] || return 1
  for g in "${gs[@]}"; do
    s=$(dk_glob_split "$g"); name="${s%%$'\t'*}"; g="${s#*$'\t'}"
    [ -z "$name" ] || [ "$name" = "$1" ] || continue
    g="${g#./}"; case "$g" in */) g="$g**";; esac
    # shellcheck disable=SC2254  # $g 就是樣式
    case "$2" in $g) return 0;; esac
    case "$g" in '**/'*) g="${g#'**/'}"
      # shellcheck disable=SC2254
      case "$2" in $g) return 0;; esac;;
    esac
  done
  return 1
}

# ── 掃一個 repo ───────────────────────────────────────────────────────────────
dk_tier_scan() { # REPO DIR BASE [HEAD] → 一行「sum <行數> <程式檔數>」，加上每個命中一行「risk <類別>\t<路徑>」
  # 沒給 HEAD 就比工作樹（含未 commit 與未追蹤，用拋棄式 index，同 dk-review-pack）。任何一步失敗都回非零。
  local t rc=0
  t=$(mktemp -d) || return 1
  ( dk__tier_scan "$t" "$@" ) || rc=1
  rm -rf "$t"
  return "$rc"
}
dk__tier_scan() { # TMP REPO DIR BASE [HEAD]
  local t="$1" repo="$2" wt="$3" base="$4" head="${5:-}" a r p c lines=0 files=0 cat k
  local -a paths=() range d
  git -C "$wt" rev-parse -q --verify "$base^{commit}" >/dev/null 2>&1 || { echo "找不到起點 $base（$wt）" >&2; return 1; }
  if [ -n "$head" ]; then range=("$base" "$head")
  else
    export GIT_INDEX_FILE="$t/index"
    git -C "$wt" read-tree HEAD && git -C "$wt" add -A || return 1
    range=(--cached "$base")
  fi
  # 不偵測改名：把程式搬走要看得到舊路徑。設定檔的外掛 diff 與 textconv 會改變看到的內容，一律關掉。
  d=(git -C "$wt" -c core.quotePath=false diff --no-ext-diff --no-textconv --no-renames --no-color --ignore-submodules=none)
  "${d[@]}" --numstat -z "${range[@]}" > "$t/num" || return 1
  "${d[@]}" -U0 "${range[@]}" > "$t/patch" || return 1
  : > "$t/list"
  while IFS=$'\t' read -r -d '' a r p; do
    paths+=("$p"); c=$(dk_tier_class "$p")
    if dk_risk_path "$repo" "$p"; then printf 'risk %s\t%s\n' "$DK_TIER_PROJECT" "${p//$'\n'/ }"; fi
    case "$c" in code|lock)
      if [ "$a" = - ] && [ "$c" = code ]; then echo "看不到內容的檔（二進位，或 .gitattributes 關掉了 diff）：$p" >&2; return 1; fi
      files=$((files + 1)); [ "$a" = - ] || lines=$((lines + a + r));;
    esac
    printf '%s %s\n' "${c:0:1}" "${p//$'\n'/ }" >> "$t/list"
  done < "$t/num"
  echo "sum $lines $files"
  [ "${#paths[@]}" -gt 0 ] || return 0
  dk__tier_norm < "$t/list" > "$t/list.n" && dk__tier_norm < "$t/patch" > "$t/patch.n" || return 1
  LC_ALL=C awk "$dk__tier_awk" "$t/list.n" "$t/patch.n" > "$t/hits" || { echo "差異的內容對不上檔案清單（$wt）" >&2; return 1; }
  while IFS=$'\t' read -r cat k; do printf 'risk %s\t%s\n' "$cat" "${paths[$((k - 1))]//$'\n'/ }"; done < "$t/hits"
}

dk_tier_rank() { case "$1" in small) echo 1;; medium) echo 2;; heavy) echo 3;; *) echo 0;; esac; }
