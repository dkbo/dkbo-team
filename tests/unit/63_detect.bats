load ../helpers
# dk-detect：/dkbo-init 用的偵測，只看不寫
setup() { setup_project; cd "$PROJECT"; unset HERDR_ENV; }
teardown() { teardown_project; }
has_line() { grep -qxF -- "$1" <<< "$output" || { echo "沒有這一行：$1"; echo "$output"; return 1; }; }
in_dir() { rm -rf "$PROJECT/r"; mkdir -p "$PROJECT/r"; cd "$PROJECT/r"; }
is() { # 測試指令 依賴鉤子
  run dk-detect "$PROJECT/r"; [ "$status" -eq 0 ]; has_line "DK_TEST_CMD=\"$1\""; has_line "DK_SETUP_CMD=\"$2\""
}

@test "node: 照 lockfile 選套件管理員，npm init 的假測試不算" {
  in_dir; echo '{"scripts":{"test":"vitest run"}}' > package.json; is "npm test" ""
  touch package-lock.json; is "npm test" "npm ci"
  touch yarn.lock; is "yarn test" "yarn install --frozen-lockfile"
  touch .yarnrc.yml; is "yarn test" "yarn install --immutable"
  touch pnpm-lock.yaml; is "pnpm test" "pnpm install --frozen-lockfile --prefer-offline"
  echo '{"scripts":{"test":"echo \"Error: no test specified\" && exit 1"}}' > package.json; is "" "pnpm install --frozen-lockfile --prefer-offline"
}
@test "其他語言與 Makefile" {
  in_dir; echo 'pytest' > requirements.txt; is "pytest -q" ""
  in_dir; echo '[tool.pytest.ini_options]' > pyproject.toml; touch uv.lock; is "uv run pytest -q" "uv sync --frozen"
  in_dir; touch go.mod; is "go test ./..." ""
  in_dir; touch Cargo.toml; is "cargo test" ""
  in_dir; printf 'test: build\n\tx\n' > Makefile; is "make test" ""
  in_dir; printf 'test := 1\n' > Makefile; is "" ""
  in_dir; is "" ""
}
@test "整份：沒有 herdr 也列得出 CLI；codex 沒登入不列；印出的設定可以直接 source；不寫任何檔" {
  mkdir "$BATS_TEST_TMPDIR/b"
  for t in bash git jq sed grep tr awk dirname basename cat head tail cut date sort readlink ls env; do ln -s "$(type -P $t)" "$BATS_TEST_TMPDIR/b/$t"; done
  printf '#!/usr/bin/env bash\nexit 0\n' > "$BATS_TEST_TMPDIR/b/claude"; printf '#!/usr/bin/env bash\nexit 1\n' > "$BATS_TEST_TMPDIR/b/codex"
  chmod +x "$BATS_TEST_TMPDIR/b/claude" "$BATS_TEST_TMPDIR/b/codex"
  echo '{"scripts":{"test":"x"}}' > package.json
  before=$(git status --porcelain | sort; ls -A)
  PATH="$BATS_TEST_TMPDIR/b" run "$DK_ROOT/bin/dk-detect"; [ "$status" -eq 0 ]
  has_line 'DK_LEADER_KIND="claude"'; has_line 'DK_REVIEW_KINDS="claude"'; has_line 'DK_TEST_CMD="npm test"'
  has_line '# herdr：不在裡面，員工用子代理'; [[ "$output" == *"codex：裝了但沒登入"* ]]
  bash -n <<< "$output"; [ "$before" = "$(git status --porcelain | sort; ls -A)" ]
  printf '#!/usr/bin/env bash\nexit 0\n' > "$BATS_TEST_TMPDIR/b/codex"
  PATH="$BATS_TEST_TMPDIR/b" run "$DK_ROOT/bin/dk-detect"; has_line 'DK_REVIEW_KINDS="claude codex"'
  rm "$BATS_TEST_TMPDIR/b/claude"
  PATH="$BATS_TEST_TMPDIR/b" run "$DK_ROOT/bin/dk-detect"; has_line 'DK_LEADER_KIND="codex"'; has_line 'DK_REVIEW_KINDS="codex"'
  rm "$BATS_TEST_TMPDIR/b/codex"
  PATH="$BATS_TEST_TMPDIR/b" run "$DK_ROOT/bin/dk-detect"; [ "$status" -eq 0 ]; [[ "$output" == *"沒有找到可用的 AI CLI"* ]]
}
@test "多 repo：每個非主 repo 各印一組，資料夾不在就說" {
  mkdir -p "$PROJECT/api"; touch "$PROJECT/api/go.mod"
  echo 'DK_REPOS="app=. api=api gone=../nope"' >> "$DK_ROOT/settings.env"
  run dk-detect; [ "$status" -eq 0 ]
  has_line 'DK_TEST_CMD_api="go test ./..."'; has_line 'DK_SETUP_CMD_api=""'; [[ "$output" == *"進不去 ../nope"* ]]
}
@test "seed 分基本與進階兩段，鍵沒有少也沒有重複" {
  s="$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"
  [ "$(grep -oE '^DK_[A-Z0-9_]+' "$s" | sort)" = "$(grep -oE '^DK_[A-Z0-9_]+' "$REPO_ROOT/.dkbo/settings.env" | sort)" ]
  basic=$(sed '/── 進階/,$d' "$s" | grep -cE '^DK_'); [ "$basic" -eq 10 ]; bash -n "$s"
}
@test "安裝與更新指令抓最新正式版，不要求 herdr" {
  for f in README.md README.en.md .dkbo/README.md; do
    refute_grep -E 'VER=v[0-9]' "$REPO_ROOT/$f"; refute_grep -F 'test "$HERDR_ENV" = 1' "$REPO_ROOT/$f"
  done
}
