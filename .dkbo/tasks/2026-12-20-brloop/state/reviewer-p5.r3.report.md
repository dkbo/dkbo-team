# brief-review p5 第 3 輪複看 — 計畫審查「計畫審查改成收斂迴圈」

整份 request.md 與 brief.md 從頭重讀，再核對第 1、2 輪報告。這輪另外抽查了 `DK_REVIEW_MIN` 在全倉的用處，以及 `dk-msg:98-107` 的「切片過期」提醒（process 00:33 的 trial 行）。

## 需求覆蓋
人的原話（loop、不能提前喊停、上限 4 輪、到上限給人看走勢、同一位續看）逐條都有對應的目標、名詞或 AC。這輪的修改沒有讓任何一條掉出去 ✅。沒有漏接。

## 驗收標準可驗證性
- AC1：舊制測試第二行已經寫死成 `2 skip p1`。我照名詞推了一次：沒有 r2 報告也沒有 verdict → 沒交代 → 略過 → skip，跟定義一致 ✅
- AC2、AC3：不變，可判定 ✅
- AC4：上一輪必改 2 的修法落地了（有人送出或派出就記 round 行，有人送不出才 die；全都失敗就什麼都不寫）。對應的四條測試都可判定：全失敗不寫 round 行、部分失敗後輪內補派記成 `round 2 p1 p3`、兩位同 kind 都要替補時派兩位、全員 pane 都在時帶 `--kinds` 只警告。`dk_review_kinds` 不去重的提醒也寫進去了 ✅。正文與測試清單、契約欄三處的說法互相一致。
- AC5：上一輪必改 1 的修法落地了。全域約束列出唯一例外，AC5 也給了改寫後的斷言：含 `晚到`、`那一輪`、`全員`，用 refute_grep 斷言不含 `skipped (關卡①時未回)` 與 `不等晚到的 reviewer`，可判定 ✅。`DK_REVIEW_MIN` 已經裁定成「迴圈裡要等該輪全員交」，ruling 也記了。
- AC6、AC7：可判定。

## 檔案所有權
不變，沒有重疊。25 歸 backend-docs，例外有明文。`DK_REVIEW_MIN` 的其他出處都不用動：`settings.env` 和 seed 的註解是通用說法，`run/SKILL.md:24` 講的是波審查，`01_common` 只驗預設值。獨佔資源留空沒問題 ✅

## 波次切法
不變，合理。backend-docs 要引用的「部分送不出」「全員交才裁定」兩件事，在契約欄和 AC5 都已經有逐字來源 ✅

## Minor
1. **續看每輪都會撞上 `dk-msg` 的過期切片誤報**（process 00:33 trial 行，brief 還沒處理）。`dk-msg:105` 只要 brief.md 比 `briefs/<名>.md` 新就印「先 dk-wave-open N --refresh」。`--recheck` 的前提正是「brief 剛改過」，所以每輪都會印，而且在計畫階段照提示去跑 `dk-wave-open` 會被計畫審查 pane 擋下，指錯路。這不擋功能（只印到 stderr、訊息照送），`dk-msg` 又沒有人擁有，所以不列必改。建議擇一：
   - 在 AC4(b) 加一句「`--recheck` 自己把 dk-msg 的這行 stderr 濾掉，或改印一行說明」；
   - 或記進 BACKLOG，並在 CHANGELOG 的升級提醒裡帶一句「續看時的切片過期提醒可以忽略」。
2. 部分送不出之後的補派有個時間差：AC4(a) 規定「該輪每位別名的該輪報告都已有結論 → `dk_die`「先記第 N 輪的 verdict」」。部分失敗 die 之後，如果已經送出的 p1 在領導補派之前就交了 r<N+1> 報告，補派會被這條擋下，送不出的那一位就從之後的輪裡消失。結果不會錯放（收斂照算），只是少一位 reviewer。建議 die 訊息提醒「盡快補派」，或在 `.dkbo/README.md` 註明這個時間差。
3. `.dkbo/README.md` 講 `DK_REVIEW_MIN` 的地方（如果有）可以補半句「計畫審查迴圈裡要等該輪全員交，不適用」，免得人看設定註解「至少幾位意見回來才算審查完成」誤會。不補也不影響驗收。

## 測試
本角色只讀，沒有跑測試套件。用過的唯讀指令：
- `grep -rn DK_REVIEW_MIN .dkbo README.md README.en.md tests/unit`：找出 7 處用到它，結論見「檔案所有權」
- `grep -n "refresh|-nt " .dkbo/bin/dk-msg`、`sed -n 98,108p .dkbo/bin/dk-msg`：確認那則過期提醒只印到 stderr、不擋送出，這是 Minor 1 的依據
- `tail process.md`：確認第 2 輪的 ruling 與 trial 行

## 結論
可以開工
