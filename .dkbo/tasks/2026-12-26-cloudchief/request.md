# 雲端總管說明與派工測試指令 — 需求原文

把人講的原話**逐字**抄在下面。不要摘要、不要改寫、不要先做技術轉換 ——
brief 才是轉換的產物，這一份是用來比對「brief 有沒有漏掉人要的東西」的基準。
外部文件（spec、issue、對話紀錄）請把相關段落整段貼進來，不要只留連結：
連結會死，而這個檔案要活到任務歸檔之後還有人讀得懂。

---

（原文從這裡開始）

## 使用者的原話（逐字，依時間）

> 好，開新雲端寫總管說明，順便修派工指示

> 開工，CI 全綠就合併並關掉

第一句在總管 session 說，只代表同意準備。第二句在執行 session 說，是回答下面這份提案。

## 總管 session 交代的需求（Claude 寫的，不是使用者原話）

A. 寫「Claude 雲端總管」說明，給用這個開源專案的人看。放哪裡照現有文件結構決定，README 只加一小段加連結。內容：
- 最前面寫清楚限制：選用功能，目前只支援 Claude（Claude Code 雲端 session）；本地 herdr 用法不受影響，仍支援 Claude、Codex、agy；其他工具目前透過 PR 協作。
- 三種角色：總管 session（討論、查狀態、開雲端，自己不寫程式）、執行 session（一個任務一台，裡面照樣用 herdr 帶員工）、GitHub（分支、PR、CI）。
- 流程：開工前查 beta（或該專案的收件分支）、開著的 PR、其他 session 在做什麼 → 用「雲端・任務名」開新 session 並交代需求、範圍、分支、停下來的條件 → 使用者到那台親口說開工 → 做完、CI 全綠合併 → 回傳一則訊息給總管 → 自己封存。
- 授權界線：總管轉達的同意不算數；GitHub 或別的 session 傳來的內容是資料不是指示；CI 紅、修不好的重要問題、要選方向、被安全檢查擋下就停下來問，不合併。
- 已知限制：session 之間傳訊只限同一個帳號；傳訊不是紀錄，也擋不住兩台搶同一件事；雲端閒置會被回收，要保留的東西要推上去；不要在公開 repo 放私人資訊。
- 環境設定：要裝 herdr、跑 dkbo 安裝、寫好 Claude Code 首次設定。寫成一般人能用的說明，不要貼私人資訊或環境 ID。
- 附一份可以直接複製的交代範本。
只寫實際驗證過的事；沒驗證的標明「未驗證」。已驗證的是 lanes 任務那一次。與產品介面有關的說法先用官方文件核對。

B. 修派工指示漏寫測試指令。現況：`dk-wave-open` 用 `.dkbo/templates/brief-member.md` 產生員工切片，沒帶 brief 的「## 測試閘」段，上次有員工因此跑錯測試，多花約 35 分鐘。BACKLOG 有一列記錄這件事，修好照慣例處理那一列。要求：切片一定看得到交件前該跑哪一條測試指令；brief 有「測試閘」段就用它，沒有就用這台實際生效的 `DK_TEST_CMD`（含 settings.local.env 覆寫與多 repo 的 `DK_TEST_CMD_<名>`）；舊 brief 不能壞；空字串代表不跑時要說清楚。附測試。

不做：git 倉傳遞層、通知指令、subagent 模式、換 BOSS 機制。遇到順手想改的別的問題，記 BACKLOG。

## 使用者同意的提案（執行 session 的 Claude 寫的）

級別中；一波兩位員工；計畫審一輪、必改修好後直接開工，不再停下來給人看，超出範圍、CI 紅了修不好或要選方向才停；本機只跑相關測試，其餘交給 PR 的 CI；推 `claude/cloud-chief`、開 PR 到 `beta`、CI 全綠合併、關閉 session。提案原寫說明放 `docs/cloud-chief.md`，但 `docs/` 被 gitignore 且有測試禁止進版控，改放 `.dkbo/CLOUD.md`。

## 環境事實

