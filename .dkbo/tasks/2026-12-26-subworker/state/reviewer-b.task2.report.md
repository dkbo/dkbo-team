Important 0 條

# reviewer-b 整枝評議第 2 輪複看（只看增量 2.r1-r2.diff，同時算波 2 最終複看）
## 規格合規
由另一位核對。上一輪的 Important（子代理跑 `dk-resume <別的任務>` 改掉領導綁定）✅ 修好。四種組合（有／沒有 `HERDR_PANE_ID` × 別的任務是 `subagents`／`panes`）各跑一遍，結果相同：
- guard：`dk-resume other`、`dk-resume "" other` 都擋（exit 2）；不帶名字的放行。
- guard 沒跑、帶派工檔那段 `DK_*`：exit 0，領導的綁定沒變。帶自己任務的名字也一樣。
- guard 沒跑又沒帶環境變數：照舊會改綁（別的任務是 `panes` 且沒有 `HERDR_PANE_ID` 時報錯、不改）。腳本分不出他是不是領導，`SUBAGENTS.md` 的殘留風險已寫明要帶 `DK_*` 才有腳本那一層。

別的放行指令會不會寫到領導的綁定或別的任務：**沒有找到**。`SUB_RULES` 裡子代理跑得了的指令，除 `dk-msg` 外共 27 種寫法，多數指名別的任務，比對前後 `.dkbo/` 的檔（`bin/` 除外）；帶身分、不帶身分、別的任務是多窗格，三種各跑一遍：
- `.sessions/` 的綁定檔與別的任務的資料夾都沒被動到。
- 會寫的只有兩支：`dk-process` 寫自己任務的 `process.md`；`dk-pending add` 寫共用的待決清單（`--task` 可以指名別的任務，這是既有功能，只有人能決定）。
- 沒實際跑到寫入的：`dk-review-pack`（夾具沒有那一波，exit 1）、`dk-tier --raise`、`dk-watch` 對多窗格任務起守望。前兩支讀碼看過，只寫目前綁定的任務。
- `dk-metrics --all` 15 秒沒跑完就停掉，到那時沒有寫檔；檔頭寫明只讀。

## Important
無

## Minor
1. `.dkbo/bin/dk-resume:11`：只帶 `DK_AGENT`、沒帶 `DK_TASK_DIR` 時不算子代理，guard 又沒跑的話仍會改綁（已重現）。派工檔是整段一起貼的，要漏貼一半才會遇到。可留；要補就拿掉 `DK_TASK_DIR` 非空這個條件，並重驗多窗格與雜務員工。

## 測試
- 照指示沒有跑整套。跑了這輪動到的三個檔：`10_resume` 30 條、`40_guard` 46 條、`25_docs_subworker` 20 條，全 ok。
- 重現與比對都在 mktemp 夾具裡跑（腳本在 `/tmp/rvb/t2/`），沒有改 worktree、主樹或它們的 git 狀態。沒有起真的子代理。
