load ../helpers
# tools/changelog-release 的行為測試。全程在暫存目錄造假 repo（CHANGELOG.md、changes/、.dkbo/VERSION、
# tests/unit/），把腳本 cp 進假 repo 的 tools/ 跑 —— 腳本以自身位置推 repo 根，不碰真的 CHANGELOG 與 changes/。
# 不需要 setup_project：不碰 herdr、不 source common.sh。
TOOL_SRC="$REPO_ROOT/tools/changelog-release"

setup() {
  T="$(mktemp -d)"; O="$(mktemp -d)"
  mkdir -p "$T/tools" "$T/changes" "$T/tests/unit" "$T/.dkbo"
  cp "$TOOL_SRC" "$T/tools/changelog-release"
  chmod +x "$T/tools/changelog-release"
  printf '0.22.0\n' > "$T/.dkbo/VERSION"
  printf '%s\n' '小檔格式說明（不參與合成）' > "$T/changes/README.md"
}
teardown() { rm -rf "$T" "$O"; }

# 整個假 repo 的檔案指紋：錯誤路徑要證明「不改任何檔」，比 cmp 單一檔更嚴。
snap() { ( cd "$T" && find . -type f -exec cksum {} + | LC_ALL=C sort ); }
# 跑腳本：stdout 進 $O/out、stderr 進 $O/err、退出碼進 $rc（不在 bats 的 run 裡，才分得開兩個流）。
rel() { rc=0; "$T/tools/changelog-release" "$@" > "$O/out" 2> "$O/err" || rc=$?; }
# 兩個版本節（0.21.0 的測試行 806、0.20.0 的 800）加一個 Unreleased 節。Unreleased 自帶一條舊的測試行，合成時要被丟掉。
mk_changelog() { # [no-unreleased]
  {
    printf '%s\n' '# Changelog' '' '新條目寫進 changes/，出版時合成。' ''
    if [ "${1:-}" != no-unreleased ]; then
      printf '%s\n' '## Unreleased' '' \
        '- feat(a): 甲' '  - 子條目' '- 測試：999 bats（+1；舊的、要被丟掉）' ''
    fi
    printf '%s\n' '## 0.21.0 — 2026-10-24' '' '- feat(layout): x' '- 測試：806 bats（+6；x 1）' '' \
      '## 0.20.0 — 2026-10-04' '' '- 測試：800 bats（+1；y）'
  } > "$T/CHANGELOG.md"
}
mk_small() { # 檔名 內容行…
  local f="$1"; shift; printf '%s\n' "$@" > "$T/changes/$f"
}
mk_two_smalls() {
  mk_small 2026-12-21-chore-foo.md '- fix(foo): 修' '- 測試：+3（11_chore 3）'
  mk_small 2026-12-20-parallel.md '- feat(parallel): 並跑' '  - 細節' '- 測試：+37（42_x 12、16_y 25）'
}

@test "兩個小檔加 Unreleased 合成：整份 CHANGELOG 逐字等於預期（排序、測試行、差值）" {
  mk_changelog; mk_two_smalls
  rel 0.22.0 --tests 850 --date 2026-12-25
  [ "$rc" -eq 0 ] || { cat "$O/err"; false; }
  cat > "$O/expected" <<'EOF'
# Changelog

新條目寫進 changes/，出版時合成。

## 0.22.0 — 2026-12-25

- feat(a): 甲
  - 子條目
- feat(parallel): 並跑
  - 細節
- fix(foo): 修
- 測試：850 bats（+44；parallel +37：42_x 12、16_y 25；chore-foo +3：11_chore 3）

## 0.21.0 — 2026-10-24

- feat(layout): x
- 測試：806 bats（+6；x 1）

## 0.20.0 — 2026-10-04

- 測試：800 bats（+1；y）
EOF
  diff "$O/expected" "$T/CHANGELOG.md"
}

