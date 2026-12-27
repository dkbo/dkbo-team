# shellcheck shell=bash
# 11_chore.bats 與 11_chore_b.bats 共用的函式與 setup。
setup() { setup_project; }
teardown() { teardown_project; }
done_msg() { # $1=agent $2=一句結果 —— 模擬員工跑 dk-msg leader "[DONE] …"
  mkdir -p "$DK_ROOT/tasks/_chores"
  echo "2026-09-12T10:00 $1 -> wB:p1 [DONE] $2" >> "$DK_ROOT/tasks/_chores/messages.log"
}

# ── clearchore AC5／AC6：程式雜務合併前的測試關卡 ─────────────────────────────
# 測試指令跑在剝掉 DK_*／HERDR_* 的環境裡，所以需要的路徑一律直接寫進腳本本文。
set_cmd() { # $1=settings 鍵 $2=腳本本文
  printf '%s\n' "$2" > "$PROJECT/.$1.sh"
  echo "$1=\"bash $PROJECT/.$1.sh\"" >> "$DK_ROOT/settings.env"
}
code_chore() { # 開一件 --code 雜務、commit 一個檔、回報 [DONE]
  dk-chore frontend "fix" --code >/dev/null
  wt="$PROJECT/.worktrees/chore-fix"
  echo x > "$wt/x.txt"; git -C "$wt" add x.txt; git -C "$wt" commit -q -m fix
  done_msg chore-frontend-1 "fix done"
}
main_commit() { # $1=路徑 $2=內容
  mkdir -p "$(dirname "$PROJECT/$1")"; echo "$2" > "$PROJECT/$1"
  git -C "$PROJECT" add "$1"; git -C "$PROJECT" commit -q -m "main $1"
}
runs() { wc -l < "$PROJECT/.runs" | tr -d ' '; }
assert_untouched() { # 沒合併、pane、worktree、分支、記錄檔、INDEX 全都還在
  [ ! -f "$PROJECT/x.txt" ]
  refute_grep -q '^pane close' "$HERDR_STUB_LOG"
  [ -d "$PROJECT/.worktrees/chore-fix" ]
  git -C "$PROJECT" rev-parse --verify -q chore/fix >/dev/null
  [ -f "$DK_ROOT/.sessions/chores/chore-frontend-1" ]
  grep -q '| fix | chore | working |' "$DK_ROOT/tasks/INDEX.md"
}

busy_main() { # $1=cherry-pick|revert|unmerged|merge —— 把主樹停在做到一半的狀態
  main_commit c.txt base
  if [ "$1" = revert ]; then
    main_commit c.txt two; main_commit c.txt three
    refute git -C "$PROJECT" revert --no-edit HEAD~1
    return 0
  fi
  git -C "$PROJECT" checkout -q -b other; main_commit c.txt other; git -C "$PROJECT" checkout -q main
  main_commit c.txt mine
  case "$1" in
    merge) refute git -C "$PROJECT" merge other;;
    *) refute git -C "$PROJECT" cherry-pick other
       [ "$1" != unmerged ] || git -C "$PROJECT" update-ref -d CHERRY_PICK_HEAD;;
  esac
}

# ── wsrepo AC10：多 repo 的程式雜務 ──────────────────────────────────────────
api_chore() { # 在 api 開一件 --code 雜務、commit 一個檔、回報 [DONE]
  dk-chore frontend "fix" --code --repo api >/dev/null
  wt="$PROJECT/.worktrees/chore-fix"
  echo x > "$wt/x.txt"; git -C "$wt" add x.txt; git -C "$wt" commit -q -m fix
  done_msg chore-frontend-1 "fix done"
}
api_commit() { # $1=檔名 $2=內容 —— api 的主分支前進
  echo "$2" > "$REPO_API/$1"; git -C "$REPO_API" add "$1"; git -C "$REPO_API" commit -q -m "api $1"
}
assert_api_untouched() {
  [ ! -f "$REPO_API/x.txt" ]
  refute_grep -q '^pane close' "$HERDR_STUB_LOG"
  [ -d "$PROJECT/.worktrees/chore-fix" ]
  git -C "$REPO_API" rev-parse --verify -q chore/fix >/dev/null
  [ -f "$DK_ROOT/.sessions/chores/chore-frontend-1" ]
  grep -q '| fix | chore | working |' "$DK_ROOT/tasks/INDEX.md"
}

# ── 程式雜務碰到危險類別不合併（dk-tier）──────────────────────────────────────
risky_chore() { code_chore; echo 'flock 9' > "$wt/run.sh"; git -C "$wt" add run.sh; git -C "$wt" commit -q -m lock; }
