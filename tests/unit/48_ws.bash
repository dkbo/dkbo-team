# shellcheck shell=bash
# 48_ws.bats 與 48_ws_b.bats 共用的函式與 setup。
# dk-ws：產品資料夾。ws 根、來源 repo 與 remote 全在 $BATS_TEST_TMPDIR，不碰家目錄、不連網。
# 來源不能放在 $PROJECT 底下：那裡有 .dkbo/，會被當成「在別的產品底下」。
setup() {
  setup_project
  T=$(cd "$BATS_TEST_TMPDIR" && pwd -P)
  export DK_WS="$T/ws" GIT_CONFIG_GLOBAL="$T/gitconfig" GIT_CONFIG_NOSYSTEM=1
  git config --global user.name t; git config --global user.email t@t; git config --global init.defaultBranch main
  P="$DK_WS/shop"; SRC="$T/src"; mkdir -p "$SRC"
  WORDS="把它搬進去吧"
  agents_at "$T/elsewhere"
}
teardown() {
  if [ -n "${BG:-}" ]; then kill "$BG" 2>/dev/null || true; fi
  teardown_project
}
agents_at() { # CWD — 假 herdr 的 agent list 只有一個在這個 cwd 的 agent
  jq -n --arg c "$1" '{id: "x", result: {agents: [{agent: "claude", name: "someone", agent_status: "idle", pane_id: "wB:p9", cwd: $c}]}}' \
    > "$HERDR_STUB_RESPONSES/agent_list.json"
}
ws() { "$DK_ROOT/bin/dk-ws" "$@"; }
ok() { run ws "$@"; [ "$status" -eq 0 ] || { echo "dk-ws $* → $status"; echo "$output"; return 1; }; }
code() { local want="$1"; shift; run ws "$@"; [ "$status" -eq "$want" ] || { echo "dk-ws $* → $status（要 $want）"; echo "$output"; return 1; }; }
has() { [[ "$output" == *"$1"* ]] || { echo "輸出沒有「$1」："; echo "$output"; return 1; }; }
mkrepo() { # NAME — $SRC/NAME，一個有 commit 的 git 倉
  git init -q "$SRC/$1"; echo v1 > "$SRC/$1/a.txt"; echo 'ign/' > "$SRC/$1/.gitignore"
  git -C "$SRC/$1" add -A; git -C "$SRC/$1" commit -q -m base
}
setting() { ( unset "${!DK_@}"; . "$1/.dkbo/settings.env"; eval "printf '%s' \"\${$2:-}\"" ); }
clean() { [ -z "$(git -C "$1" status --porcelain)" ] || { git -C "$1" status --porcelain; return 1; }; }
running_task() { # PRODUCT_DIR
  mkdir -p "$1/.dkbo/tasks/2026-01-01-cart"
  echo 'DK_DISPLAY="購物車"' > "$1/.dkbo/tasks/2026-01-01-cart/.task.env"
  echo '| 2026-01-01 | 購物車 | task | running | - |' >> "$1/.dkbo/tasks/INDEX.md"
}
tree() { ( cd "$1" && find . -path ./.git -prune -o -type f -print | LC_ALL=C sort | xargs -d '\n' cksum ); }
refused() { # 說明關鍵字 來源 — --move 要 exit 2、來源還在、產品沒變
  code 2 add shop "$2" --name web --move "$WORDS"; has "$1"; [ -e "$2" ]; [ ! -e "$P/web" ]; [ "$(setting "$P" DK_REPOS)" = "hub=." ]
}

# --- AC7：upgrade ---------------------------------------------------------------
newer() { # 把執行 dk-ws 的 .dkbo 變成新版：改一支 bin、一個角色、加一個檔與一個鍵、拿掉一個檔
  echo 99.0.0 > "$DK_ROOT/VERSION"; echo '# v99' >> "$DK_ROOT/bin/dk-whoami"; echo v99 >> "$DK_ROOT/roles/qa.md"; echo v99 >> "$DK_ROOT/roles/pm.md"
  echo n > "$DK_ROOT/lib/brandnew.sh"; echo 'DK_BRANDNEW="7"   # 新鍵' >> "$DK_ROOT/templates/seed/settings.seed.env"
  rm "$DK_ROOT/status-schema.md" "$DK_ROOT/methods/debugging.md"
}
UP="全部更新到新版"

# --- AC8：remote ----------------------------------------------------------------
gh_setup() { # 假 gh 已登入（帳號 acme）；github.com 的網址轉到本機 bare
  export FAKE_GITHUB="$T/gh" FAKE_GH_AUTH=1; mkdir -p "$FAKE_GITHUB"; ok init shop
  git config --global "url.$FAKE_GITHUB/repos/.insteadOf" https://github.com/
}
rsha() { git --git-dir="$FAKE_GITHUB/repos/$1.git" rev-parse refs/heads/main; }

# --- hubagents：多 repo 產品只用 AGENTS.md ------------------------------------------
old_claude() { # [內容] — 舊版 dk-ws 建的產品：CLAUDE.md 已進版控
  printf '%s\n' "${1:-@AGENTS.md}" > "$P/CLAUDE.md"; git -C "$P" add CLAUDE.md; git -C "$P" commit -q --allow-empty -m "old entry"
}
claude_lines() { grep -c 'install\.sh: .*CLAUDE\.md' <<< "$output" || true; }

# check 列出擋住 AGENTS.md 的檔；HOME 一律換成暫存目錄
check_home() { export HOME="$T/home"; mkdir -p "$HOME/.claude"; }
