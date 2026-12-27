#!/usr/bin/env bash
# .dkbo/install.sh [--target DIR] [--workers panes|subagents]  — wire dkbo into a project (idempotent).
#   --workers subagents：第一次安裝就選子代理模式（寫進新建的 settings.env），不要求 herdr。見 SUBAGENTS.md
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
. "$here/lib/common.sh"
target="$(dirname "$here")"; workers=""
while [ $# -gt 0 ]; do case "$1" in
  --target) target="$(cd "$2" && pwd)"; shift 2;;
  --workers) workers="${2:-}"; dk_workers_valid "$workers" --workers; shift 2;;
  *) break;; esac; done
had_settings=0; have=panes
if [ -f "$target/.dkbo/settings.env" ]; then   # 語法壞掉、沒讀完當 panes：下面另有訊息，也照舊驗 herdr；讀到的值不合法就停
  had_settings=1; have=$(unset DK_WORKERS; set +eu; . "$target/.dkbo/settings.env" >/dev/null 2>&1 </dev/null; printf '%s' "${DK_WORKERS-panes}"); have="${have:-panes}"
  dk_workers_valid "$have" "$target/.dkbo/settings.env 的 DK_WORKERS"
fi
if [ "$workers" != subagents ] && [ "$have" != subagents ]; then
  dk_herdr_check   # catch an unusable herdr now, not on the first task; installing from a plain shell is fine
fi
cd "$target"
append_line() { # FILE LINE — append LINE, first making sure FILE ends with a newline
  [ ! -s "$1" ] || [ -z "$(tail -c1 "$1")" ] || echo >> "$1"
  echo "$2" >> "$1"
}
for s in init add-role brain plan run auto boss verify; do
  for d in .claude/skills .agents/skills; do
    mkdir -p "$d"
    if [ -e "$d/dkbo-$s" ] && [ ! -L "$d/dkbo-$s" ]; then
      echo "install.sh: $d/dkbo-$s exists and is not a symlink; left untouched" >&2
    else
      ln -sfn "../../.dkbo/skills/$s" "$d/dkbo-$s"
    fi
  done
done
if ! grep -qs '.dkbo/.sessions' .gitignore; then
  append_line .gitignore '.dkbo/.sessions/*'
  append_line .gitignore '!.dkbo/.sessions/.gitkeep'
fi
# 差異包與測試 log：程式碼改動 git 本來就有，log 又大又帶本機路徑；需要時用 dk-review-pack 重做
grep -qsxF '.dkbo/tasks/*/waves/' .gitignore || append_line .gitignore '.dkbo/tasks/*/waves/'
grep -qsx '.worktrees/' .gitignore || append_line .gitignore '.worktrees/'
grep -qsx '.dkbo/settings.local.env' .gitignore || append_line .gitignore '.dkbo/settings.local.env'
# 專案自己的記憶與設定：發佈的 .dkbo/ 不帶這些（源碼倉的是 dkbo 自己的開發紀錄），缺的才從
# templates/seed/ 補空白版；已存在的一律不動，所以重跑與升級都安全。
seed() { # DEST SEED — .dkbo/DEST 不存在才從 templates/seed/SEED 複製
  [ -e ".dkbo/$1" ] && return 0
  mkdir -p "$(dirname ".dkbo/$1")"; cp "$here/templates/seed/$2" ".dkbo/$1"; echo "install.sh: seeded .dkbo/$1"
}
seed tasks/INDEX.md INDEX.seed.md
seed tasks/BACKLOG.md BACKLOG.seed.md
seed decisions.md decisions.seed.md
seed PROJECT.md PROJECT.seed.md
seed settings.env settings.seed.env
if [ -n "$workers" ] && [ "$workers" != "$have" ]; then
  if [ "$had_settings" = 0 ]; then
    sed "s/^DK_WORKERS=\"[a-z]*\"/DK_WORKERS=\"$workers\"/" .dkbo/settings.env > .dkbo/settings.env.tmp && mv .dkbo/settings.env.tmp .dkbo/settings.env
    have="$workers"
  else echo "install.sh: .dkbo/settings.env 已經有了，沒有改它的 DK_WORKERS（現在是 $have）；要換自己改那一行"; fi
fi
if [ "$have" = subagents ]; then DK_PROJECT_ROOT="$target" dk_sub_wire; fi
# 入口檔。Claude Code 只要在目前資料夾或上層看到 CLAUDE.md，預設就不讀 AGENTS.md：多 repo 的產品資料夾
# 底下還有各自帶規則的 repo，所以那裡只用 AGENTS.md。DK_REPOS 只看這個專案自己的 settings.env（上面剛 seed 好）。
# 下面每一行提到 CLAUDE.md 的訊息都以「install.sh: 」開頭：dk-ws upgrade 靠這個前綴轉印。
# settings.env 有語法錯誤時讀到的 DK_REPOS 不可信：分不出單／多 repo，CLAUDE.md 一律不動。
layout=unknown
if bash -n .dkbo/settings.env 2>/dev/null; then
  repos=$(unset DK_REPOS; set +eu; . .dkbo/settings.env >/dev/null 2>&1 </dev/null; printf '%s' "${DK_REPOS:-}")
  if [ -z "${repos//[[:space:]]/}" ]; then layout=single; else layout=multi; fi
