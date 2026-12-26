# cloudchief-reviewer-a 報告（波 1）
結論（複看，10:00 的差異包）：**Important 0 條**，新 Minor 1 條。第一輪的 Important 1 與 Minor 1、3、4、5、6 都修好；Minor 2 依 09:53 ruling 記進 BACKLOG。工作樹與 `waves/1.diff` 內容一致，改動的 12 個檔都在所有權內。

## 規格合規
- ✅ AC1：兩種標題、反引號、`&`、`\|` 都逐字進每位成員的切片（`tests/unit/18_wave_open.bats` 有驗；我另用含 `{{PEERS}}` 的內文試過，也沒被換掉）。例外見 Minor 2。
- ✅ AC2：無段、空白段、本機覆寫三種都對，覆寫有註明來源。
- ✅ AC3：逐 repo 一行，沒設的不退回主 repo，覆寫有註明來源。
- ✅ AC4：空字串說得清楚；本機把它改成空的也會註明來源（自己試過）。三種切片都沒有剩下的 `{{`。
- ✅ AC5：`--refresh` 會反映改過的段；既有測試一行未刪未改；輸出、退出碼、process 行的程式碼沒動。
- ✅ AC6：範本提示含「逐字」與 `DK_TEST_CMD`，預設不帶出測試閘段；README 兩處、BACKLOG 刪列（grep 為 0）、changes 三行都在，條數 9＋10＝19 對得上。
- ✅ AC7：七段依序，request.md 的 A 每一點都找得到。
- ✅ AC8：`.dkbo/CLOUD.md:51` 已標「未驗證」，用詞統一。其餘產品說法對過 request.md 與兩頁官方文件，都對得上；email、`env_`、`session_` 為 0。
- ✅ AC9：抽出的 script `bash -n` 與 shellcheck 零警告；repo 名只有一處；三件環境事項與範本七項都在；全新機器完整跑有標「未驗證」。暫存 HOME 實跑採信 backend-docs 的報告，我只重跑了 bats 那條。
- ✅ AC10：兩份 README 各 5 行，小段與文件清單的連結都在，英文版註明是中文說明。
- ✅ AC11：兩位成員的 report 都寫了指令與 exit 0。我在暫存副本把同一組檔逐檔跑過，全綠。

## Important
無。

## Minor
1. （新）`.dkbo/CLOUD.md:120-126`：文件請執行 session「先 export 三個變數」，但 Claude Code 每次 Bash 呼叫的環境變數不會留到下一次（依據是 Bash 工具自己的說明，我沒有實測這三個變數）。照字面分開跑，下一次的 `dk-task-new` 會停在 `not running inside herdr (HERDR_ENV!=1)`（`.dkbo/lib/common.sh:107`）。建議補一句「跟後面的指令寫在同一次執行裡」。錯誤訊息看得懂、不會弄壞東西，所以不擋合併。

## 返工逐條複看
backend-docs：
1. ✅ `CLOUD.md:51` 補「未驗證」。
2. ✅ `CLOUD.md:141`、`:143` 的「我」改成「使用者」，範本裡沒有剩下的「我」。
3. ✅ `CLOUD.md:3`、`:45-47` 統一成「未驗證」。
4. ✅ `CLOUD.md:48` 寫出兩頁頁名並各附連結。
5. ✅ `CLOUD.md:27` 命名改標「已驗證」。
6. ✅ `CLOUD.md:118-129` 啟動步驟與清單、09:44 ruling 逐點相符，沒有多加推論。讀碼也對得上：`dk-task-new:7`、`dk-leader:9` 要 `HERDR_ENV=1`，`dk-task-new:260` 要 `HERDR_PANE_ID`，`dk-leader:140-141` 要 workspace id（沒有 `HERDR_WORKSPACE_ID` 時退回任務記的 `DK_WORKSPACE`）。我沒有在雲端 session 重跑這段。

backend：
1. ✅ `.dkbo/README.md:171`、`.dkbo/templates/brief.md:6` 補上多 repo 的 `DK_TEST_CMD_<名>`；「逐字」與 `DK_TEST_CMD` 都還在。
2. ✅ `CLOUD.md` 的連結移到「每台主機自己的設定」節尾。
3. ✅ BACKLOG 新增一列，`grep -c 測試閘段` 仍是 0。

返工沒有動到腳本與 `18_wave_open.bats`；`25_docs_cloudchief.bats` 只加 3 條，原 7 條沒改。

## 測試
都在暫存副本（獨立 git 倉）跑，沒有動共用 worktree。
- 複看：測試閘那組檔，加 `15_brief_lib`、`16_brief_check`、`37_shellcheck`、`49_multirepo_close`，共 25 檔，全部 exit 0、沒有 `not ok`；`25_docs_cloudchief` 是 10 條。
- 第一輪：相關測試 46 檔，44 檔全綠，2 檔共 4 條紅（`12_task_close` 第 88 條、`39_procs` 第 2、4、6 條）。base `947e159` 上同樣 4 條也紅，不是這一波造成的；PR 的 CI 會不會紅我沒辦法確認。返工只動文字與文件測試，這 2 檔沒有重跑。
- 沒跑：`09_watch`、`11_chore`、`26_watch_events`（request.md 記錄原本就紅），以及 `06_msg`、`56_deliver` 等其餘檔，留給 PR 的 CI。
- bash 3.2 沒有實機可跑，只讀碼看過，沒看到 bash 4 語法。

## 自我審查
只寫了自己的 state 與報告。

## 疑慮
無。
