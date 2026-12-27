# shellcheck shell=bash
# 16_brief_check.bats 與 16_brief_check_b.bats 共用的函式與 setup。
setup() { setup_project; d=$(fixture_task login 使用者登入); fixture_brief "$d"; b="$d/brief.md"; }
teardown() { teardown_project; }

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
