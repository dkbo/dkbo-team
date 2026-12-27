# 整枝評議 reviewer-a
結論：Important 1 條（很小的修補），其餘可以合。
worktree 在 eaa33c9、沒有未 commit 的改動。我讀了整份程式差異，並在暫存複本另寫 3 條探測實跑。整套 bats 與 shellcheck 沒跑（領導在跑）。

## 規格合規
驗收標準（AC1–AC9 的細節波 1 已逐條審過，這裡核對跨檔是否對得上）：
- AC1、AC2、AC4、AC5、AC6、AC8、AC9 ✅ 程式、文件、測試三邊一致。
- AC3 ✅ 59_staff.bats 的整條流程用假 herdr，紀錄是空的。
- AC7 ⚠️ 照 brief 字面都有做；但「員工互送、由領導轉」漏轉時沒有任何提醒，見 Important 1。
- AC10、AC11 ✅ 限制與選法都有寫。文件的 `DK_STAFF="subagent"` 安裝步驟我照貼跑過，裝完能開子代理任務（這台有 herdr，沒驗到「沒有 herdr」那一支，那支由 14_install 蓋）。
- AC12 ✅ qa 報告有證據，波 2 審查已核對；沒跑到的項目報告有列。
- AC13 未判，等領導的整套結果。

需求 1–7：
1. ✅ 專案預設、開任務可改、中途不混用。
2. ✅ 流程與紀錄都走同一套；做不到的（守望、guard）有明說。
3. ✅ codex／agy 擋下，不會默默換。
4. ✅ 單一任務不用 herdr；佇列、BOSS、雜務不改。
5. ✅ 四個問題都附文件連結或「實測」，沒實測的也有標。
6. ✅ 文件與 changes 都有，每項行為有 bats。
7. ✅ 真的跑過（暫存專案）。

- herdr 模式不變 ✅ 新分支都先判斷是子代理任務才走；這輪是讀碼，逐字比對波 1 做過。已知差異只有 process 多一行 `staff herdr`，和不在 herdr 裡時錯誤訊息多一句（波 1 已接受）。
- 越界：沒有。隱私：新增的行裡沒找到 email、session 連結、家目錄路徑。

## Important
1. **qa 送 dev 的 [BUG] 領導漏轉時，工具說沒事，波照樣結掉。**（實跑）`.dkbo/lib/prompt.sh:44`（`dk_staff_pending`）、`.dkbo/bin/dk-resume:57`、`.dkbo/bin/dk-wave-close:48`
   - 步驟：dev 交件 → qa 用 `dk-msg --as` 送 dev `[BUG]`（只落盤）→ qa 交件 → 領導還沒轉就換了 session → `dk-resume`。
   - 結果：`dk-resume` 說 dev「已交件，不用重派」，「未處理訊息」也沒有這則 BUG，因為那一段只列寄給領導的。接著 `dk-wave-close` 直接放行並 commit。只剩 process 的 `rework 1 backend qa`、qa 的報告與 qa 自己寫的 [DONE] 內文看得出來。
   - 原因：`dk_staff_pending` 只算領導送的訊息。herdr 模式會真的送到 dev，沒有這個問題。
   - 修法：`dk_staff_pending` 也算同事送來的 `[BUG]`（他回領導 [DONE]／[FIXED] 就清掉），派工單與 `dk-resume` 就會帶上；`dk-wave-close` 對子代理任務的 dev 有未回的 `[BUG]` 時擋下。60 補一條測試。

## Minor
累積的 7 條，沒有一條必須在 merge 前修：
- minor 1（兩則 [BUG] 回一則 [FIXED]）：可留，run 篇已寫一次退回寫成一則。
- minor 1（「派工單會帶上」對審查員不成立）：可留，run 篇第 7 條已講清楚。
- minor 2（切片過期提醒消不掉）：可留，記 BACKLOG。
- minor 2（整枝評議報告蓋掉波審查報告）：可留，記 BACKLOG，會丟紀錄，排前面。
- minor 2（結案被擋沒說要 --agent）：可留；跟下面第 1 條同一件事，一起修最省。
- minor 2（紀錄 commit 收進暫存檔）：可留，記 BACKLOG。
- minor 2（沒有 herdr 指令時無聲退出）：可留，記 BACKLOG。

這次新看到的：
1. `.dkbo/bin/dk-wave-open:29`：建議順手修。整枝評議後要開修復波、審查員還沒收時，它說「先 dk-wave-close」，`dk-wave-close` 又說「先 dk-wave-open」，兩邊互指（實跑）。這句是本次新寫的；沒有開著的波時改印 `dk-wave-close --agent <員工>`。run 篇第 3 條也只提結案前要收，補上「開修復波前」。`dk-resume` 印的做法是對的，所以不會真的卡死。
2. `.dkbo/lib/prompt.sh:44`：dev 交件後領導送的 `[ANSWER]`／`[DECISION]`，到下一波重派同一位時仍列為「還沒處理的訊息」，要他照做（實跑）。多半只是多做一次確認；只算本波 `wave-open` 之後的訊息就好。
