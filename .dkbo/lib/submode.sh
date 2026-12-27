# shellcheck shell=bash
# 子代理模式的主樹快照（AC8）。Source，不要執行。需要先 source common.sh。
# 子代理沒有 guard、起始 cwd 是主樹：開波時記下主樹的 HEAD 與每個未提交檔的內容雜湊，結波時比對。
# .gitignore 掉的檔看不到。

dk__main_skip() { # 主樹相對路徑 → 0＝任務紀錄或 worktree，不算
  local rel="${DK_ROOT#"$DK_PROJECT_ROOT"/}" wt="${DK_WORKTREE_DIR:-$DK_PROJECT_ROOT/.worktrees}"
  wt="${wt#"$DK_PROJECT_ROOT"/}"
  case "$1" in "$rel"/tasks/*|"$rel"/.sessions/*|"$rel"/decisions.md|.worktrees/*|"$wt"/*) return 0;; esac
  return 1
}

dk_main_snapshot() { # → 第一行 HEAD sha，之後每個未提交檔一行「路徑<TAB>內容雜湊」；git 失敗回非零
  local root="$DK_PROJECT_ROOT" rec p h
  git -C "$root" rev-parse HEAD || return 1
  git -C "$root" status --porcelain -z --no-renames --untracked-files=all | while IFS= read -r -d '' rec; do
    p="${rec:3}"
    ! dk__main_skip "$p" || continue
    if [ -L "$root/$p" ]; then h="link:$(readlink "$root/$p")"
    elif [ -f "$root/$p" ]; then h=$(git -C "$root" hash-object --no-filters -- "$p") || return 1
    elif [ -e "$root/$p" ]; then h=dir
    else h=gone; fi
    printf '%s\t%s\n' "$p" "$h"
  done
}

dk_main_drift() { # SNAPSHOT_FILE → 每個不該有的變動一行「路徑（怎麼了）」；比不出來回非零
  local snap="$1" now old new p
  [ -s "$snap" ] || return 1
  now=$(dk_main_snapshot) || return 1
  awk -F'\t' 'FNR == 1 { next }
    NR == FNR { old[$1] = $2; next }
    !($1 in old) { print $1 "（開波後新的未提交變更）"; next }
    { if (old[$1] != $2) print $1 "（開波時就有的未提交變更又改了）"; delete old[$1] }
    END { for (p in old) print p "（開波時未提交、現在是乾淨的）" }' "$snap" <(printf '%s\n' "$now")
  old=$(head -n 1 "$snap"); new=$(head -n 1 <<< "$now")
  [ "$old" != "$new" ] || return 0
  git -C "$DK_PROJECT_ROOT" cat-file -e "$old^{commit}" 2>/dev/null || return 1
  git -C "$DK_PROJECT_ROOT" diff --no-renames --name-only -z "$old" "$new" | while IFS= read -r -d '' p; do
    ! dk__main_skip "$p" || continue
    printf '%s（開波後的 commit 帶到）\n' "$p"
  done
}
