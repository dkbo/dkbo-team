# submode 波 2 審查（reviewer-c：文件與文件斷言）

依讀碼判定，沒有跑任何測試或腳本（59_submode_docs.bats 的綠燈只有 backend report 的紀錄）。

## 規格合規
- AC9 ❌ 六類文件與 `changes/2026-12-27-submode.md` 都有寫，但有兩處敘述照做做不到或走不完（Important 1、2）。逐項：
  - 怎麼選 ❌（Important 1）；差別 ✅
  - 僅 Claude、不能指定 kind／cwd ✅
  - 無守望、無 BLOCKED／LIMIT／TIMEOUT、無整波逾時 ✅
  - 沒有 dkbo guard、reviewer 唯讀只靠提示 ✅
  - /clear 後要重叫 /dkbo-run 跑 dk-resume；舊子代理續傳未載明、用 --resume ✅
  - CLAUDE_CODE_EFFORT_LEVEL 蓋過 effort、effort 需支援版本 ✅
  - 同時只一個；雜務／BOSS／佇列仍需 herdr ✅
  - 派工提示禁止再開子代理 ✅（`.dkbo/lib/prompt.sh` 的 `dk_first_prompt_sub` 有這句）
  - run 篇流程 ❌（Important 2）；plan／init／LEADER／PROTOCOL 有提派法 ✅
  - changes 小檔格式 ✅；測試條數 22＋7 與 backend report 一致
- AC1–AC8：本波只拿文件敘述對腳本（dk-spawn 的呼叫參數、TaskStop、dk-msg 印法、主樹閘），除上述外沒看到不符。
- AC10、AC11：不在本切片。
- 全域約束 ✅ 本波只動文件與新測試檔，沒動 VERSION、CHANGELOG.md、`.claude/`；掃任務紀錄、README、changes 沒看到 email、session 連結、環境編號。shellcheck、bash 3.2 本波無新腳本，未驗。

## Important
1. **「只有 Claude Code 就選 subagent」做不到：沒裝 herdr 連安裝都過不了。** `README.md:90`、`README.en.md:90`、`.dkbo/README.md:24` 建議「只有 Claude Code（例如雲端 session 或一般終端機）」選 `subagent`。但 `.dkbo/install.sh:7` 跑 `dk_herdr_check`，`herdr --version` 讀不到就 `dk_die`（`.dkbo/lib/common.sh` 的 `dk_herdr_check`）。README 的貼上安裝段還要求 `HERDR_ENV=1`（`README.md:53`、`README.en.md:53`）。表格裡「安裝時 install.sh 仍會檢查版本」（`README.md:86`）沒講「沒有 herdr 就裝不起來」，照「怎麼選」走的人第一步就停住。修法（只改文件）：寫明安裝仍需先裝 herdr（不必在 pane 內跑 install.sh，貼上段的 HERDR_ENV 檢查也要註明），或把「只有 Claude Code」改掉。要讓 install.sh 免 herdr 是行為變更，需領導決定。
2. **子代理模式的返工回覆 `[FIXED]` 沒有任何文件接住。** `dk-msg` 對已交件的 dev 送 `[BUG]` 時附「做完先改寫 state 再回 [FIXED]」（`.dkbo/bin/dk-msg:104`，`:143` 要求以最後回覆回報），PROTOCOL 類型表也要求回 `[FIXED]`。但 run 篇收件只寫「回覆 `[DONE]` 就跑 `dk-sub done`」（`.dkbo/skills/run/SKILL.md:16`），`.dkbo/PROTOCOL.md:7` 與派工單（`.dkbo/lib/prompt.sh:48`）的回覆清單也沒有 `[FIXED]`。同一次 `dk-msg` 已記 `reassign`，領導照文件不跑 `dk-sub done`，就不會再記 `dev-done`，dev 的 state 格式檢查也跳過。另外 panes 模式是 dev 直接把 `[FIXED]` 送 qa 重驗；子代理模式文件沒叫領導把它轉給 qa（`SKILL.md:16` 只寫 qa → dev 單向），qa 的 BUG 迴圈停在這裡。修法：run 篇第 3 步寫「`[DONE]`／`[FIXED]` 都跑 `dk-sub done`；qa 提的 BUG 修好後由你 `dk-msg <qa> "[TASK] 重驗 …"` 照印的 SendMessage」，PROTOCOL 子代理段補 `[FIXED]`，59 bats 加一條斷言。

## Minor
累積 Minor 判定（切片沒列條目，取 process.md 兩條 `minor 1:` 與前輪報告仍在者）：
- 主樹快照只看主 repo、看不到 gitignore 檔：可留，本波已寫進限制。
- 「改 settings 不影響既有任務」只用 grep 驗：可留。
- `dk-sub done` 對一字沒改的 state 拒收（reviewer／qa 沒有先改寫的尾註）：可留，訊息有指路。
- pm 在 `.panes` 記 tab 0（brief 寫 `1 0`）：可留。
- `dk-msg` 只把 `briefs|state|waves|spawn/` 補絕對路徑：可留。

本波：
1. `README.md:48`、`README.en.md:48`：前置需求仍寫每支 dk-* 都驗 herdr、要在 pane 內，沒註明只限 panes（`.dkbo/README.md` 有補一句）。
2. `README.md:86`（另兩份同）：「跑任務不呼叫 herdr」不完全精確。`dk-pending add` 與 `dk-ship` 的通知仍會呼叫 `herdr notification`（失敗吞掉）；沒有 herdr 時待決事項不會推通知，子代理模式的人要自己看。
3. `.dkbo/skills/plan/SKILL.md:15`：「派 2–3 個 kind」在子代理任務只能是 claude，沒說這時派幾位。
4. `.dkbo/skills/run/SKILL.md`：順手刪掉六處標題前的空行（含與本任務無關的段落）。
