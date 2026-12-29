load ../helpers
# dk-tier：審查分級。規則在 lib/tier.sh；這裡測判定本身與它接到 dk-wave-close、dk-task-close 之後的結果。
# dk-review 的派法在 20_review、程式雜務在 11_chore、統計在 41_metrics。
setup() {
  setup_project; sed -i 's/^DK_RISK_PATHS=.*/DK_RISK_PATHS=""/' "$DK_ROOT/settings.env"
  d=$(fixture_task login 使用者登入); fixture_brief "$d"; dk-wave-open 1 >/dev/null; W="$WORKTREE_PATH"
}
teardown() { teardown_project; }

put() { # PATH 行數 [每行內容] — 在 worktree 寫一個檔
  mkdir -p "$(dirname "$W/$1")"; awk -v n="$2" -v s="${3:-x = 1}" 'BEGIN { for (i = 0; i < n; i++) print s }' > "$W/$1"
}
commit() { git -C "$W" add -A; git -C "$W" commit -q --allow-empty -m "${1:-c}"; }
rebase_wave() { commit base; sed -i "s/ wave-open 1 repo main base .*/ wave-open 1 repo main base $(git -C "$W" rev-parse --short=7 HEAD)/" "$d/process.md"; }   # 現在的內容當成波的起點
tier() { run dk-tier "$@"; [ "$status" -eq 0 ] || { echo "$output"; false; }; }
field() { sed -n "s/^$1：//p" <<< "$output"; }
is() { # 等級 [行數]
  [ "$(field 等級)" = "$1" ] && { [ -z "${2:-}" ] || [ "$(field 行數)" = "$2" ]; } || { echo "期望 $*，得到：$output"; false; }
}
risky() { # PATH 內容 類別 — 單獨一個一行的檔要判成 heavy、列出那個類別與檔名
  rm -rf "$W/src" "$W/db" "$W/ops"; put "$1" 1 "$2"; tier; is heavy
  [[ "$(field 危險類別)" == *"$3（$1）"* ]] || { echo "$1 / $2 沒判成 $3：$output"; false; }
  rm -f "$W/$1"
}
harmless() { rm -rf "$W/src"; put "$1" 1 "$2"; tier; is small 1; [ "$(field 危險類別)" = 無 ]; rm -f "$W/$1"; }

