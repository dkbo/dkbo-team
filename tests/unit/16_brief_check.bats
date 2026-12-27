load ../helpers
setup() { setup_project; d=$(fixture_task login 使用者登入); fixture_brief "$d"; b="$d/brief.md"; }
teardown() { teardown_project; }

@test "a good brief prints OK, exit 0, touches nothing" {
  before=$(md5sum "$b"); run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]; [ "$(md5sum "$b")" = "$before" ]
  run dk-brief-check "$b"; [ "$status" -eq 0 ]   # explicit path works too
}
@test "overlapping 可改 globs fail (** prefix vs literal, ** vs **)" {
  sed -i 's#| frontend-cart | src/web/\*\* |#| frontend-cart | src/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 所有權 backend/frontend-cart"* ]]; [[ "$output" == *"重疊"* ]]; [[ "$output" == *"1 FAIL"* ]]
  fixture_brief "$d"; printf '| it | src/api/types.ts | — |\n' | sed -i '/^| qa | tests/r /dev/stdin' "$b"   # literal path inside backend's src/api/** tree
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 所有權 backend/it"* ]]
}
@test "unknown role, duplicate member, empty 可改" {
  sed -i 's#^| qa | tests/\*\* | — |#| designer | ui/** | — |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 所有權 designer: 找不到角色檔"* ]]; [[ "$output" == *"FAIL 波次表 1 qa: 成員不在所有權表"* ]]
  fixture_brief "$d"; printf '| backend | db/** | — |\n' | sed -i '/^| qa | tests/r /dev/stdin' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"成員重複"* ]]
  fixture_brief "$d"; sed -i 's#^| qa | tests/\*\* | — |#| qa |  | — |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"可改欄為空"* ]]
}
@test "wave table: tier, contiguity, review column, unknown kind, missing review" {
  sed -i 's#| S | 全過 | |#| X | 全過 | |#' "$b"; run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"難度只能 S/M/L"* ]]
  fixture_brief "$d"; sed -i 's#^| 2 | 實作 | frontend-cart#| 3 | 實作 | frontend-cart#' "$b"; run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"波號不連續"* ]]
  fixture_brief "$d"; sed -i 's#| 測試過 | 預設 |#| 測試過 | always |#' "$b"; run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"審查欄須為"* ]]
  fixture_brief "$d"; sed -i 's#kinds: claude codex#kinds: claude nope#' "$b"; run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"未知 kind nope"* ]]
  fixture_brief "$d"; sed -i 's#kinds: claude codex#kinds: claude codex agy claude#' "$b"; run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"kinds 須 1 至 3 個"* ]]
  fixture_brief "$d"; sed -i 's#| 測試過 | 預設 |#| 測試過 | |#' "$b"; run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 波次表 1: 審查欄未填"* ]]
}
@test "全域約束: 段落不存在只警告，段落在但沒填要擋" {
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  sed -i '/^## 全域約束$/,+1d' "$b"        # 舊 brief：整段不存在
  run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 全域約束"* ]]; [ "$output" != OK ]
  fixture_brief "$d"                        # 新 brief：段落在，只剩指引行
  sed -i 's/^bash 3.2+；不得使用 bash 4 語法$/（橫切所有波的硬要求）/' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 全域約束"* ]]; [[ "$output" == *"1 FAIL"* ]]
}
@test "acceptance and contract must be present" {
  sed -i '/^- \[ \] /d' "$b"; run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 驗收標準"* ]]
  # 表格化之後「段落為空」＝連表頭都沒有；只留指引行也算空
  fixture_brief "$d"; sed -i '/^| /d; /^|---|---|---|---|---|$/d' "$b"
  sed -i 's/^## 共用契約$/## 共用契約\n（誰定稿、放哪、變更流程）/' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 共用契約"* ]]
}
@test "more dev members than DK_TAB1_SLOTS in one wave is a WARN, exit 0" {
  for m in a b c d; do printf '| backend-%s | db/%s/** | — |\n' "$m" "$m" | sed -i '/^| qa | tests/r /dev/stdin' "$b"; done
  for m in a b c d; do printf '| 1 | 實作 | backend-%s | 表 | S | 過 | |\n' "$m" | sed -i '/^| 1 | 實作 | qa/r /dev/stdin' "$b"; done   # keep wave 1 rows contiguous
  run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 波次表 1: dev 成員 5 位超過 tab 1 的 4 格"* ]]; [[ "$output" != OK ]]
  # 同一個 backend 角色拆成五位、彼此沒有契約，另有「同角色拆人」的 WARN（下面專門測）；這裡只看格數那條
  echo 'DK_TAB1_SLOTS="6"' >> "$DK_ROOT/settings.env"; run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" != *"超過 tab 1"* ]]
  echo 'DK_TAB1_SLOTS="4"' >> "$DK_ROOT/settings.env"; echo 'DK_LAYOUT="tabs"' >> "$DK_ROOT/settings.env"; run dk-brief-check; [[ "$output" != *"超過 tab 1"* ]]
}
@test "dies cleanly without a bound task or brief" {
  rm "$DK_ROOT/.sessions/wB:p1"; run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"no task bound"* ]]
  run dk-brief-check /nonexistent.md; [ "$status" -eq 1 ]; [[ "$output" == *"no brief"* ]]
}

