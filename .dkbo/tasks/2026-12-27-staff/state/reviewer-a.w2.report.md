# 波 2 審查（reviewer-a，兩段分工都做）

差異包跟目前工作樹一致。實跑都在暫存複本，沒動 worktree。整套測試沒跑（照切片）。

## 規格合規
- AC1–AC9：波 1 已審，本波只核對文件寫法。文件寫的旗標與行為跟腳本對得上（`--staff`、`--started`、`--as`、`--resume`、`--kinds "claude claude"`、換 session 後的 `dk-resume <任務>` 都實跑過）。
- AC10 ✅ 沒有守望、guard 不自動掛、只能 claude、佇列／BOSS／雜務要 herdr，都有寫（`.dkbo/README.md:238` 起）。
- AC11 ⚠️ 每個檔都有寫怎麼選、差別、限制，需求 5 四題都有來源，內容跟官方文件副本相符。缺一塊：沒有 herdr 時「小」的請求怎麼辦（見 Important 1）。
- AC12 ✅ 證據夠。我核對了暫存專案：三個合併 commit（b12a5a7、6b350b5、f872a27）都在 main，三個任務都凍結成 subagent，13 筆 model-actual 都是 opus/medium，假 herdr 紀錄只有事後手動那一次，兩份專案的測試重跑都過。限制：領導的子代理操作寫在提示裡，沒驗到「只靠新文件就會做」，qa 報告有明講。
- AC13：我在暫存複本單獨跑，14_install 29 條、25_docs_staff 8 條全過；整套與 shellcheck 由領導跑。
- 越界：沒有。14 個檔都在 backend-docs 的所有權內，14_install 只新增、沒改舊斷言。
- 隱私：本波的檔沒有 email、session 連結、環境編號、家目錄路徑。

## Important
1. `.dkbo/skills/plan/SKILL.md:10`（同一規則也在 `.dkbo/LEADER.md:15`、`.dkbo/skills/brain/SKILL.md:14`）：沒有 herdr 的人提小改動會走進死路。
   - 規則是「判成小就不開任務，改派雜務」，但 `dk-chore` 一定要 herdr。實測在沒有 HERDR_* 的 Claude Code 裡跑，只印 `dk: not running inside herdr (HERDR_ENV!=1)`、exit 1，沒有出路。
   - 限制只寫在 `.dkbo/README.md:244`，領導照做的 plan、LEADER 都沒提。小改動很常見，這正是新模式要服務的人。
   - 修法：plan 第 10 行（最好 LEADER 也加）補一句：不在 herdr 裡就派不了雜務，小的也開子代理任務，級別填「中」。

## Minor
累積的 7 條，都不必在 merge 前修：
- minor 1（兩則 [BUG] 回一則 [FIXED]）：可留，run 篇第 4 條已寫「一次退回寫成一則」。
- minor 1（派工單會帶上，對審查員不成立）：可留，run 篇第 7 條已講清楚。
- minor 2（切片過期提醒消不掉）：可留，記 BACKLOG。
- minor 2（整枝評議報告蓋掉波審查報告）：可留，記 BACKLOG；會丟紀錄，建議排前面。
- minor 2（結案被擋沒說要 --agent）：可留，run 篇第 3 條已補做法。
- minor 2（紀錄 commit 收進暫存檔）：可留，記 BACKLOG。
- minor 2（沒有 herdr 指令時無聲退出）：可留，記 BACKLOG；下面第 2 條同根因，一起修。

本波新的：
1. `.dkbo/skills/run/SKILL.md:18`：建議順手修。只寫 `dk-spawn <角色> [別名] --resume`，照打會把檔位掉回 M。實測 L 檔 opus/medium 的 dev 重派後變 sonnet/high。改成「照 `dk-resume` 印的整串貼」即可。herdr 模式的故障段本來也是這樣寫。
2. `.dkbo/install.sh:14`：herdr 指令在但跑不起來（`herdr --version` 失敗）時，仍然一字不印就 exit 1（實測）。
3. `.dkbo/install.sh:9`：`settings.env` 是 Windows 換行時讀不到 `subagent`，訊息卻叫人寫已經寫了的那一行。會擋下，不會裝錯。
4. `.dkbo/README.md:256`：官方文件（env-vars）說 `--continue` 或不帶 id 的 `--resume` 可能拿到別的 session id。這時會說沒有綁定任務，`dk-resume <任務>` 重新綁定即可，但它接著印的重派提示未必需要照做。補一句「先試 SendMessage，回 No transcript found 才重派」。沒實測。
5. `.dkbo/README.md:257`：`-p` 的連結指到 `#permissionrequest-decision-control`，那句話其實在 `#permissionrequest` 那一節。
6. `.dkbo/skills/run/SKILL.md:19`：審查中換 session，舊審查員只能記 skipped，之後 `--auto` 一定退回等人（實測 `auto-declined: 波 1 的審查不是全 ok`）。符合既有規則，補半句可免誤會。
7. `tests/unit/25_docs_staff.bats:56`：只查腳本裡有沒有那個字串，註解裡有也會過。行為已由 59、60 驗，可留。
8. `tests/unit/25_docs_staff.bats:29`：寫「沒實測」也會被當成有來源。目前四題都有連結，可留。
9. `README.en.md:163`：中文版拿掉了「全部」封裝 herdr，英文還是 `wrap herdr`。
10. 主工作樹根目錄有一個沒進版控的 `shellcheck_py-*.whl`，不屬於本波，提交前別收進去。

## 第 2 輪
結論：Important 0 條，沒有帶進新錯。

- Important 1 ✅ 修好。plan:10、LEADER:15、brain:14 都寫明不在 herdr 裡派不了雜務、改開子代理任務、級別填「中」；「中」是 `dk-brief-check` 收的值。brain 篇已補進 brief 的所有權（brief.md:40），不算越界。
- Minor 1 ✅ run 篇:18 改成貼 `dk-resume` 印的整串，並說明漏參數會掉回 M。
- Minor 4 ✅ `.dkbo/README.md:256` 補了先試 SendMessage、不行才重派。
- Minor 5 ✅ `-p` 連結改到 `#permissionrequest`，文件副本有這個標題。
- Minor 6 ✅ run 篇:19 補了 `--auto` 會退回等人。
- Minor 9 ✅ README.en.md:163 已對齊中文。
- 新測試 1 條逐篇驗出路；changes 的測試數改成 +64，對得上。run 篇仍是 60 行。
- 在暫存複本跑：25_docs_staff 9 條、04_docs 10 條全過。其他測試這輪沒重跑。
- Minor 2、3、7、8、10 沒動，可以留。