@test "合成後：小檔刪掉、README 留著、Unreleased 不見、新節是標題之後第一個 ## 節" {
  mk_changelog; mk_two_smalls
  rel 0.22.0 --tests 850 --date 2026-12-25
  [ "$rc" -eq 0 ]
  [ -f "$T/changes/README.md" ]
  [ -z "$(ls "$T/changes" | grep -v '^README.md$' || true)" ]
  refute_grep -q '^## Unreleased' "$T/CHANGELOG.md"
  [ "$(grep -m1 '^## ' "$T/CHANGELOG.md")" = '## 0.22.0 — 2026-12-25' ]
  [ "$(grep -m1 '^#' "$T/CHANGELOG.md")" = '# Changelog' ]
  [ "$(grep -c '^## ' "$T/CHANGELOG.md")" -eq 3 ]
}

@test "沒有 Unreleased 節、只有小檔也行" {
  mk_changelog no-unreleased; mk_two_smalls
  rel 0.22.0 --tests 850 --date 2026-12-25
  [ "$rc" -eq 0 ] || { cat "$O/err"; false; }
  sec=$(awk '/^## /{n++} n==1' "$T/CHANGELOG.md")
  [[ "$sec" == '## 0.22.0 — 2026-12-25'* ]]
  [[ "$sec" == *'- feat(parallel): 並跑'* ]]
  [[ "$sec" == *'- 測試：850 bats（+44；parallel +37：'* ]]
}

@test "只有 Unreleased、沒有任何小檔也行；沒有小檔測試行寫『無小檔測試明細』" {
  mk_changelog
  rel 0.22.0 --tests 810 --date 2026-12-25
  [ "$rc" -eq 0 ] || { cat "$O/err"; false; }
  grep -qxF -- '- 測試：810 bats（+4；無小檔測試明細）' "$T/CHANGELOG.md"
  grep -qxF -- '- feat(a): 甲' "$T/CHANGELOG.md"
  refute_grep -qF '舊的、要被丟掉' "$T/CHANGELOG.md"
}

@test "小檔沒有測試行時：只列有測試行的小檔；全沒有就寫無小檔測試明細" {
  mk_changelog; mk_small 2026-12-20-nodoc.md '- docs(x): 只有文件'
  rel 0.22.0 --tests 806 --date 2026-12-25
  [ "$rc" -eq 0 ]
  grep -qxF -- '- 測試：806 bats（+0；無小檔測試明細）' "$T/CHANGELOG.md"
  grep -qxF -- '- docs(x): 只有文件' "$T/CHANGELOG.md"
}

@test "21_version 的兩條判定式在合成後的假 repo 上成立（有與沒有小檔測試行）" {
  local variant
  for variant in with without; do
    rm -rf "$T/changes"; mkdir -p "$T/changes"
    printf '%s\n' x > "$T/changes/README.md"
    mk_changelog
    if [ "$variant" = with ]; then mk_two_smalls; else mk_small 2026-12-20-nodoc.md '- docs(x): 只有文件'; fi
    rel 0.22.0 --tests 850 --date 2026-12-25
    [ "$rc" -eq 0 ]
    v=$(tr -d '[:space:]' < "$T/.dkbo/VERSION")
    top=$(grep -m1 -oE '^## [0-9]+\.[0-9]+\.[0-9]+' "$T/CHANGELOG.md" | awk '{print $2}')
    [ "$top" = "$v" ] || { echo "[$variant] 最新節 $top != $v"; false; }
    sec=$(awk '/^## [0-9]/{n++} n==1' "$T/CHANGELOG.md")
    grep -qE '^- 測試：[0-9]+ bats（\+[0-9]+；' <<< "$sec" || { echo "[$variant] 首節測試行形狀不對"; false; }
  done
}

@test "日期預設今天" {
  mk_changelog; mk_two_smalls
  rel 0.22.0 --tests 850
  [ "$rc" -eq 0 ]
  [ "$(grep -m1 '^## ' "$T/CHANGELOG.md")" = "## 0.22.0 — $(date +%Y-%m-%d)" ]
}

