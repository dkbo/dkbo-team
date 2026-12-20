# brloop-backend-loop 報告（波 2）
波 1 的報告已隨 e94a211 落盤（AC1 新函式 `dk_brief_rounds`／`dk_brief_trend` 等，見該 commit 的版本）；本檔只講波 2 的修復。

## 做了什麼
- **Important 1（AC4(b) 新條文）** `.dkbo/bin/dk-brief-review`：拿掉「已收斂 → die『已收斂，不用複看』」。已收斂時 `--recheck` 照常送續看／派替補、記 `round N+1`，stderr 印一行「dk-brief-review: 已收斂，這一輪是收斂後的再審（<走勢>）」。上限檢查改成 `elif`，只對未收斂生效；已收斂帶 `--over-cap` 仍 `dk_die`（訊息「已收斂…不用 --over-cap；收斂後要再審直接 --recheck」）且不寫任何行 —— `--over-cap` 只在 4 個以上有效輪且沒收斂時接受，條件不變。
- **Minor 1** `.dkbo/lib/review.sh` 的 `dk_brief_members`：舊制「緊接 round N≥2 的 spawned 行是替補」的判斷多了 awk 函式 `has`／`replaced`。三件事都成立才算替補：(1) 那條 spawned 比前一條多出的別名全在 round 行裡；(2) 都不在前一條 spawned 裡；(3) 前一條 spawned 裡**沒出現在 round 行**的人數（被替補者）≥ 新增人數。
  - 註：brief 寫的條件只有 (1)(2)，但 reviewer 的重現情境（`spawned p1` → `verdict` → `spawned p1 p2` → `round 2 p1 p2`）中 p2 同時滿足 (1)(2)，單靠它們分不出來。所以加了 (3)：真的替補一定有人沒出現在 round 行（被換掉的人），全員續看時一個都沒少。(3) 只會讓「當替補」更嚴，仍符合 brief 的「只有…才當替補」。
- **Minor 3** `grep -q '^\(verdict\|skipped\)'` → `grep -Eq '^(verdict|skipped)'`。
- **Minor 4** `[TASK]` 內文改成任務目錄內的相對路徑 `briefs/reviewer-<a>.r<N>.md`（`${slice#"$dir"/}`）。切片檔本身與位置不變；stderr 那行「續看切片是 r<N> 檔（<絕對路徑>）」照舊給領導看。
- **Minor 7** `.dkbo/templates/brief-reviewer-recheck.md:7`：「也不只核對你上一輪的清單」→「也不只核對上一輪的清單（你是替補的話是前一位的）」。報告格式段沒動，`diff` 測試照過。
- `dk-task-new`、`05_task_new.bats` 本波沒改。

## 測試
### 紅
先改 `tests/unit/28_brief_review.bats`（改既有兩條的期望值、新增 5 條），在實作前跑：
```
$ tests/run.sh tests/unit/28_brief_review.bats
1..49
not ok 20 brloop AC1: 舊制 verdict 後補派、未裁定就 --recheck（全員續看）→ 第 1 輪仍是 p1 p2
#   `[ "$(rounds)" = "$(printf '1 5 p1 p2\n2 skip p1 p2')" ]' failed
not ok 34 brloop AC4b: --recheck 對 pane 還在的 p1 送 [TASK] 續看，不開新 pane
#   `grep -q -- '-> login-reviewer-p1 \[TASK\] 第 2 輪複看，見 briefs/reviewer-p1.r2.md$' "$d/messages.log"' failed
not ok 42 brloop AC4b: 已收斂 --recheck → 照常送出、記 round 2、提示這是收斂後的再審
#   `run dk-brief-review --recheck; [ "$status" -eq 0 ]; [[ "$output" == *"已收斂，這一輪是收斂後的再審"* ]]' failed
not ok 43 brloop AC4b: 第 2 輪收斂後 --recheck 送出並記 round 3
not ok 44 brloop AC4b: 第 4 輪收斂 → --recheck 不受上限擋，記 round 5；帶 --over-cap 仍擋且沒有新行
not ok 49 brloop AC4c: 複看範本逐字沿用第 1 輪的報告格式段，並要求整份重讀
#   `grep -q '替補' "$t"; refute_grep '也不只核對你上一輪的清單' "$t"' failed
```
六條紅，原因都符合預期。新增的「舊制 --recheck 派替補 → 替補不算進第 1 輪」一開始就綠：它是 Minor 1 的回歸守門，保證原本的例外判斷沒被改壞。
Minor 3 是純語法替換，行為不變、無法取紅；`--recheck` 那十幾條測試都會走過這一行。

### 綠
```
$ tests/run.sh tests/unit/28_brief_review.bats
1..49   （零 not ok，rc=0）
$ tests/run.sh tests/unit/05_task_new.bats tests/unit/20_review.bats tests/unit/35_test_hygiene.bats tests/unit/37_shellcheck.bats
1..79   （零 not ok；37 實跑，不是 skip）
$ tests/run.sh
1..973  rc=0，零 not ok、零 skip（ok 923「全域約束的檔案集合 shellcheck 零警告」實跑）
```
- 28 由 45 條變成 50 條（+5）：AC1 兩條、AC4b 三條。改寫期望值的兩條：「已收斂 --recheck → 擋」改成送出；「續看 [TASK] 內文」改成相對路徑，並加 refute_grep 確認 messages.log 不含絕對路徑。
- 全套 973 是兩人工作樹合計的實跑值。
- 輸出裡的 `sh: 0: getcwd() failed` 是既有的 stderr 雜訊，不影響結果。

## 自我審查
- 既有 `dk_review_*` 函式沒動；只改了 `dk_brief_members` 一支。
- 已收斂 + `--over-cap`：在送派前就 die，原話檢查在參數解析時就做完，所以不寫任何行；測試 44 驗了行數不變、沒有 `[TASK]`。
- 已收斂但 nvalid=0（全是 skip 輪）也算收斂、可以 `--recheck`，跟 `--gate1`「一個有效輪都沒有等同不審放行」一致。
- `${slice#"$dir"/}`：`slice` 由 `render_recheck` 產生，固定是 `$dir/briefs/...`，所以一定剝得掉。
- 沒用 bash 4 語法；測試沒寫 `! cmd`；shellcheck 零警告。

## 疑慮
- Minor 1 我比 brief 多加了條件 (3)，理由見上。領導如果認為要嚴格照字面，(3) 可以拿掉，但那樣 reviewer 的重現情境會照舊誤判，新增的第 20 條測試會紅。
- Minor 2（替補首段提示的報告路徑寫死第 1 輪）照 ruling 記 BACKLOG，本波沒處理。
