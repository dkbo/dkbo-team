# shellcheck shell=bash
# state 檔的格式檢查：dk-msg（dev 的 [DONE]）與 dk-sub done 共用。Source，不要執行。

# AC10：dev 的 [DONE] 必須 status: done（既有檢查）之外，再驗 state 的形狀。只驗 dev，
# 不驗 reviewer、qa 與雜務。回一行錯誤描述（不含 "dk-msg: state 格式錯：" 前綴）；合法就不印任何東西。
dk_state_touched_shape_error() { # STATE_FILE → 共用契約「state 的 touched 文法」
  local f="$1" line n=0 in_t=0 rest path
  while IFS= read -r line || [ -n "$line" ]; do
    n=$((n+1))
    if [[ "$line" =~ ^[A-Za-z_]+: ]]; then
      in_t=0
      case "$line" in
        touched:*)
          rest="${line#touched:}"
          # 去掉冒號後全部空白（不只一格），空字串與 [] 都合法。
          while [ "${rest# }" != "$rest" ]; do rest="${rest# }"; done
          if [ -n "$rest" ] && [ "$rest" != "[]" ]; then
            echo "第 $n 行：touched: 後面只能是空白或 []，多筆改寫成下面每行 '  - path'"; return
          fi
          in_t=1
          ;;
      esac
      continue
    fi
    [ "$in_t" = 1 ] || continue
    [ -n "$line" ] || continue
    case "$line" in
      '  - '*) ;;
      *) echo "第 $n 行：touched 底下每個非空行都要以兩個空白加 '- ' 開頭"; return;;
    esac
    path="${line#  - }"
    case "$path" in
      *[{}*?]*) echo "第 $n 行：touched 路徑不可含 { } * ？：$path"; return;;
    esac
  done < "$f"
}
dk_state_format_error() { # STATE_FILE TASK_DIR → 錯誤描述，合法回空字串
  local sf="$1" td="$2" err rp
  grep -q '^status:' "$sf" || { echo "缺 status 鍵，正確寫法：status: working"; return; }
  grep -q '^touched:' "$sf" || { echo "缺 touched 鍵，正確寫法：touched: 或 touched: []"; return; }
  grep -q '^report:' "$sf" || { echo "缺 report 鍵，正確寫法：report: state/<你的 state 名>.report.md"; return; }
  err=$(dk_state_touched_shape_error "$sf"); [ -z "$err" ] || { echo "$err"; return; }
  rp=$(sed -n 's/^report: *//p' "$sf" | head -1)
  while [ "${rp% }" != "$rp" ]; do rp="${rp% }"; done
  [ -n "$rp" ] || { echo "report: 沒填路徑"; return; }
  [ -s "$td/$rp" ] || { echo "report: $rp 不存在或是空的"; return; }
}