@test "同一波兩位成員不得宣告同一個獨佔資源" {
  # 外部比較排入：worktree 隔離檔案，不隔離執行環境 —— 同波兩位 dev 仍會對同一個 dev DB
  # 跑 migration、搶同一個 port、重啟同一組 docker
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/** | src/web/** | db, port:3000 |#' "$b"
  sed -i 's#^| qa | tests/\*\* | — |$#| qa | tests/** | — | db |#' "$b"
  run dk-brief-check "$b"
  [ "$status" -eq 1 ]; [[ "$output" == *"獨佔資源"* ]]; [[ "$output" == *"db"* ]]
}
@test "不同波宣告同一個獨佔資源是可以的" {
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/** | src/web/** | db |#' "$b"
  sed -i 's#^| frontend-cart | src/web/\*\* | src/api/types.ts |$#| frontend-cart | src/web/** | src/api/types.ts | db |#' "$b"
  run dk-brief-check "$b"; [ "$status" -eq 0 ]   # backend 在波 1、frontend-cart 在波 2
}
@test "沒有獨佔資源欄的舊 brief 照常通過" {
  run dk-brief-check "$b"; [ "$status" -eq 0 ]
}

@test "共用契約: 表格的擁有者與消費者都要在所有權表" {
  sed -i 's/^| login API | backend |/| login API | nobody |/' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL 共用契約 login API: 擁有者 nobody 不在檔案所有權表"* ]]
  fixture_brief "$d"; sed -i 's/frontend-cart, qa/frontend-cart, ghost/' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"消費者 ghost 不在檔案所有權表"* ]]
}
@test "共用契約: 只有表頭是合法的「無契約」，自由文字只警告" {
  sed -i '/^| login API |/d' "$b"            # 只留表頭
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  fixture_brief "$d"
  sed -i '/^| 契約 | 擁有者 |/d; /^|---|---|---|---|---|$/d; /^| login API |/d' "$b"
  sed -i 's/^## 共用契約$/## 共用契約\n無/' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 共用契約"* ]]
}

@test "共用契約: 欄內 \| 不錯位（形狀欄與契約欄各一），裸管線要擋" {
  # 形狀欄寫 \| 很常見：描述回傳格式、正規表示式、shell pipe
  sed -i 's#POST /login {user,pw} → {token}#每列 `契約\\|擁有者\\|消費者`#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  # \| 在更前面的欄位時，錯位會直接汙染擁有者／消費者判定
  fixture_brief "$d"; sed -i 's#^| login API |#| login\\|API |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  # 裸管線在 markdown 裡就是欄位分隔，切出第六欄 —— 要擋，不能靜默錯位
  fixture_brief "$d"; sed -i 's#POST /login {user,pw} → {token}#契約|擁有者#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"欄數"* ]]
}

# ── repo 前綴（AC5）──────────────────────────────────────────────────────────
# dk-brief-check 跑在關卡①之前，任務還沒實體化 —— 那時還沒有 .repos，repo 名字只能查
# settings.env 的 DK_REPOS。fixture_task 落的那一份是「已實體化」的樣子，這裡先拿掉。
multirepo_mode() { setup_multirepo; rm -f "$d/.repos"; }
# 多 repo 用的所有權表：可改與只讀每個 glob 都帶 <名>: 前綴
multirepo_brief() {
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | api:src/** | main:src/web/** |#' "$b"
  sed -i 's#^| frontend-cart | src/web/\*\* | src/api/types.ts |$#| frontend-cart | main:src/web/** | api:src/types.ts |#' "$b"
  sed -i 's#^| qa | tests/\*\* | — |$#| qa | main:tests/** | — |#' "$b"
}

@test "多 repo：缺前綴的 glob 要 FAIL，補上前綴就過" {
  multirepo_mode
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"前綴"* ]]; [[ "$output" == *"所有權 backend"* ]]
  multirepo_brief
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}
@test "多 repo：未知的 repo 名字要 FAIL（可改與只讀兩欄都驗）" {
  multirepo_mode; multirepo_brief
  sed -i 's#| backend | api:src/\*\* |#| backend | nope:src/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"nope"* ]]
  multirepo_brief
  sed -i 's#| main:src/web/\*\* |$#| ghost:src/web/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"ghost"* ]]
}
@test "單 repo：帶前綴的 glob 要 FAIL" {
  multirepo_brief
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"單 repo"* ]]
}
@test "多 repo：重疊只在同一個 repo 內判" {
  multirepo_mode; multirepo_brief
  # 跨 repo 的同一條 glob 不算重疊
  sed -i 's#^| qa | main:tests/\*\* | — |$#| qa | shared:src/** | — |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  # 同一個 repo 內就算
  multirepo_brief
  sed -i 's#^| frontend-cart | main:src/web/\*\* |#| frontend-cart | api:src/web/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"重疊"* ]]; [[ "$output" == *"所有權 backend/frontend-cart"* ]]
}

@test "已實體化的任務以 .repos 為準（DK_REPOS 之後被改動也不影響本任務）" {
  setup_multirepo; multirepo_brief           # .repos 是 fixture 落的單列 main
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"未知的 repo 名字 api"* ]]
}

@test "所有權的 glob 不被 cwd 的真實檔名展開（reviewer-a Important 1）" {
  # dk-brief-check 不 cd，執行時的 cwd 就是專案根。未加引號的 $(…) 在 word splitting 之後
  # 還會做 pathname expansion，所以 cwd 底下真的存在符合的檔時，`.dkbo/kinds/**` 會被換成
  # 三個實際檔名 —— 真正的 glob 字串反而沒被驗到，多 repo 的前綴檢查形同虛設。
  multirepo_mode
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | .dkbo/kinds/** | — |#' "$b"
  [ -f "$PWD/.dkbo/kinds/agy.sh" ]          # 前提：cwd 底下真的有符合的檔
  run dk-brief-check
  [ "$status" -eq 1 ]
  [[ "$output" == *".dkbo/kinds/**"* ]]                    # 訊息指的是 brief 裡那條 glob
  refute_grep -q 'kinds/agy\.sh' <<< "$output"             # 不是被展開出來的檔名
  [ "$(printf '%s\n' "$output" | grep -c '^FAIL 所有權 backend')" -eq 1 ]   # 一條 glob 一條 FAIL
}

@test "獨佔資源欄同樣不被 cwd 的真實檔名展開（Important 1 的同類洞）" {
  # 同一個未加引號的 for，line 85。獨佔資源是自由文字（db、port:3000、docker…），
  # 可以含 * 與 ? —— 波號與成員名那幾個迴圈是數字與 [a-z0-9_-]，不會被展開，這個會。
  : > "$PWD/build-a"; : > "$PWD/build-b"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/** | src/web/** | build-* |#' "$b"
  sed -i 's#^| qa | tests/\*\* | — |$#| qa | tests/** | — | build-* |#' "$b"
  run dk-brief-check
  [ "$status" -eq 1 ]
  [[ "$output" == *"獨佔資源 build-* 同時被"* ]]      # 訊息指的是宣告的那個字串
  refute_grep -q 'build-a' <<< "$output"              # 不是 cwd 展開出來的檔名
}

# ── bklog AC9：欄數閘 ───────────────────────────────────────────────────────
@test "bklog AC9: 所有權表每列 3 或 4 欄，其他欄數 FAIL 並指出哪一列" {
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]                       # 3 欄（fixture）
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/** | src/web/** | db |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]                       # 4 欄（獨佔資源選填）
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* | db |$#| backend | src/api/** | src/web/** | db | x |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 所有權 backend: 每列須 3 或 4 欄"* ]]; [[ "$output" == *"得到 5 欄"* ]]
  fixture_brief "$d"; sed -i 's#^| qa | tests/\*\* | — |$#| qa | tests/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 所有權 qa: 每列須 3 或 4 欄"* ]]; [[ "$output" == *"得到 2 欄"* ]]
}
@test "bklog AC9: 波次表每列固定 7 欄，\| 不算分隔" {
  sed -i 's#^| 1 | 實作 | backend | POST /login | M |#| 1 | 實作 | backend | 拆 a\\|b | M |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]                       # 跳脫的管線：仍 7 欄，難度沒錯位
  fixture_brief "$d"; sed -i 's#^| 1 | 實作 | backend | POST /login | M |#| 1 | 實作 | backend | 拆 a|b | M |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 波次表 1 backend: 每列須 7 欄，得到 8 欄"* ]]
  fixture_brief "$d"; sed -i 's#^| 1 | 實作 | qa | 驗 API | S | 全過 | |$#| 1 | 實作 | qa | 驗 API | S | 全過 |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 波次表 1 qa: 每列須 7 欄，得到 6 欄"* ]]
}

# ── bklog AC10：契約欄的 <成員>@波<N> ──────────────────────────────────────
@test "bklog AC10: 擁有者／消費者寫 <成員>@波<N> 合法時照過" {
  sed -i 's/^| login API | backend | frontend-cart, qa |/| login API | backend@波1 | frontend-cart@波2, qa@波1 |/' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}
@test "bklog AC10: @波N 的成員不存在要 FAIL" {
  sed -i 's/^| login API | backend | frontend-cart, qa |/| login API | ghost@波1 | frontend-cart, qa |/' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 共用契約 login API: 擁有者 ghost@波1 不在檔案所有權表"* ]]
}
@test "bklog AC10: @波N 的波號不存在要 FAIL" {
  sed -i 's/^| login API | backend | frontend-cart, qa |/| login API | backend | frontend-cart@波9, qa |/' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 共用契約 login API: 消費者 frontend-cart@波9 的波 9 不在波次表"* ]]
}
@test "bklog AC10: @波N 的成員不在那一波要 FAIL" {
  sed -i 's/^| login API | backend | frontend-cart, qa |/| login API | backend@波2 | frontend-cart, qa |/' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 共用契約 login API: 擁有者 backend@波2 不在第 2 波"* ]]
}

# ── bklog AC8：無主測試檔 WARN ──────────────────────────────────────────────
# 測試檔要在 git ls-files 裡才算：fixture 的 $PROJECT 只有一個空 commit，這裡補進版控。
ac8_repo() {
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/**, lib/auth.sh, docs/auth.md | src/web/** |#' "$b"
  mkdir -p "$PROJECT/spec" "$PROJECT/tests" "$PROJECT/lib"
  echo 'source lib/auth.sh' > "$PROJECT/spec/auth.spec.js"
  echo 'load auth.sh' > "$PROJECT/tests/auth.bats"
  echo 'see auth.sh' > "$PROJECT/spec/notes.md"             # 不是測試檔
  echo 'docs/auth.md' > "$PROJECT/spec/doc.test.js"         # 只引用 .md 來源
  echo 'lib/*.sh' > "$PROJECT/spec/glob.test.js"            # 只引用 glob 來源（src/api/** 的「**」）
  : > "$PROJECT/lib/auth.sh"
  git -C "$PROJECT" add spec tests lib && git -C "$PROJECT" commit -qm fixtures
}
@test "bklog AC8: 無人擁有的測試檔引用了成員的可改檔 → WARN，exit 0" {
  ac8_repo
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 所有權: spec/auth.spec.js 引用了 auth.sh（backend 的可改檔），但沒人擁有它（改行為時斷言舊行為的測試會紅）"* ]]
  [ "$(printf '%s\n' "$output" | grep -c '^WARN 所有權:')" -eq 1 ]   # tests/auth.bats 有主（qa 的 tests/**）
}
@test "bklog AC8: 測試檔有人擁有就不 WARN" {
  ac8_repo
  sed -i 's#^| qa | tests/\*\* | — |$#| qa | tests/**, spec/** | — |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}
@test "bklog AC8: glob 路徑與 .md 來源不觸發" {
  ac8_repo
  sed -i 's#| src/api/\*\*, lib/auth.sh, docs/auth.md |#| src/api/**, lib/*.sh, docs/auth.md |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  refute_grep -q 'doc.test.js' <<< "$output"; refute_grep -q 'glob.test.js' <<< "$output"
}
@test "bklog AC8: 多 repo 各在自己的 ls-files 裡找，路徑帶 <名>:" {
  multirepo_mode; multirepo_brief
  sed -i 's#^| backend | api:src/\*\* |#| backend | api:src/**, api:lib/client.sh |#' "$b"
  api="$REPO_API"
  mkdir -p "$api/spec" "$PROJECT/spec"
  echo 'client.sh' > "$api/spec/client.spec.js"; git -C "$api" add spec && git -C "$api" commit -qm t
  echo 'client.sh' > "$PROJECT/spec/client.spec.js"; git -C "$PROJECT" add spec && git -C "$PROJECT" commit -qm t   # 別的 repo 的同名引用不算
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 所有權: api:spec/client.spec.js 引用了 client.sh（backend 的可改檔）"* ]]
  refute_grep -q 'main:spec/client.spec.js' <<< "$output"
}

@test "bklog: dk_glob_check 在 pipefail 下不會偶發誤判「未知的 repo 名字」（SIGPIPE 回歸）" {
  # printf … | grep -qx：grep 命中第一列就退出，printf 偶爾還沒寫完 → SIGPIPE → pipefail 下整條
  # 管線非零，合法的 main: 被判成未知（base 實測直呼 3000 次 20 次）。舊寫法下 1500 次實測紅率約九成（400 次約四成）。
  multirepo_mode
  run bash -c 'set -euo pipefail; . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/repos.sh"; dk_settings
    for i in $(seq 1 1500); do dk_glob_check "" "main:tests/**" >/dev/null || { echo "誤判 at $i"; exit 1; }; done; echo ok'
  [ "$status" -eq 0 ]; [ "$output" = ok ]
}
# ── bklog 波 2 Minor ③：重疊判斷的可改欄也要跳脫感知地切 ──────────────────────
@test "bklog Minor③: 可改欄含 \| 時重疊判斷不錯位（不漏判、不誤判）" {
  # 裸 awk -F'|' 會在 \| 那裡切斷可改欄：後面的 src/api/** 整段遺失 → 漏判與 it 的重疊
  sed -i 's#^| backend | src/api/\*\* |#| backend | x\\|y, src/api/** |#' "$b"
  printf '| it | src/api/types.ts | — |\n' | sed -i '/^| qa | tests/r /dev/stdin' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 所有權 backend/it: 可改範圍重疊"* ]]
  # 兩條不同的 glob 共用 \| 之前的前綴：切斷後會變成同一條 "src/a\" → 誤判重疊
  fixture_brief "$d"; sed -i 's#^| backend | src/api/\*\* |#| backend | src/a\\|b |#; s#^| frontend-cart | src/web/\*\* |#| frontend-cart | src/a\\|c |#' "$b"
  run dk-brief-check; refute_grep -q '重疊' <<< "$output"
}
@test "bklog Minor②: 欄數閘走 dk_brief_ncols，不再內聯一份切欄 awk" {
  grep -q 'dk_brief_ncols' "$DK_ROOT/bin/dk-brief-check"
  refute_grep -q 'print nf' "$DK_ROOT/bin/dk-brief-check"
}

@test "rest AC6: 「做什麼」欄含 \| 時取波次成員照常（dev 計數與獨佔資源）" {
  # 回歸守護，不要求取紅：舊碼只取第 1、3 欄，「做什麼」（第 4 欄）的 \| 本來就不影響；
  # 136／143 行改走跳脫感知切欄只為一致，這條守的是改完成員照樣取得到。
  sed -i 's#^| 1 | 實作 | backend | POST /login | M |#| 1 | 實作 | backend | 拆 a\\|b | M |#' "$b"
  sed -i 's#^| 1 | 實作 | qa | 驗 API | S |#| 1 | 實作 | qa | 驗 x\\|y | S |#' "$b"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/** | src/web/** | db |#' "$b"
  sed -i 's#^| qa | tests/\*\* | — |$#| qa | tests/** | — | db |#' "$b"
  printf '| backend-b | db/b/** | — |\n' | sed -i '/^| qa | tests/r /dev/stdin' "$b"
  printf '| 1 | 實作 | backend-b | 表 c\\|d | S | 過 | |\n' | sed -i '/^| 1 | 實作 | qa/r /dev/stdin' "$b"
  grep -qF '| 拆 a\|b |' "$b"; grep -qF '| 驗 x\|y |' "$b"; grep -qF '| 表 c\|d |' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]
  [[ "$output" == *"獨佔資源 db 同時被 backend 與 qa 宣告"* ]] || { echo "$output"; false; }
  echo 'DK_TAB1_SLOTS="1"' >> "$DK_ROOT/settings.env"
  run dk-brief-check
  [[ "$output" == *"WARN 波次表 1: dev 成員 2 位超過 tab 1 的 1 格"* ]] || { echo "$output"; false; }
}

# --- 占位所有權與 qa 的 — ---------------------------------------------------

@test "qa（group: review）的可改欄可以寫 —；dev 不行" {
  sed -i 's#^| qa | tests/\*\* | — |#| qa | — | src/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  fixture_brief "$d"; sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |#| backend | — | src/web/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 所有權 backend: 可改欄為空（只有 qa 這類 group: review 的成員可以寫 —）"* ]]
}
@test "可改欄的 glob 在 brief 別處被寫成占位／不得寫入 → FAIL 指出行號" {
  sed -i 's#^| qa | tests/\*\* | — |#| qa | tests/**, scripts/qa/login/** | — |#' "$b"
  sed -i 's#^bash 3.2+；不得使用 bash 4 語法$#&\nqa 的探測腳本一律放 scratchpad，`scripts/qa/login/**` 只是占位、不得寫入。#' "$b"
  ln=$(grep -n '只是占位' "$b" | cut -d: -f1)
  run dk-brief-check; [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL 所有權 qa: 可改欄的 scripts/qa/login/** 在第 $ln 行被寫成占位／不得寫入"* ]]
  [[ "$output" != *"tests/**"*"占位"* ]]
}

# --- 同一波 dev 的負載（只 WARN） --------------------------------------------

@test "同一波 dev 檔位不同且 AC 數差 1.5 倍以上 → WARN 工作量不均，列出每位的檔位與 AC 數" {
  sed -i 's#^| 1 | 實作 | qa | 驗 API | S | 全過 | |$#| 1 | 實作 | frontend-cart | 主題換皮（AC4）、摘要卡（AC5）、活動欄（AC6） | L | AC4–AC8 綠 | |\n&#' "$b"
  sed -i 's#^| 1 | 實作 | backend | POST /login | M | 測試過 | 預設 |$#| 1 | 實作 | backend | API（AC1）、fixture（AC3） | M | AC1–AC3 綠 | 預設 |#' "$b"
  sed -i 's#^| 2 | 實作 | frontend-cart | 表單 | S | 可用 | kinds: claude codex |$#| 2 | 實作 | backend | 收尾 | S | 可用 | kinds: claude codex |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 波次表 1: dev 工作量不均（backend M AC×3、frontend-cart L AC×5）"* ]]
}
@test "檔位相同、AC 差不多的同一波不吵；型態「待命」的不算" {
  sed -i 's#^| 1 | 實作 | qa | 驗 API | S | 全過 | |$#| 1 | 實作 | frontend-cart | AC4、AC5 | M | 綠 | |\n&#' "$b"
  sed -i 's#^| 1 | 實作 | backend | POST /login | M | 測試過 | 預設 |$#| 1 | 實作 | backend | AC1–AC3 | M | 綠 | 預設 |#' "$b"
  sed -i 's#^| 2 | 實作 | frontend-cart | 表單 | S | 可用 | kinds: claude codex |$#| 2 | 實作 | backend | 收尾 | M | 可用 | kinds: claude codex |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  sed -i 's#^| 1 | 實作 | frontend-cart | AC4、AC5 | M |#| 1 | 待命 | frontend-cart | 只修 qa 的 BUG | S |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}
@test "同一個角色在同一波拆成兩位、彼此之間沒有共用契約 → WARN；補上契約就不吵" {
  sed -i 's#^| frontend-cart | src/web/\*\* | src/api/types.ts |$#| frontend-cart | src/web/cart/** | src/api/types.ts |\n| frontend-shell | src/web/shell/** | src/api/types.ts |#' "$b"
  sed -i 's#^| 2 | 實作 | frontend-cart | 表單 | S | 可用 | kinds: claude codex |$#&\n| 2 | 實作 | frontend-shell | 殼層 | S | 可用 | |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 波次表 2: frontend-cart 與 frontend-shell 是同一個角色拆成的兩位，共用契約裡沒有它們之間的契約"* ]]
  sed -i 's#^| login API | backend | frontend-cart, qa |.*$#&\n| 殼層 hooks | frontend-shell@波2 | frontend-cart@波2 | useCart() | 動它要先 ESCALATE |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}

@test "結案方式: 三個合法值各過（有無尾註皆可）、非法值 FAIL 並列出三個合法值、沒有這一行照過" {
  for v in 等人 自動合併 "自動合併並關 tab"; do
    fixture_brief "$d"; sed -i "3a 結案方式：$v   （關卡①由人決定：等人｜自動合併｜自動合併並關 tab）" "$b"
    run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
    fixture_brief "$d"; sed -i "3a 結案方式：$v" "$b"
    run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  done
  fixture_brief "$d"; sed -i "3a 結案方式：自動合併 並關 tab   （尾註）" "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 結案方式"* ]]
  [[ "$output" == *"等人"* && "$output" == *"自動合併"* && "$output" == *"自動合併並關 tab"* ]]; [[ "$output" == *"1 FAIL"* ]]
  fixture_brief "$d"; sed -i "3a 結案方式：" "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 結案方式"* ]]
  fixture_brief "$d"   # 舊 brief：沒有這一行，不 FAIL 也不 WARN
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}

# ── 並跑（跨任務重疊檢查）：只 WARN 不 FAIL ───────────────────────────────────────
# other_task SHORT DISPLAY STATUS GLOBS —— 造一個別的任務：資料夾（.task.env＋只有所有權表的 brief）與 INDEX 列。
# 不用 fixture_task：它會把 pane 綁到新任務、還會切 worktree。GLOBS 是 backend 那一列的可改欄原文。
other_task() {
  local od="$DK_ROOT/tasks/2026-12-01-$1"
  mkdir -p "$od"
  printf 'DK_SHORT="%s"\nDK_DISPLAY="%s"\n' "$1" "$2" > "$od/.task.env"
  printf '# %s\n\n## 檔案所有權\n| 成員 | 可改 | 只讀 |\n|---|---|---|\n| backend | %s | — |\n\n## 波次表\n' "$2" "$4" > "$od/brief.md"
  printf '| 2026-12-01 | %s | task | %s | — |\n' "${2//|/／}" "$3" >> "$DK_ROOT/tasks/INDEX.md"
}
@test "並跑: 兩個任務同一個非熱點檔 → WARN 列出那一對，exit 0，不印 OK 也不印「並跑：可」" {
  other_task rival 對手任務 running 'src/api/types.ts'
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/types.ts | src/web/** |#' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 rival（進行中）: 與本任務重疊：src/api/types.ts↔src/api/types.ts"* ]]
  [ "$output" != OK ]; refute_grep -q '並跑：可' <<< "$output"; refute_grep -q FAIL <<< "$output"
}
@test "並跑: 我方 dir/** 包住對方的檔 → WARN；對方 dir/** 包住我方的檔也是；一對一行、多對用、串起" {
  other_task rival 對手任務 running 'src/api/x.ts, src/web/**'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 rival（進行中）: 與本任務重疊：src/api/**↔src/api/x.ts、src/web/**↔src/web/**"* ]]
  [ "$(grep -c '^WARN 並跑 rival' <<< "$output")" -eq 1 ]
  other_task wide 寬任務 running 'tests/**'
  run dk-brief-check; [[ "$output" == *"WARN 並跑 wide（進行中）: 與本任務重疊：tests/**↔tests/**"* ]]
}
@test "並跑: 熱點字面相等 → INFO（不計 WARN）、仍以 OK 收尾、印「並跑：可」" {
  echo 'DK_HOTSPOTS="CHANGELOG.md README.md"' >> "$DK_ROOT/settings.env"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/**, CHANGELOG.md | src/web/** |#' "$b"
  other_task rival 對手任務 running 'CHANGELOG.md'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"INFO 並跑 rival（進行中）: 只重疊熱點 CHANGELOG.md（可並跑，合併時預期機械式衝突）"* ]]
  [[ "$output" == *"並跑：可（rival（進行中））"* ]]
  refute_grep -q '^WARN' <<< "$output"
  [ "${lines[$((${#lines[@]}-1))]}" = OK ]
}
@test "並跑: 熱點被 dir/** 包住不算熱點 → WARN" {
  echo 'DK_HOTSPOTS="docs/CHANGELOG.md"' >> "$DK_ROOT/settings.env"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | docs/**, src/api/** | src/web/** |#' "$b"
  other_task rival 對手任務 running 'docs/CHANGELOG.md'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 rival（進行中）: 與本任務重疊：docs/**↔docs/CHANGELOG.md"* ]]
  refute_grep -q '^INFO' <<< "$output"
}
@test "並跑: 同一個對手一對是熱點、一對不是 → 只印 WARN（每一對都列，含熱點那對），不另印 INFO" {
  echo 'DK_HOTSPOTS="CHANGELOG.md"' >> "$DK_ROOT/settings.env"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | src/api/**, CHANGELOG.md | src/web/** |#' "$b"
  other_task rival 對手任務 running 'CHANGELOG.md, src/api/x.ts'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 rival（進行中）: 與本任務重疊：src/api/**↔src/api/x.ts、CHANGELOG.md↔CHANGELOG.md"* ]]
  refute_grep -q '^INFO 並跑 rival' <<< "$output"
}
@test "並跑: 對方是 planning → 標「計畫中」" {
  other_task later 之後的任務 planning 'src/web/**'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 later（計畫中）: 與本任務重疊：src/web/**↔src/web/**"* ]]
}
@test "並跑: 沒有重疊 → 「並跑：可（…）」列出每個進行中任務與狀態，最後仍是 OK" {
  other_task a 任務甲 running 'lib/a/**'; other_task b 任務乙 planning 'lib/b/**'
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"並跑：可（a（進行中）、b（計畫中））"* ]]
  [ "${lines[$((${#lines[@]}-1))]}" = OK ]
}
@test "並跑: 對方 INDEX 狀態是 done／abandoned 不比；INDEX 沒有那一列也不比" {
  other_task old1 舊任務一 done 'src/api/**'; other_task old2 舊任務二 abandoned 'src/api/**'
  mkdir -p "$DK_ROOT/tasks/2026-12-01-ghost"; printf 'DK_SHORT="ghost"\nDK_DISPLAY="沒列的任務"\n' > "$DK_ROOT/tasks/2026-12-01-ghost/.task.env"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}
@test "並跑: 資料夾沒有 .task.env 不算任務" {
  other_task noenv 無環境檔 running 'src/api/**'; rm "$DK_ROOT/tasks/2026-12-01-noenv/.task.env"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}
@test "並跑: 自己不跟自己比（自己的 INDEX 列是 running 也一樣）" {
  printf '| 2026-12-01 | 使用者登入 | task | running | — |\n' >> "$DK_ROOT/tasks/INDEX.md"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  run dk-brief-check "$b"; [ "$output" = OK ]
}
@test "並跑: 對方 brief 缺檔或沒有所有權列 → 「讀不到所有權表」WARN（無短名括號）" {
  other_task gone 不見的任務 running 'src/api/**'; rm "$DK_ROOT/tasks/2026-12-01-gone/brief.md"
  other_task bare 空殼任務 planning 'src/api/**'; printf '# 空殼\n' > "$DK_ROOT/tasks/2026-12-01-bare/brief.md"
  run dk-brief-check; [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 並跑 gone: 讀不到所有權表，無法比對"* ]]
  [[ "$output" == *"WARN 並跑 bare: 讀不到所有權表，無法比對"* ]]
  refute_grep -q '並跑：可' <<< "$output"
}
@test "並跑: 不 source 對方的 .task.env（裡頭的指令不會被執行）、不寫任何檔" {
  other_task rival 對手任務 running 'lib/z/**'
  echo "touch $PROJECT/pwned" >> "$DK_ROOT/tasks/2026-12-01-rival/.task.env"
  before=$(find "$DK_ROOT/tasks" -type f -exec md5sum {} + | sort | md5sum)
  run dk-brief-check; [ "$status" -eq 0 ]
  [ ! -e "$PROJECT/pwned" ]
  [ "$(find "$DK_ROOT/tasks" -type f -exec md5sum {} + | sort | md5sum)" = "$before" ]
}
@test "並跑: DK_DISPLAY 含 | 時 INDEX 那一列寫成 ／ 也對得到" {
  other_task pipe 'A|B任務' running 'src/api/**'
  run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 並跑 pipe（進行中）"* ]]
}
@test "並跑: settings.env 沒有 DK_HOTSPOTS 這個鍵 → 視為空（全部算 WARN）" {
  sed -i '/^DK_HOTSPOTS=/d' "$DK_ROOT/settings.env"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | CHANGELOG.md | src/web/** |#' "$b"
  other_task rival 對手任務 running 'CHANGELOG.md'
  run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 並跑 rival（進行中）: 與本任務重疊：CHANGELOG.md↔CHANGELOG.md"* ]]
}
@test "並跑: 多 repo 前綴不同不算重疊，前綴相同才算" {
  setup_multirepo; rm "$d/.repos"   # 計畫階段（還沒有 .repos）：repo 名字取自 DK_REPOS
  sed -i -e 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | api:src/x.ts | api:src/web/** |#' \
         -e 's#^| frontend-cart | src/web/\*\* | src/api/types.ts |$#| frontend-cart | shared:lib/** | api:src/api/types.ts |#' \
         -e 's#^| qa | tests/\*\* | — |$#| qa | shared:tests/** | — |#' "$b"
  other_task rival 對手任務 running 'shared:src/x.ts, main:lib/a/**'
  run dk-brief-check; [ "$status" -eq 0 ]
  refute_grep -q '^WARN 並跑' <<< "$output"; [[ "$output" == *"並跑：可（rival（進行中））"* ]]
  other_task rival2 對手二 running 'api:src/x.ts'
  run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 並跑 rival2（進行中）: 與本任務重疊：api:src/x.ts↔api:src/x.ts"* ]]
}
@test "夾具: 來源 repo 的 HEAD 裡 commit 了一個 running 的任務，setup_project 之後 dk-brief-check 仍是 OK" {
  src=$(mktemp -d)
  cp -r "$REPO_ROOT/.dkbo" "$src/.dkbo"; rm -rf "$src"/.dkbo/tasks/2026-*; : > "$src/.dkbo/.sessions/.gitkeep"
  mkdir -p "$src/tests"; cp -r "$REPO_ROOT/tests/stub" "$src/tests/stub"
  printf '| 日期 | 名稱 | 型態 | 狀態 | 一句結論 |\n|---|---|---|---|---|\n| 2026-12-01 | 進行中的任務 | task | running | — |\n| 2026-12-02 | 規劃中的任務 | task | planning | — |\n| 2026-12-03 | 沒有資料夾的任務 | task | running | — |\n' > "$src/.dkbo/tasks/INDEX.md"
  for t in 2026-12-01-live:進行中的任務 2026-12-02-plan:規劃中的任務; do
    mkdir -p "$src/.dkbo/tasks/${t%%:*}"
    printf 'DK_SHORT="x"\nDK_DISPLAY="%s"\n' "${t#*:}" > "$src/.dkbo/tasks/${t%%:*}/.task.env"
    printf '## 檔案所有權\n| 成員 | 可改 | 只讀 |\n|---|---|---|\n| backend | src/api/** | — |\n' > "$src/.dkbo/tasks/${t%%:*}/brief.md"
  done
  git -C "$src" init -q; git -C "$src" add -A; git -C "$src" -c user.name=t -c user.email=t@t commit -q -m base
  teardown_project
  REPO_ROOT="$src" setup_project
  [ ! -e "$DK_ROOT/tasks/2026-12-01-live" ]; [ ! -e "$DK_ROOT/tasks/2026-12-02-plan" ]
  grep -q '進行中的任務' "$DK_ROOT/tasks/INDEX.md"      # INDEX 列不動：夾具的 INDEX 可能有沒有資料夾的 planning／running 列
  d=$(fixture_task login 使用者登入); fixture_brief "$d"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  rm -rf "$src"
}
@test "夾具: 已完成（done）的任務資料夾照樣帶進夾具" {
  src=$(mktemp -d)
  cp -r "$REPO_ROOT/.dkbo" "$src/.dkbo"; rm -rf "$src"/.dkbo/tasks/2026-*
  mkdir -p "$src/tests"; cp -r "$REPO_ROOT/tests/stub" "$src/tests/stub"
  printf '| 日期 | 名稱 | 型態 | 狀態 | 一句結論 |\n|---|---|---|---|---|\n| 2026-12-01 | 做完的任務 | task | done | merged abc |\n' > "$src/.dkbo/tasks/INDEX.md"
  mkdir -p "$src/.dkbo/tasks/2026-12-01-fin"; printf 'DK_SHORT="fin"\nDK_DISPLAY="做完的任務"\n' > "$src/.dkbo/tasks/2026-12-01-fin/.task.env"
  git -C "$src" init -q; git -C "$src" add -A; git -C "$src" -c user.name=t -c user.email=t@t commit -q -m base
  teardown_project
  REPO_ROOT="$src" setup_project
  [ -f "$DK_ROOT/tasks/2026-12-01-fin/.task.env" ]
  rm -rf "$src"
}

# ── 流程級別與檢查方法（lanes AC1、AC2）───────────────────────────────────────────
level_brief() { # 級別值 — 1 波、2 位成員、沒有 L、每條 AC 都有檢查方法的 brief
  fixture_brief "$d"
  sed -i '/^| 2 | 實作 | frontend-cart /d' "$b"
  sed -i 's/^\(- \[ \] .*\)$/\1（檢查：bats 綠）/' "$b"
  sed -i "3a 級別：$1" "$b"
}
break_waves()   { printf '| 2 | 實作 | frontend-cart | 表單 | S | 可用 | 預設 |\n' >> "$b"; }
break_members() { # 同一波 4 位
  sed -i '/^| qa | tests/a | backend-b | db/** | — |\n| backend-c | ops/** | — |' "$b"
  printf '| 1 | 實作 | backend-b | 遷移 | M | 過 | |\n| 1 | 實作 | backend-c | 部署 | M | 過 | |\n' >> "$b"
}
break_tier()    { sed -i 's#^| 1 | 實作 | backend | POST /login | M |#| 1 | 實作 | backend | POST /login | L |#' "$b"; }

@test "lanes AC1: 四個合法值各過（有無尾註皆可）" {
  local v
  for v in 中 大 "中（人指定）" "大（人指定）"; do
    level_brief "$v"; run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
    level_brief "$v   （預設取高的一級）"; run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
  done
}

@test "lanes AC1: 非法值與空值 FAIL 並列出四個值" {
  local v
  for v in 小 "" "中 （人指定）" "大（人指定）（說明）"; do
    level_brief "$v"; run dk-brief-check; [ "$status" -eq 1 ]
    [[ "$output" == *"FAIL 級別: 值須為 中、大、中（人指定）、大（人指定）"* ]]; [[ "$output" == *"1 FAIL"* ]]
  done
}

@test "lanes AC1: 中 超過 1 波／超過 3 位成員／有 L 各 FAIL 並寫明哪一條、改成 大" {
  local c
  for c in "waves:波次表有 2 波" "members:成員有 4 位" "tier:難度 L"; do
    level_brief 中; "break_${c%%:*}"
    run dk-brief-check; [ "$status" -eq 1 ]
    [[ "$output" == *"FAIL 級別: "*"${c#*:}"*"改成 大"* ]]; [[ "$output" == *"1 FAIL"* ]]
  done
}

@test "lanes AC1: 中（人指定）同樣三種情況只 WARN；大 不檢查" {
  local c
  for c in "waves:波次表有 2 波" "members:成員有 4 位" "tier:難度 L"; do
    level_brief "中（人指定）"; "break_${c%%:*}"
    run dk-brief-check; [ "$status" -eq 0 ]; [[ "$output" == *"WARN 級別: "*"${c#*:}"* ]]; refute_grep FAIL <<< "$output"
    level_brief 大; "break_${c%%:*}"
    run dk-brief-check; [ "$status" -eq 0 ]; refute_grep 級別 <<< "$output"
  done
}

@test "lanes AC1: 沒有級別行的舊 brief，2 波加 L 也照過、輸出不變" {
  fixture_brief "$d"; break_tier
  run dk-brief-check; [ "$status" -eq 0 ]; refute_grep -e 級別 -e '檢查' <<< "$output"
  fixture_brief "$d"; run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}

@test "lanes AC2: 缺 0 條檢查方法 → OK（含整句裡另外提到「檢查：」）" {
  level_brief 大; sed -i 's/^- \[ \] renderLogin.*$/- [x] 缺「檢查：」會擋（檢查：跑 16）/' "$b"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}

@test "lanes AC2: 缺 2 條 → 逐條點出第幾條" {
  level_brief 大
  sed -i 's/^\(- \[ \] POST.*\)（檢查：bats 綠）$/\1/' "$b"
  sed -i '/^- \[ \] renderLogin/a - [ ] 第三條（檢查：bats 綠）\n- [ ] 第四條' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL 驗收標準 第 1 條"* ]]; [[ "$output" == *"FAIL 驗收標準 第 4 條"* ]]; [[ "$output" == *"2 FAIL"* ]]
  refute_grep -e '第 2 條' -e '第 3 條' <<< "$output"
}

@test "lanes AC2: 「檢查：」後面是空白 → FAIL" {
  local tail
  for tail in "（檢查：）" "（檢查：  ）" "（檢查：　）" "檢查： " "要有「檢查：」（檢查：）"; do
    level_brief 大; sed -i "s/^\(- \[ \] POST.*\)（檢查：bats 綠）\$/\1$tail/" "$b"
    run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 驗收標準 第 1 條"* ]]; [[ "$output" == *"1 FAIL"* ]]
  done
}

@test "lanes AC2: 沒有級別行的舊 brief 不檢查" {
  fixture_brief "$d"   # AC 兩條都沒有檢查方法
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ]
}

@test "lanes AC2: 範本的 AC 範例帶檢查方法，沒填就 FAIL" {
  local t="$DK_ROOT/templates/brief.md"
  grep -q '能用數字就用數字' "$t"; grep -q '^- \[ \] AC1.*（檢查：）' "$t"
  level_brief 大; sed -i 's/^- \[ \] POST.*$/'"$(grep '^- \[ \] AC1' "$t")"'/' "$b"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"FAIL 驗收標準 第 1 條"* ]]
}

# --- subworker AC3(d) ------------------------------------------------------------------
@test "subworker: 子代理任務的 brief 有非 claude 的成員或審查欄 → 各印 WARN，仍 exit 0；多窗格任務不印" {
  sed -i 's/^kind: claude/kind: codex/' "$DK_ROOT/roles/backend.md"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$output" = OK ] || { echo "$output"; false; }
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "${#lines[@]}" -eq 2 ] || { echo "$output"; false; }
  [[ "${lines[0]}" == "WARN 波次表 1 backend: "*codex*"--kind claude"*"--workers panes"* ]]
  [[ "${lines[1]}" == "WARN 波次表 2: 審查欄"*codex*"--kinds claude"* ]]
}
@test "subworker: 審查欄是預設時看專案的 DK_REVIEW_KINDS" {
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"; sed -i 's/kinds: claude codex/預設/' "$b"
  run dk-brief-check; [ "$output" = OK ]
  echo 'DK_REVIEW_KINDS="claude agy"' >> "$DK_ROOT/settings.env"
  run dk-brief-check; [ "$status" -eq 0 ]; [ "$(grep -c '^WARN 波次表 [12]: 審查欄.*agy' <<< "$output")" -eq 2 ]
}
