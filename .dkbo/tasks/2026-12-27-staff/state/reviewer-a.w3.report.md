# 波 3 審查（第 2 輪整枝評議）reviewer-a
結論：Important 0 條，可以合。
對象是 worktree 的 1e44a05（相對 eaa33c9）。探測都在暫存複本實跑，整套 bats 沒跑（領導在跑）。

## 規格合規
- 上一輪 Important 1 ✅ 修好（重跑原本的重現）：`dk-resume` 不再說 dev「已交件」，改印重派指令；「未處理訊息」多一則「請轉給 one-backend：[BUG] …」；`dk-wave-close` 擋下並講怎麼做。
- 正常流程沒有被誤擋 ✅ qa 退回 → 領導換句話轉送 → dev 改完回 `[FIXED]` → qa 重驗 → 結波，走得完（實跑）。dev 只把 `[FIXED]` 回給 qa 也放行（60 有測）。
- 上一輪 Minor 1 ✅ 整枝評議後開修復波，會直接印 `dk-wave-close --agent one-reviewer-a`，照做就開得了波（實跑）；run 篇第 3 條已補。
- 上一輪 Minor 2 ✅ 重派只帶本波開波之後的訊息。`dk-wave-open --refresh` 不會把刷新前的 [BUG] 濾掉（實跑）。
- AC7 ✅ 上一輪的缺口補上了。其他驗收標準這一波沒有影響；AC13 等領導的整套結果。
- herdr 模式不受影響 ✅ 新的程式都先判斷是子代理任務才走；`dk-wave-close` 只是多讀一欄。60 的 25 條全過，既有的 08_wave_close 全過，斷言沒有改。

## Important
無

## Minor
累積的 7 條：判定同上一輪，沒有必須在 merge 前修的。

1. dev 自承的洞，`.dkbo/lib/prompt.sh:51`：判 Minor，可留，記 BACKLOG。
   - 重現得到：領導先送審查的 `[BUG]`，qa 的 `[BUG]` 還沒轉，dev 回 `[FIXED]`，結波就放行。審查與 qa 並行時真的會碰到。
   - 不算 Important：這時「未處理訊息」仍列著「請轉給 …：[BUG] …」，qa 的報告與 process 的 `rework` 行也在，要領導全部略過才會漏。herdr 模式的結波閘同樣不查 [BUG]。
   - 以後要修：同事的 `[BUG]` 要等領導送過訊息給那位 dev 之後，他的回覆才算數。
2. `.dkbo/bin/dk-wave-close:53`：領導裁定 qa 的 `[BUG]` 不成立時也會被擋，訊息只教「轉給他、等 [FIXED]」。出路是送 dev 一則說明，請他回 `[DONE]`；訊息或 run 篇補半句即可。
