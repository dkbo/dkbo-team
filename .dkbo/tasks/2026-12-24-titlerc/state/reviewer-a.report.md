# titlerc-reviewer-a 報告（波 1，第 2 次：複看）
結論：Important 0 條。上次的 Important 1 與 Minor 1–3 都修好了，修復沒有帶進新的行為問題。只剩 1 條縮排的 Minor，可以留。

## 規格合規
對照同步後的 brief（AC3、AC5 已改）。
- AC1 ✅ `.dkbo/lib/title.sh`，這一輪沒動。
- AC2 ✅ `dk-leader` 建立任務 tab 時改在鎖內寫記錄（`.dkbo/bin/dk-leader:190-193`）；等不到鎖仍會寫。
- AC3 ✅ `dk-title` 與守望共用 `dk_title_touched`，沒有記錄的 tab 也答對。
- AC4 ✅ 這一輪沒動。
- AC5 ✅ `agent start` 失敗的提示改成先看 pane、按過 RC 確認、離開 claude 再重跑，最後才是 `DK_RC="0"`。重跑走得完交棒、不多開 tab，有測試（假 herdr）。
- AC6 ✅ `.dkbo/README.md:107` 與程式印的步驟一致；小檔 `+49` 與實際 `@test` 數相符（46_title 41、25_docs_titlerc 7、03_kinds 1）。
- AC7 ✅ 依 dev 返工報告：1367 條全綠、沒有 skip，新測試附了取紅紀錄。我自己跑的範圍見「## 測試」。
- 全域約束 ✅ 返工只改 `dk-leader`、`dk-title`、`lib/title.sh`、`.dkbo/README.md`、小檔與兩個測試檔，都在所有權內；shellcheck 零警告。

## 上次意見的複驗
| 項目 | 結果 | 怎麼驗的 |
|---|---|---|
| Important 1：沒有記錄的 tab 答錯 | 已修 | 上次兩個重現都改印「人改過（現在是「…」）」 |
| Minor 1：寫記錄沒拿鎖 | 已修 | 經 `dk_title_locked` 兩邊同時寫 25 次，沒有掉列；不經鎖的對照組照樣掉（60 次掉 54） |
| Minor 2：等不到鎖時沒留下「重新接手」 | 已修 | 佔住鎖 7 秒再 `set`，之後守望一輪就改成新名。讀不到 label 時也會留到下一輪，而且只接手一次 |
| Minor 3：`agent start` 失敗的提示 | 已修 | 讀碼與測試；真 herdr 沒試 |

## Important
無。

## Minor
1. `.dkbo/bin/dk-leader:212`：新加的註解第一行沒有縮排，頂在行首，下一行是 4 格。只影響可讀性。

上次的 Minor 4（`.sessions/title/` 沒人清）與 Minor 5（`decisions.md` 舊寫法）已由領導裁定不在本波修，不再列。

## 測試
都在 scratchpad 的副本跑，共用 worktree 沒有寫入。
- 差異包（16:55）與目前工作樹一致：逐檔 blob 雜湊比對相同。
- 用 mawk 當 awk：`46_title`、`25_docs_titlerc`、`37_shellcheck` 加上我的 7 條探測，共 63 條全綠，沒有 skip。
- `13_leader`、`23_leader_kind`、`44_queue`：91 條全綠。
- 沒有跑：完整測試、`09_watch`、`12_task_close`，採 dev 返工報告的結果。

## 疑慮
- 三件事都沒有在真機試過：開 RC、含空白與「・」的標題經真 herdr 傳進 claude、`agent start` 失敗後離開 claude 再重跑。下一個任務交棒時請看一次 claude 行程的參數。
