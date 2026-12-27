# submode 波 2 複看（reviewer-c）

讀工作樹判定，沒有跑測試（59 bats 9 條的紅綠只有 backend report 的紀錄）。

## 規格合規
- I1（沒裝 herdr 裝不起來，與「怎麼選」矛盾）✅ 已解決：三份 README 的表格、「怎麼選」、限制段都寫明安裝仍要裝好 herdr、不必在 pane 內跑、`HERDR_ENV` 那一行可拿掉；前置需求註明 pane 要求只限 panes。`install.sh` 不改是領導裁定。
- I2（`[FIXED]` 沒接住）✅ 已解決：`.dkbo/skills/run/SKILL.md:16`（`[DONE]`／`[FIXED]` 都跑 `dk-sub done`，修好後轉 qa 重驗）、`.dkbo/PROTOCOL.md:7`、`.dkbo/lib/prompt.sh:48` 三處一致。
- AC9 ✅
- 上輪本波 Minor：1（前置需求）、2（通知）、3（plan 篇 reviewer 份數）已處理。

## Important
無。

## Minor
累積 Minor 判定與上輪相同：全部可留，沒有 merge 前必修的。
1. `README.en.md:48`：插入句把原句切開，成了「see "Staffing" for subagent tasks; — older refuses to run」，標點壞掉、「older」失去主詞。建議把插入句移到括號尾端。`README.md:48` 的「低於就拒跑」同樣被插入句隔開，讀得懂。
2. `changes/2026-12-27-submode.md:1`：「單一任務不需 herdr」會進 CHANGELOG，沒提安裝仍要 herdr；可改成「跑任務不需 herdr（安裝仍要）」。
3. `.dkbo/skills/run/SKILL.md`：刪掉的六處標題前空行仍在（上輪第 4 條），可留。