@test "--dry-run：整份合成結果印到 stdout，不改任何檔、不刪小檔；內容與真跑一致" {
  mk_changelog; mk_two_smalls
  before=$(snap)
  rel 0.22.0 --tests 850 --date 2026-12-25 --dry-run
  [ "$rc" -eq 0 ]
  [ "$(snap)" = "$before" ]
  cp "$O/out" "$O/dry"
  grep -qxF '## 0.22.0 — 2026-12-25' "$O/dry"
  rel 0.22.0 --tests 850 --date 2026-12-25
  [ "$rc" -eq 0 ]
  cmp "$O/dry" "$T/CHANGELOG.md"
}

# ── 錯誤：一律 exit 1、不改任何檔 ───────────────────────────────────────────
err_case() { # 描述用的 stderr 關鍵字 腳本參數…
  local want="$1"; shift
  before=$(snap)
  rel "$@"
  [ "$rc" -eq 1 ] || { echo "預期 exit 1，實際 $rc"; cat "$O/err"; false; }
  [ "$(snap)" = "$before" ] || { echo "出錯卻改了檔"; false; }
  grep -qF -- "$want" "$O/err" || { echo "stderr 沒有「$want」："; cat "$O/err"; false; }
}

@test "錯誤：.dkbo/VERSION 不等於 <版本>" {
  mk_changelog; mk_two_smalls
  err_case '0.22.0' 0.23.0 --tests 850
}
@test "錯誤：CHANGELOG 已有 ## <版本> 節" {
  mk_changelog; mk_two_smalls; printf '0.21.0\n' > "$T/.dkbo/VERSION"
  err_case '0.21.0' 0.21.0 --tests 850
}
@test "錯誤：--tests 缺" {
  mk_changelog; mk_two_smalls
  err_case '--tests' 0.22.0
}
@test "錯誤：--tests 不是整數" {
  mk_changelog; mk_two_smalls
  err_case '--tests' 0.22.0 --tests 85x
  err_case '--tests' 0.22.0 --tests ''
}
@test "錯誤：--tests 小於上一版（差值會是負的，21_version 的形狀就破了）" {
  mk_changelog; mk_two_smalls
  err_case '806' 0.22.0 --tests 800
}
@test "錯誤：找不到上一個版本節的測試行" {
  mk_changelog; mk_two_smalls
  sed -i '/^- 測試：806 bats/d' "$T/CHANGELOG.md"
  err_case '測試' 0.22.0 --tests 850
}
@test "錯誤：沒有任何 Unreleased 條目也沒有任何小檔" {
  mk_changelog no-unreleased
  err_case '沒有' 0.22.0 --tests 850
  mk_changelog   # Unreleased 只剩測試行也算沒有條目
  sed -i '/^- feat(a)/d; /^  - 子條目/d' "$T/CHANGELOG.md"
  err_case '沒有' 0.22.0 --tests 850
}
@test "錯誤：小檔有 - 與兩格縮排以外的非空行（印出檔名與行號）" {
  mk_changelog
  mk_small 2026-12-20-bad.md '- feat(x): 好' '' '沒有橫線的一行'
  err_case '2026-12-20-bad.md:3' 0.22.0 --tests 850
  mk_small 2026-12-20-bad.md '- feat(x): 好' ' - 只縮一格'
  err_case '2026-12-20-bad.md:2' 0.22.0 --tests 850
  mk_small 2026-12-20-bad.md '## 標題不行'
  err_case '2026-12-20-bad.md:1' 0.22.0 --tests 850
}
@test "錯誤：小檔有兩條以上的測試行" {
  mk_changelog
  mk_small 2026-12-20-two.md '- feat(x): 好' '- 測試：+1（a 1）' '- 測試：+2（b 2）'
  err_case '2026-12-20-two.md' 0.22.0 --tests 850
}
@test "錯誤：小檔的測試行沒有 +<M>" {
  mk_changelog
  mk_small 2026-12-20-nom.md '- feat(x): 好' '- 測試：很多（a 1）'
  err_case '2026-12-20-nom.md' 0.22.0 --tests 850
}
@test "錯誤：缺版本、未知旗標、--date 形狀不對" {
  mk_changelog; mk_two_smalls
  err_case '用法' --tests 850
  err_case '--bogus' 0.22.0 --tests 850 --bogus
  err_case '--date' 0.22.0 --tests 850 --date 2026/12/25
}

