# shellcheck shell=bash
# 28_brief_review.bats 與 28_brief_review_b.bats 共用的函式與 setup。
setup() { setup_project; d=$(fixture_task login 使用者登入); fixture_brief "$d"; }
teardown() { teardown_project; }

have_request() { printf '人要一個登入功能，空密碼要擋掉。\n' > "$d/request.md"; }

# --- brloop：計畫審查收斂迴圈 ------------------------------------------------
# 夾具：bl 記一條 brief-review 行；rep 寫某位 reviewer 某一輪的報告（只有結論段）
bl() { dk-process "brief-review $*"; }
rep() { # ALIAS ROUND 結論行
  local f="$d/state/reviewer-$1.report.md"; [ "$2" = 1 ] || f="$d/state/reviewer-$1.r$2.report.md"
  printf '## 需求覆蓋\n無\n\n## 結論\n\n%s\n' "$3" > "$f"
}
rounds() { ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/review.sh"; dk_brief_rounds "$d" ); }
trend() { ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/review.sh"; dk_brief_trend "$d" ); }

# --- brloop AC4：開輪、補派與續看 --------------------------------------------------
lines() { wc -l < "$d/process.md"; }
pane_of() { awk -v n="login-reviewer-$1" '$1==n{print $2}' "$d/.panes"; }
close_pane() { sed -i "/^login-reviewer-$1 /d" "$d/.panes"; }
round1() { # KINDS：第 1 輪派人、每位交「要改 2 處」、記一條交代全員的 verdict
  local a v="" out
  have_request; out=$(dk-brief-review --kinds "$1"); : > "$HERDR_STUB_LOG"
  for a in $(printf '%s\n' "$out" | grep -oE 'reviewer-p[0-9]+' | sed 's/reviewer-//'); do
    rep "$a" 1 '要改 2 處'; v="${v:+$v / }$a: 要改 2 處"
  done
  bl "verdict $v"
  touch "$d/brief.md"   # 領導依意見改過 brief
}
export DK_MSG_RETRY_SEC=0 DK_MSG_TRIES=1
four_rounds() { # 第 1 輪真的派 p1，之後三輪手寫：4 → 4 → 3 → 2
  local i=1 m
  have_request; dk-brief-review --kinds claude >/dev/null; : > "$HERDR_STUB_LOG"
  for m in 4 4 3 2; do
    [ "$i" = 1 ] || bl "round $i p1"
    rep p1 "$i" "要改 $m 處"; bl "verdict p1: 要改 $m 處"; i=$((i+1))
  done
}

# ---- minorfix3 AC4：複看替補的首段提示報告路徑 -------------------------------------------------
prompt_of() { grep "^agent prompt login-reviewer-$1 " "$HERDR_STUB_LOG"; }

# ---- lanes：流程級別（快照 AC4、窄版複查 AC5、審查切片的級別句 AC8）----------------------------
lv() { # 級別值 — brief 加上級別行、每條驗收標準補檢查方法、只留第 1 波（中的數量條件才過得了 dk-brief-check）
  sed -i "s/^分支：.*/&\n級別：$1   （說明）/; s/^- \[ \] .*/&（檢查：跑測試）/; /^| 2 | 實作/d" "$d/brief.md"
}
snap() { echo "$d/briefs/brief.r$1.md"; }
narrow() { grep -q '只複查改過的地方' "$1"; }
full() { grep -q '從頭讀' "$1" && refute narrow "$1"; }
level_line() { # 切片比範本多出來的內容（只准多、不准少）
  ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/brief.sh"
    dk_render "$DK_ROOT/templates/brief-reviewer-plan.md" "DISPLAY=使用者登入" "REQUEST=$d/request.md" \
      "BRIEF=$d/brief.md" "CONSTRAINTS=$(dk_brief_constraints "$d/brief.md")" "REPORT=$d/state/reviewer-p1.report.md" ) > plain.md
  diff plain.md "$d/briefs/reviewer-p1.md" > slice.diff || true
  refute_grep '^<' slice.diff; grep '^> .' slice.diff
}

# ── 子代理模式 ────────────────────────────────────────────────────────────────
sub_mode() { # setup 建好的任務改成子代理模式：沒裝 herdr、HERDR_* 全 unset、在 Claude Code 裡
  no_herdr; claude_host sess-a; echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-sess-a"
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"
}
sub_plan() { sub_mode; echo '登入要擋空密碼' > "$d/request.md"; }
