load ../helpers
setup() { setup_project; . "$DK_ROOT/lib/common.sh"; export HOME="$PROJECT/home/al"; mkdir -p "$HOME"; }
teardown() { teardown_project; }

@test "dk_scrub_home：家目錄換成 ~，只認路徑邊界；同一行多處、行尾都換" {
  printf '%s\n' "a $HOME/x b $HOME/y" "end $HOME" "other ${HOME}ice/x" "q=\"$HOME/w\"" "$HOME $HOME $HOME" > "$PROJECT/f"
  dk_scrub_home "$PROJECT/f"
  [ "$(cat "$PROJECT/f")" = "a ~/x b ~/y
end ~
other ${HOME}ice/x
q=\"~/w\"
~ ~ ~" ]
}
@test "dk_scrub_home：資料夾含隱藏檔都換，waves/ 不掃，權限不變；HOME 空或 / 不動" {
  local d="$PROJECT/t"; mkdir -p "$d/waves" "$d/state"
  echo "$HOME/x" | tee "$d/.task.env" "$d/state/a.md" > "$d/waves/1.diff"; chmod 600 "$d/state/a.md"
  HOME=/ dk_scrub_home "$d"; HOME='' dk_scrub_home "$d"; grep -qF "$HOME" "$d/.task.env"
  dk_scrub_home "$d"
  [ "$(cat "$d/.task.env")" = "~/x" ]; [ "$(cat "$d/state/a.md")" = "~/x" ]; [ "$(stat -c %a "$d/state/a.md")" = 600 ]
  [ "$(cat "$d/waves/1.diff")" = "$HOME/x" ]
}
@test "放棄任務：提交的紀錄沒有家目錄路徑也沒有 waves/，本機的 waves/ 還在" {
  printf '.dkbo/tasks/*/waves/\n' > .gitignore; git add -A; git commit -qm base
  local d; d=$(fixture_task login 使用者登入); : > "$d/.panes"; mkdir -p "$d/waves"; echo x > "$d/waves/1.diff"; echo "brief 在 $HOME/p/brief.md" > "$d/note.md"
  run dk-task-close --abandon 不做了; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(git show "HEAD:${d#"$PROJECT"/}/note.md")" = "brief 在 ~/p/brief.md" ]
  [ -z "$(git ls-files "$d/waves")" ]; [ -f "$d/waves/1.diff" ]
}
@test "install.sh 在 .gitignore 補 waves/ 一次，重跑不重複" {
  local i; for i in 1 2; do bash .dkbo/install.sh >/dev/null; done
  [ "$(grep -cxF '.dkbo/tasks/*/waves/' .gitignore)" -eq 1 ]
}