@test "tier 行數邊界：130 是 small、131 是 medium、400 是 medium、401 是 heavy；五行欄位齊全" {
  put src/a.ts 130; tier; is small 130; [ "$(field 程式檔)" = 1 ]; [ "$(field 危險類別)" = 無 ]; [ -n "$(field 理由)" ]
  put src/a.ts 131; tier; is medium 131
  put src/a.ts 400; tier; is medium 400
  put src/a.ts 401; tier; is heavy 401; [[ "$(field 理由)" == *400* ]]
}
@test "tier 檔數邊界：20 個程式檔不是 heavy、21 個是；圖片不算程式檔" {
  local i; for i in $(seq 20); do put "src/f$i.ts" 1; done
  put src/logo.svg 500; printf '\0\1' > "$W/src/a.png"
  tier; is small 20; [ "$(field 程式檔)" = 20 ]
  put src/f21.ts 1; tier; is heavy 21; [[ "$(field 理由)" == *20* ]]
}
@test "tier 行數＝增＋刪，含未 commit 與未追蹤；測試、文件、changes/、任務紀錄不算" {
  put src/a.ts 100; rebase_wave
  put src/a.ts 40 "y = 2"; put src/new.ts 5; tier; is medium 145
  git -C "$W" checkout -q src/a.ts
  put tests/a.bats 500 "rm -rf /"; put src/a.test.ts 500 login; put src/__tests__/b.ts 500; put pkg/x_test.go 500; put docs/a.md 500
  put README.md 500 "password"; put changes/x.md 500; put .dkbo/tasks/t/state.sh 500 "flock 9"; put .dkbo/skills/run/SKILL.md 500 "git push --force"
  tier; is small 5; [ "$(field 程式檔)" = 1 ]
}
@test "tier 改名：舊檔與新檔都算，把程式搬進 docs/ 或 tests/ 不會變成 0 行" {
  put src/a.ts 140; rebase_wave
  mkdir -p "$W/docs"; mv "$W/src/a.ts" "$W/docs/a.md"; tier; is medium 140
}
@test "tier 通用危險類別：看路徑" {
  risky src/auth/x.ts "x" 登入與權限; risky src/LoginForm.tsx "x" 登入與權限
  risky src/billing.ts "x" 金流; risky db/migrations/001.ts "x" "資料庫 migration"; risky db/a.sql "x" "資料庫 migration"
  risky src/purge.ts "x" 刪除或覆蓋資料; risky src/lock.ts "x" 併發與鎖
  risky .env.production "x" 密鑰; risky ops/server.pem "x" 密鑰
  risky .github/workflows/ci.yml "x" "CI 設定"; risky .gitlab-ci.yml "x" "CI 設定"; risky Jenkinsfile "x" "CI 設定"
}
@test "tier 通用危險類別：看新增的行" {
  risky src/a.ts "if (!isAdmin) return" 登入與權限; risky src/a.ts "user.passwordHash = h" 登入與權限
  risky src/a.ts "createRefund(id)" 金流; risky src/a.ts "ALTER TABLE users ADD COLUMN x" "資料庫 migration"
  risky src/a.sh 'rm -rf "$x"' 刪除或覆蓋資料; risky src/a.sh 'rm -f -r x' 刪除或覆蓋資料; risky src/a.ts "db.user.deleteMany()" 刪除或覆蓋資料
  risky src/a.ts "UPDATE users SET a = 1" 刪除或覆蓋資料; risky src/a.sh "git push origin x --force" 刪除或覆蓋資料
  risky src/a.sh "flock -w 5 9" 併發與鎖; risky src/a.go "var mu sync.Mutex" 併發與鎖
  risky src/a.ts "const k = process.env.STRIPE_API_KEY" 密鑰; risky src/a.ts "clientSecret: s" 密鑰
}
@test "tier 通用危險類別：看刪除的行（拿掉權限檢查那一行也算）" {
  printf 'a\nrequirePermission(user)\nb\n' > "$W/x.ts"; rebase_wave
  printf 'a\nb\n' > "$W/x.ts"; tier; is heavy 1; [[ "$(field 危險類別)" == "登入與權限（x.ts）" ]]
}
@test "tier 沒改到的行不看：檔裡本來就有危險字樣，改別行不算" {
  printf 'flock 9\na\n' > "$W/x.sh"; rebase_wave
  printf 'flock 9\nb\n' > "$W/x.sh"; tier; is small 2
}
@test "tier 常見字不誤判：checkout、truncate、role、block、author、package-lock" {
  harmless src/a.sh "git checkout main"; harmless src/a.tsx '<div role="button" className="truncate block">'
  harmless src/authors.ts "const author = 1"; harmless src/a.sh "cp package-lock.json out/"
}
@test "tier 內容以 ++ 或 -- 開頭、檔名有空白與中文，都對得上檔案" {
  mkdir -p "$W/src"; printf '%s\n' '-- a/src/fake.ts' '++ b/src/fake.ts' > "$W/src/有 空白.lua"; rebase_wave
  printf 'mutex\n' > "$W/src/有 空白.lua"; put src/z.ts 1
  tier; is heavy 4; [ "$(field 危險類別)" = "併發與鎖（src/有 空白.lua）" ]
}
@test "tier DK_RISK_PATHS：目錄/**、單一檔、**/、結尾斜線、多行值；沒設這個鍵照常" {
  sed -i '/^DK_RISK_PATHS=/d' "$DK_ROOT/settings.env"
  put tools/x.sh 1; DK_RISK_PATHS="tools/**" tier; is small 1   # 環境裡殘留的值不算
  printf 'DK_RISK_PATHS="a.c   tools/**"\n' >> "$DK_ROOT/settings.env"; tier; is heavy 1; [ "$(field 危險類別)" = "專案指定路徑（tools/x.sh）" ]
  printf 'DK_RISK_PATHS="tools/"\n' >> "$DK_ROOT/settings.env"; tier; is heavy
  printf 'DK_RISK_PATHS="a.c\ntools/x.sh"\n' >> "$DK_ROOT/settings.env"; tier; is heavy
  printf 'DK_RISK_PATHS="**/x.sh"\n' >> "$DK_ROOT/settings.env"; tier; is heavy
  printf 'DK_RISK_PATHS="tool"\n' >> "$DK_ROOT/settings.env"; tier; is small
  printf 'DK_RISK_PATHS="tools/**"\n' > "$DK_ROOT/settings.local.env"; run dk-tier; [[ "$output" == *"等級：small"* ]]   # 本機檔不能改專案的規矩
}
@test "tier 本倉的 DK_RISK_PATHS 列出每一支會放行、合併、推送、刪東西的檔" {
  local f; cp "$REPO_ROOT/.dkbo/settings.env" "$DK_ROOT/settings.env"
  . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/repos.sh"; . "$DK_ROOT/lib/tier.sh"; dk_settings
  for f in .dkbo/hooks/dk-guard .dkbo/bin/dk-{task-close,chore-close,wave-close,ship,pending,queue,boss,ws,tier} .dkbo/lib/tier.sh .dkbo/settings.env tools/release .github/workflows/ci.yml; do
    [ -e "$REPO_ROOT/$f" ]; dk_risk_path main "$f" || { echo "沒列 $f"; false; }
  done
  refute dk_risk_path main .dkbo/bin/dk-timeline
  grep -q '^DK_RISK_PATHS=""' "$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"
}
@test "tier 判不出來一律非零：沒開過的波、起點不存在、worktree 不見、git 失敗、看不到內容的檔" {
  put src/a.ts 1
  run dk-tier 7; [ "$status" -ne 0 ]
  cp "$d/process.md" "$PROJECT/p"; sed -i 's/ repo main base .*/ repo main base deadbee/' "$d/process.md"
  run dk-tier; [ "$status" -ne 0 ]; refute_grep '^等級' <<< "$output"; cp "$PROJECT/p" "$d/process.md"
  printf '*.bin binary\n*.ts -diff\n' > "$W/.gitattributes"; run dk-tier; [ "$status" -ne 0 ]; [[ "$output" == *"src/a.ts"* ]]; rm "$W/.gitattributes"
  mkdir -p "$PROJECT/.bin"; printf '#!/usr/bin/env bash\ncase "$*" in *-U0*) exit 128;; esac\nexec %s "$@"\n' "$(command -v git)" > "$PROJECT/.bin/git"; chmod +x "$PROJECT/.bin/git"
  PATH="$PROJECT/.bin:$PATH" run dk-tier; [ "$status" -ne 0 ]
  tier; is small 1
  mv "$W" "$W.gone"; run dk-tier; [ "$status" -ne 0 ]
}
@test "tier --raise：往上調記理由、之後照上調的；不能往下調、不能平調、要理由" {
  put src/a.ts 1
  run dk-tier 1 --raise heavy ""; [ "$status" -ne 0 ]; run dk-tier 1 --raise small "小"; [ "$status" -eq 2 ]
  tier 1 --raise medium "第一次動這塊"; is medium; grep -q ' tier-raise 1 medium: 第一次動這塊$' "$d/process.md"
  tier; is medium; [[ "$(field 理由)" == *"腳本判 small"*"第一次動這塊"* ]]
  run dk-tier 1 --raise medium "再一次"; [ "$status" -eq 2 ]
  tier 1 --raise heavy "其實更險"; is heavy
  run dk-tier 1 --raise medium "算了"; [ "$status" -eq 2 ]; tier; is heavy
  put src/a.ts 401; sed -i '/tier-raise 1 heavy/d' "$d/process.md"; tier; is heavy 401   # 上調過 medium 不會把 heavy 壓下來
}
@test "tier 多 repo：各 repo 分開算行數、合起來判一個等級；DK_RISK_PATHS 可以只指定某個 repo" {
  teardown_project; setup_project; sed -i 's/^DK_RISK_PATHS=.*/DK_RISK_PATHS=""/' "$DK_ROOT/settings.env"; setup_multirepo
  d=$(fixture_task login 使用者登入); fixture_brief "$d"; dk-wave-open 1 >/dev/null
  W="$PROJECT/.worktrees/login/main"; put src/a.ts 100; W="$PROJECT/.worktrees/login/api"; put src/b.ts 31
  tier; is medium; [ "$(field 行數)" = "131（main 100、api 31、shared 0）" ]; [ "$(field 程式檔)" = 2 ]
  tier --task; is medium
  printf 'DK_RISK_PATHS="main:src/b.ts"\n' >> "$DK_ROOT/settings.env"; tier; is medium
  printf 'DK_RISK_PATHS="api:src/b.ts"\n' >> "$DK_ROOT/settings.env"; tier; is heavy; [[ "$(field 危險類別)" == *"api:src/b.ts"* ]]
  rm -rf "$PROJECT/.worktrees/login/shared"; run dk-tier; [ "$status" -ne 0 ]
}
@test "tier 案例 cifix：12 行、碰 guard 與 CI → heavy（用紀錄裡當時的差異包還原）" {
  sed -n '/^diff --git/,$p' "$REPO_ROOT/.dkbo/tasks/2026-12-23-cifix/waves/1.diff" > "$PROJECT/p.diff"
  [ -s "$PROJECT/p.diff" ] || skip "紀錄裡沒有差異包"
  # 差異包只有片段：照 hunk 還原改之前的檔，再套上去
  mkdir -p "$W/.dkbo/hooks" "$W/.github/workflows" "$W/tests/unit"
  python3 - "$PROJECT/p.diff" "$W" <<'PY'
import re, sys
f = None; old = {}
for l in open(sys.argv[1], encoding="utf-8").read().split("\n"):
    m = re.match(r"diff --git a/(.*) b/", l)
    if m: f = m[1]; h = 0; continue
    m = re.match(r"@@ -(\d+)", l)
    if m:
        h = 1; a = old.setdefault(f, []); a += [""] * (int(m[1]) - 1 - len(a)); continue
    if f and h and l[:1] in (" ", "-"): old[f].append(l[1:])
for f, a in old.items():
    if a: open(f"{sys.argv[2]}/{f}", "w", encoding="utf-8").write("\n".join(a) + "\n")
PY
  rebase_wave; git -C "$W" apply "$PROJECT/p.diff"
  tier; is heavy 12; [[ "$(field 危險類別)" == *"CI 設定"* ]]
  printf 'DK_RISK_PATHS=".dkbo/hooks/dk-guard"\n' >> "$DK_ROOT/settings.env"; tier; [[ "$(field 危險類別)" == *".dkbo/hooks/dk-guard"* ]]
}