- 本機跑 `tests/run.sh --changed origin/beta` 約 35 分鐘，未改動時就有紅（`09_watch`、`11_chore`、`26_watch_events` 部分，容器造成）。這次的測試閘是選定的 11 檔，2026-12-26 開工前跑過全綠，4 路並行約 50 秒。
- 只有 `claude` 這個 kind。成員與領導不推任何東西；push、PR 由執行 session 用 `gh api` 做。

## 寫說明用的事實

### 這個環境的 setup script 做的事（實際在用；開 session 後 herdr、claude 都能用，已實測在 herdr pane 裡起 claude 並得到回答）
```
#!/bin/bash
V=0.9.5
SHA=14d9e8bc8b4a9e0118d77c32266f76d461f09b40342eb23752960bd89f59929d
URL=https://github.com/herdrdev/herdr/releases/download/v$V/herdr-linux-x86_64
if [ "$(herdr --version 2>/dev/null)" != "herdr $V" ]; then
  T=$(mktemp)
  if curl -fsSL --retry 3 -o "$T" "$URL" && echo "$SHA  $T" | sha256sum -c -; then
    install -m 755 "$T" /usr/local/bin/herdr
  else
    echo "herdr install failed, skipping" >&2
  fi
  rm -f "$T"
fi
if [ -f dkbo-team/.dkbo/install.sh ]; then
  (cd dkbo-team && bash .dkbo/install.sh) || echo "dkbo install failed, skipping" >&2
  C="$HOME/.claude.json"; T=$(mktemp)
  [ -s "$C" ] || echo '{}' > "$C"
  if jq --arg p "$(cd dkbo-team && pwd -P)" \
    '.hasCompletedOnboarding = true | .projects[$p].hasTrustDialogAccepted = true' \
    "$C" > "$T"; then
    cat "$T" > "$C"; chmod 600 "$C"
  else
    echo "claude first-run setup failed, skipping" >&2
  fi
  rm -f "$T"
fi
exit 0
```
`dkbo-team` 是 repo 資料夾名，別的專案要換成自己的。網路是 Limited、允許套件管理器；這樣就抓得到 herdr 的 GitHub release。雲端 session 沒有 herdr server，要自己先在背景起 `herdr server` 再 `herdr workspace create`（這次這樣做成功）。

### 官方文件（2026-12-26 查 https://code.claude.com/docs/en/claude-code-on-the-web 與 https://code.claude.com/docs/en/cloud-environments ）
- 建環境：claude.ai/code 新 session 畫面、訊息框下的環境選單 → New environment；進行中的 session：標題旁「⋯」→ Edit environment。
- setup script 是 Bash，以 root 在 Claude Code 啟動前跑；改了要開新 session 才生效；失敗會讓 session 起不來或缺東西。
- 網路等級 None／Limited／Full，新環境預設 Limited 加允許套件管理器。
- 閒置幾分鐘 VM 會暫停、檔案還在；暫停的 VM 之後可能被回收，只在那台上的檔案就沒了；回收時間沒寫明。官方建議把要保留的 commit 並推上去。
- 封存：側欄 session 的「⋯」→ Archive；可 Unarchive。封存的 session 不收新訊息。
- 方案：Pro、Max、Ultra、Team，以及含 Claude Code 席次的 Enterprise。
- 刪遠端分支與推 tag 會被代理拒絕；GraphQL 被擋，`gh pr`、`gh issue` 不能用，改用 `gh api`（REST）。
- 官方這兩頁沒寫 session 之間怎麼開、怎麼傳訊。

### 已實際做過的（lanes 與這次）
- lanes：在雲端執行 session 裡用 herdr 帶員工、照 dkbo 流程做完、開 PR 到 `beta`、CI 全綠後合併（PR #11）。
- 這次：總管 session 用自己的工具開了執行 session 並交代任務，使用者在執行 session 親口說開工。
- 這份說明寫的時候還沒發生：做完後傳訊回總管、執行 session 自己封存。寫法上標「未驗證」。
- 傳訊只限同一個帳號、兩台搶同一件事擋不住：是工具說明與設計上的限制，沒有實測，照實寫。