# ── stderr 提醒：用 /^## Unreleased/ 取節的測試 ────────────────────────────
@test "stderr 提醒列出用 /^## Unreleased/ 取節的 bats 檔：行（排除 42 自己、不含沒用到的檔）" {
  mk_changelog; mk_two_smalls
  printf '%s\n' '@test "a" {' '  true' "  sec=\$(awk '/^## Unreleased/{f=1;next} f' CHANGELOG.md)" '}' > "$T/tests/unit/50_docs.bats"
  printf '%s\n' "awk '/^## Unreleased/{f=1}'" > "$T/tests/unit/42_changelog_release.bats"
  printf '%s\n' '@test "b" { true; }' > "$T/tests/unit/51_other.bats"
  rel 0.22.0 --tests 850 --date 2026-12-25
  [ "$rc" -eq 0 ]
  grep -qF 'tests/unit/50_docs.bats:3' "$O/err" || { cat "$O/err"; false; }
  refute_grep -qF '42_changelog_release.bats' "$O/err"
  refute_grep -qF '51_other.bats' "$O/err"
}
@test "stderr 提醒在 --dry-run 也印；沒有這類測試就不印" {
  mk_changelog; mk_two_smalls
  printf '%s\n' "awk '/^## Unreleased/{f=1}'" > "$T/tests/unit/50_docs.bats"
  rel 0.22.0 --tests 850 --date 2026-12-25 --dry-run
  [ "$rc" -eq 0 ]
  grep -qF 'tests/unit/50_docs.bats:1' "$O/err"
  rm "$T/tests/unit/50_docs.bats"
  rel 0.22.0 --tests 850 --date 2026-12-25 --dry-run
  [ "$rc" -eq 0 ]
  [ ! -s "$O/err" ] || { echo "沒有這類測試卻有 stderr："; cat "$O/err"; false; }
}

@test "beta：只印那一節，不寫檔、不刪小檔；之後照樣能出正式版" {
  mk_changelog; mk_two_smalls; printf '0.22.0-beta.2\n' > "$T/.dkbo/VERSION"
  before="$(snap)"; rel 0.22.0-beta.2 --tests 850 --date 2026-12-25
  [ "$rc" -eq 0 ] || { cat "$O/err"; false; }
  [ "$(snap)" = "$before" ]; [ "$(head -1 "$O/out")" = "## 0.22.0-beta.2 — 2026-12-25" ]
  grep -q '^- fix(foo): 修$' "$O/out"; refute_grep '0.21.0' "$O/out"; grep -q '^- 測試：850 bats（+44；' "$O/out"
  printf '0.22.0\n' > "$T/.dkbo/VERSION"; rel 0.22.0 --tests 850 --date 2026-12-26; [ "$rc" -eq 0 ]
  grep -q '^## 0.22.0 — 2026-12-26$' "$T/CHANGELOG.md"; [ ! -e "$T/changes/2026-12-21-chore-foo.md" ]
}
@test "beta 錯誤：同號正式版已出過、VERSION 對不上、沒有條目" {
  mk_changelog; mk_two_smalls
  before="$(snap)"; rel 0.22.0-beta.1 --tests 850; [ "$rc" -eq 1 ]; [ "$(snap)" = "$before" ]
  printf '0.21.0-beta.1\n' > "$T/.dkbo/VERSION"; rel 0.21.0-beta.1 --tests 850; [ "$rc" -eq 1 ]; grep -q '已有 ## 0.21.0 節' "$O/err"
  mk_changelog no-unreleased; rm "$T"/changes/2026-*; printf '0.22.0-beta.1\n' > "$T/.dkbo/VERSION"; rel 0.22.0-beta.1 --tests 850; [ "$rc" -eq 1 ]
}
@test "beta 錯誤：別種尾綴一律不收" {
  mk_changelog; mk_two_smalls
  for v in 0.22.0-alpha.1 0.22.0-beta 0.22.0-beta.0 0.22.0-rc.1 0.22.0-beta.1x; do rel "$v" --tests 850; [ "$rc" -eq 1 ] || { echo "收了 $v"; false; }; done
}
