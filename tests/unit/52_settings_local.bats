load ../helpers
# .dkbo/settings.local.env：這台主機專用的設定，蓋在 settings.env 上面。這裡只測載入；
# 接到各腳本之後的行為在 08、11、12、45、47、48。
setup() { setup_project; . "$DK_ROOT/lib/common.sh"; L="$DK_ROOT/settings.local.env"; }
teardown() { teardown_project; }

@test "hostlocal: 沒有本機檔 → 跟專案設定一樣，沒有輸出" {
  run dk_settings; [ "$status" -eq 0 ]; [ -z "$output" ]
  dk_settings; [ "$DK_GH" = auto ]; [ "$DK_PUSH_MAIN" = 1 ]; [ -z "$DK_TEST_LOCAL" ]
}
@test "hostlocal: 清單裡的鍵蓋過專案那份並 export；註解、空行、CRLF、檔尾沒換行都收" {
  printf '# 註解\n\nDK_RC="0"   # 尾註\nDK_LAYOUT="tabs"\r\nDK_GH="api"\nDK_SETUP_CMD_api="x y"\nDK_PUSH_MAIN="0"' > "$L"
  run dk_settings; [ -z "$output" ]
  dk_settings; [ "$DK_RC" = 0 ]; dk_tabs_mode; [ "$DK_GH" = api ]
  [ "$(bash -c 'echo "$DK_LAYOUT|$DK_PUSH_MAIN|$DK_SETUP_CMD_api"')" = "tabs|0|x y" ]
}
@test "hostlocal: 專案的規矩不能從本機放寬：略過並只警告一次" {
  dk_settings; local before="$DK_REVIEW_MIN|$DK_REVIEW_TIER|$DK_GATE1_AUTO|$DK_REPOS|$PATH"
  printf '%s\n' 'DK_REVIEW_MIN="0"' 'DK_REVIEW_TIER="S"' 'DK_GATE1_AUTO="9"' 'DK_GUARD_DENY_RE=""' 'DK_REPOS="a=."' 'PATH="/nope"' 'DK_ROOT="/nope"' 'DK_RC="0"' > "$L"
  run dk_settings; [ "$status" -eq 0 ]; [[ "$output" == *DK_REVIEW_MIN* && "$output" == *DK_GATE1_AUTO* && "$output" == *PATH* ]]
  dk_settings 2>/dev/null
  [ "$DK_REVIEW_MIN|$DK_REVIEW_TIER|$DK_GATE1_AUTO|$DK_REPOS|$PATH" = "$before" ]; [ "$DK_RC" = 0 ]
  run dk_settings; [ -z "$output" ]
}
@test "hostlocal: 只當資料讀：不執行、不展開；格式不對的行略過" {
  printf '%s\n' 'touch pwned' 'DK_RC=$(touch pwned)' 'DK_LAYOUT="a"; touch pwned' 'DK_TEST_CMD="echo $(touch pwned) $HOME"' > "$L"
  dk_settings 2>/dev/null; [ ! -e pwned ]
  [ "$DK_TEST_CMD" = 'echo $(touch pwned) $HOME' ]; [ "$DK_LAYOUT" = grid ]
}
@test "hostlocal: DK_TEST_LOCAL 只列跟專案那份不同的測試指令；--project-tests 不認它們" {
  printf 'DK_TEST_CMD="full"\nDK_TEST_CMD_api="same"\n' >> "$DK_ROOT/settings.env"
  printf 'DK_TEST_CMD="part"\nDK_TEST_CMD_api="same"\nDK_RC="0"\n' > "$L"
  dk_settings; [ "$DK_TEST_CMD" = part ]; [ "$DK_TEST_LOCAL" = DK_TEST_CMD ]
  dk_settings --project-tests; [ "$DK_TEST_CMD" = full ]; [ -z "$DK_TEST_LOCAL" ]; [ "$DK_RC" = 0 ]
}
@test "hostlocal: 範本每一條例子拿掉註解都能用；install.sh 把本機檔加進 .gitignore" {
  sed 's/^#DK_/DK_/' "$DK_ROOT/templates/settings.local.env" > "$L"
  run dk_settings; [ -z "$output" ]; dk_settings; [ "$DK_GH" = api ]
  .dkbo/install.sh >/dev/null; .dkbo/install.sh >/dev/null; [ "$(grep -cx '.dkbo/settings.local.env' .gitignore)" -eq 1 ]
  git check-ignore -q .dkbo/settings.local.env; git -C "$REPO_ROOT" check-ignore -q "$REPO_ROOT/.dkbo/settings.local.env"
}