# ── 審查後的改動：只改一般文件不用重審 ─────────────────────────────────────
@test "tier 一般文件的判定：changes/*.md、README*、docs/ 算；影響 AI 的文件、測試、程式不算" {
  . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/repos.sh"; . "$DK_ROOT/lib/tier.sh"
  local f
  for f in changes/a.md README README.md README.en.md .dkbo/README.md .dkbo/MANUAL.md docs/a.md docs/x/b.png; do dk_doc_plain "$f" || { echo "$f 應該算"; false; }; done
  for f in .dkbo/skills/run/SKILL.md SKILL.md .dkbo/LEADER.md .dkbo/PROTOCOL.md .dkbo/ENTRY.md AGENTS.md sub/CLAUDE.md docs/Claude.md .dkbo/roles/README.md .dkbo/templates/brief.md \
    .dkbo/methods/debugging.md docs/templates/a.md docs/build.sh changes/x.sh changes/a/b.md README.sh tests/a.bats src/a.ts CHANGELOG.md NOTES.md MANUAL.md; do
    refute dk_doc_plain "$f"
  done
  refute dk_docs_only <<< ""; dk_docs_only <<< $'docs/a b.md\nREADME.md'; refute dk_docs_only <<< $'README.md\nsrc/a.ts'
}
close_after() { # 審查打包之後執行 CMD…，再結波、寫報告、dk-task-close --auto
  put src/api/login.ts 3; put changes/t.md 1; put docs/a.md 2 a
  printf 'login-backend wC:p2 0 dev 1 1\n' > "$d/.panes"
  printf 'status: done\nwave: 1\ntouched:\n' > "$d/state/backend.md"
  printf '# r\n## 測試\n### 紅\n$ t\nFAIL\n### 綠\n$ t\nok\n' > "$d/state/backend.report.md"
  sed -i 's#^| backend | src/api/\*\* |#| backend | src/**, changes/**, docs/**, .dkbo/**, tests/**, README.md |#' "$d/brief.md"
  echo 'DK_TEST_CMD="true"' >> "$DK_ROOT/settings.env"; echo 'DK_FINISH="merge"' >> "$d/.task.env"
  dk-review-pack 1 >/dev/null
  printf '2026-01-01T00:00 %s\n' 'review 1 verdict a: ok' 'review task skipped: 單波，波 1 審查即整枝評議' >> "$d/process.md"
  "$@"
  run dk-wave-close; [ "$status" -eq 0 ] || { echo "$output"; false; }
  printf '# r 結案\n結果：merged   分支：dk/login   波數：1\n## 完成\nx\n' > "$d/report.md"
  run dk-task-close --auto
}
passes() { [ "$status" -eq 0 ] || { echo "$output"; false; }; [[ "$output" == *"merged "* ]]; refute_grep ' review-drift ' "$d/process.md"; }
returned() { [ "$status" -eq 6 ] || { echo "$output"; false; }; [[ "$output" == *"波 1 審查後有改動"* ]]; refute_grep ' review-docs ' "$d/process.md"; }
@test "tier 案例 autoq：審查後只改 changes/ 的測試條數 → 記 review-docs、列檔名、自動合併不退回" {
  f() { put changes/t.md 1 "- 測試：+68"; put README.md 1; }; close_after f; passes
  grep -q ' review-docs 1: README.md changes/t.md$' "$d/process.md"
}
@test "tier 案例：審查後改了 skills/run/SKILL.md → 照舊退回" {
  git -C "$PROJECT" add -f .dkbo/skills/run/SKILL.md; git -C "$PROJECT" commit -q -m skill; git -C "$W" merge -q "$(git -C "$PROJECT" rev-parse HEAD)"; rebase_wave
  f() { put .dkbo/skills/run/SKILL.md 1 "改一句"; }; close_after f; returned; grep -q ' review-drift 1: .dkbo/skills/run/SKILL.md$' "$d/process.md"
}
@test "tier 審查後改測試、或只改程式註解 → 照舊退回" {
  f() { put tests/a.bats 1; echo '// 註解' >> "$W/src/api/login.ts"; }; close_after f; returned
}
@test "tier 審查後文件與程式混在一起 → 整個照舊退回" {
  f() { put changes/t.md 2; put src/api/b.ts 1; }; close_after f; returned; grep -q ' review-drift 1: changes/t.md src/api/b.ts$' "$d/process.md"
}
@test "tier 審查後把這一波沒動過的程式改名搬進 docs/ → 看得到舊路徑、退回" {
  put src/keep.ts 30 "const keep = 1"; rebase_wave
  f() { mv "$W/src/keep.ts" "$W/docs/keep.md"; }; close_after f; returned
  grep -q ' review-drift 1: docs/keep.md src/keep.ts$' "$d/process.md"
}
@test "tier 審查後刪掉程式檔 → 退回" {
  put src/keep.ts 3; rebase_wave; f() { rm "$W/src/keep.ts"; }; close_after f; returned
}