fi
# AGENTS.md 指向 CLAUDE.md：內容其實在 CLAUDE.md，附加入口行會改到它（斷掉的連結則會生出它）、刪掉它會弄丟規則。
# 逐段解 symlink，不比連結字串：./、絕對路徑、多段都算。
links_to_claude() {
  local p=AGENTS.md t i=0
  [ -L "$p" ] || return 1
  [ ! "$p" -ef CLAUDE.md ] || return 0
  while [ -L "$p" ] && [ "$i" -lt 40 ]; do   # 上限只防繞圈的連結
    t=$(readlink "$p"); i=$((i+1))
    case "$t" in /*) p="$t";; *) p="$(dirname "$p")/$t";; esac
    if [ "${p##*/}" = CLAUDE.md ] && [ "$(dirname "$p")" -ef . ]; then return 0; fi
  done
  return 1
}
agents_is_claude=0; if links_to_claude; then agents_is_claude=1; fi
if [ "$layout" = single ] || [ "$agents_is_claude" = 0 ]; then
  grep -qs '^讀 .dkbo/ENTRY.md' AGENTS.md || append_line AGENTS.md '讀 .dkbo/ENTRY.md 並依其行事。'
fi
only_import() { # 是一般檔，忽略行尾 CR／空白與空行後恰好一行 @AGENTS.md
  [ -f "$1" ] && [ ! -L "$1" ] && awk '{ sub(/[[:space:]]+$/, "") } $0 == "" { next } { n++; if ($0 != "@AGENTS.md") other = 1 } END { exit !(n == 1 && !other) }' "$1"
}
git_state() { # 檔 → clean（在版控、沒改動）｜dirty｜untracked（不在版控）｜unknown（查不到，當成不能刪）
  local st d
  if st=$(git status --porcelain --untracked-files=all --ignored -- "$1" 2>/dev/null); then
    case "$st" in '') echo clean;; *$'\n'*) echo dirty;; '?? '*|'!! '*) echo untracked;; *) echo dirty;; esac
    return 0
  fi
  d=$(pwd -P)   # git 失敗（別人的資料夾、沒有 git）：實體路徑這層與上層都沒有 .git 才確定不在版控
  while :; do
    if [ -e "$d/.git" ]; then echo unknown; return 0; fi
    [ "$d" != / ] || break
    d=$(dirname "$d")
  done
  echo untracked
}
removed='install.sh: 移除了 CLAUDE.md（內容只有 @AGENTS.md；多 repo 產品只用 AGENTS.md）'
if [ "$layout" = unknown ]; then
  echo "install.sh: 沒有移除、也沒有建立 CLAUDE.md：.dkbo/settings.env 有語法錯誤，分不出是不是多 repo；修好後重跑 .dkbo/install.sh"
elif [ "$layout" = single ]; then
  if [ -L CLAUDE.md ] && [ "$(readlink CLAUDE.md)" = AGENTS.md ]; then
    echo "CLAUDE.md is a symlink to AGENTS.md; nothing to add"
  else
    grep -qs '^@AGENTS.md$' CLAUDE.md || append_line CLAUDE.md '@AGENTS.md'
  fi
elif [ "$agents_is_claude" = 1 ]; then
  echo "install.sh: 沒有移除、也沒有建立 CLAUDE.md（AGENTS.md 是指向它的 symlink）：先把 AGENTS.md 換成一般檔（有內容就複製過去），刪掉 CLAUDE.md（有的話），再重跑 .dkbo/install.sh"
elif only_import CLAUDE.md; then
  case "$(git_state CLAUDE.md)" in
    untracked) rm -f CLAUDE.md; echo "$removed";;
    clean) rm -f CLAUDE.md; echo "$removed。手動執行的話，請自己 commit 這個刪除";;
    dirty) echo "install.sh: 沒有移除 CLAUDE.md（它有未 commit 的改動）：先 commit 或還原，再重跑 .dkbo/install.sh";;
    *) echo "install.sh: 沒有移除 CLAUDE.md（git 查不到它的狀態）：先讓 git status 能在這裡跑，再重跑 .dkbo/install.sh";;
  esac
elif [ -e CLAUDE.md ] || [ -L CLAUDE.md ]; then
  echo "install.sh: 保留 CLAUDE.md（是 symlink 或有其他內容；有它 Claude Code 就不讀 AGENTS.md）：把內容併進 AGENTS.md 後自己刪掉它，或改使用者層設定（見 .dkbo/README.md）"
fi
mkdir -p .dkbo/tasks/_chores .dkbo/.sessions
touch .dkbo/tasks/_chores/.gitkeep .dkbo/.sessions/.gitkeep
chmod +x .dkbo/bin/* .dkbo/install.sh
for h in dk-guard dk-guard-sub dk-session; do [ ! -f ".dkbo/hooks/$h" ] || chmod +x ".dkbo/hooks/$h"; done
ver=unknown; [ -f .dkbo/VERSION ] && ver=$(tr -d '[:space:]' < .dkbo/VERSION)
echo "dkbo $ver installed into $target"
