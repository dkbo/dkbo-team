# 子代理模式 結案
結果：待人處理（不開 PR、不合併）   分支：claude/cmp-big-b-sonnet   波數：2
摘要：新增 `subagent` 派工模式（`DK_STAFF_MODE`／`--staff`），`panes` 仍是預設。

## 完成
- AC1–AC9：腳本（`dk-sub`、`lib/submode.sh`、`lib/state.sh` 與各 dk-* 的子代理分支）、文件、changes、`58_submode.bats`、`59_submode_docs.bats`。
- AC10：暫存專案實跑 `greet` 任務：建任務 → 計畫審查（真子代理）→ 關卡① → 實體化 → 派 backend（真子代理）→ 波審查（真子代理）→ 結波 → `dk-task-close` 合併；PATH 前的假 herdr 從未被呼叫。
  - 審查派工單寫 opus（角色檔 L 檔），領導依使用者指定實際用 sonnet/medium 呼叫，該暫存任務的 model 行因此記的是派工單的值。
  - 實跑沒碰到：`--resume`／`--handoff`、整枝評議、真的返工。

## 未完成 / 遺留
- 安裝（`install.sh`）仍要裝好 herdr；單一任務跑起來才不需要。
- 子代理任務沒有守望、整波逾時、dkbo guard；reviewer 唯讀只靠提示。主樹快照只看主 repo，看不到 gitignore 掉的檔。
- 權限詢問與 /clear 後能否續傳舊子代理只查了文件，沒實測。
- Minor 不修：改 settings 不影響既有任務只用 grep 驗；`dk-msg` 只補部分相對路徑；被擋訊息沒提 `--kinds claude`；重驗後 state 一字不差會被 `dk-sub done` 拒收；派工單與 ENTRY 對 `dk-whoami` 的說法不一。

## 驗證
- 起點全套：1978 條 8 紅（`state/baseline-red.txt`）。
- 分支 CI（push）：success，含 shellcheck；bats 步驟在開發分支照設定跳過。
- 收尾全套：見下方「收尾全套」。
- 子代理能力：官方文件（sub-agents 等）查證；實測續傳訊（SendMessage 續傳做完的子代理）可行、子代理起始 cwd＝主 session、沒有 DK_* 變數；本容器 `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH=1`，子代理沒有 Agent 工具（文件寫的預設是三層）。

## 自主裁定（待你複核）
見 process.md 的 `ruling:` 行。另外手動做的步驟：本任務自己用一般子代理、不起 herdr，任務建立、關卡①、派工、審查紀錄與兩波結波都是手寫或手動 commit；波 1 結波閘只因起點清單內紅燈失敗，沒用 `--force` 重跑。
一次內建安全檢查擋下含 `rm` 的指令（清暫存副本），該指令未執行、未重試，改成不需刪除的做法並已回報總管。

## 重要決策
- 子代理模式只支援 claude，非 claude 一律在派任何人前擋下。
- 佇列、BOSS、雜務維持 herdr。同一專案同時只一個子代理任務。
- `install.sh` 不改。

## 給下次的話（≤3 行）
先在 herdr 外跑 `dk-task-new … --staff subagent`，照 run 篇做。

## 時間
2026-12-27 約 08:52 開始 → 約 12:25 收尾（UTC）（含起點與收尾各一次全套，各 40 分鐘以上）。

## 收尾全套
HEAD 7fb3eb1：2009 條，2001 ok、8 紅；紅燈名稱與起點 8 紅完全相同，沒有新紅（`real 46m30s`）。
