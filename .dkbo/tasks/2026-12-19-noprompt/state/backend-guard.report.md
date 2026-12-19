# backend-guard 報告（波 1）
## 做了什麼
- 新檔 `.dkbo/hooks/dk-guard`（可執行，bash 3.2）：stdin 讀 PreToolUse JSON，用 jq 取 `.tool_input.command`（不是字串就放行）。自己寫的小詞法器，依未加引號的 `;`、`&&`、`||`、`|`、`&`（`2>&1`、`&>` 這類重導向除外）、換行切段；單引號、雙引號、反斜線、`$( … )`、反引號都照 shell 規則處理（命令替換整段併進目前的字、不切段）；heredoc（`<<`、`<<-`、帶引號的結尾記號）內文跳過；字首的 `#` 註解跳過。每段去掉 `VAR=值` 與 sudo／command／env 前綴（含它們的選項）後判：
  - ① `git push`；② `git reset --hard`、`git clean`；③ `git branch -d/-D/--delete`（也認 `-Dr` 這類合寫）；④ `git stash`（list/show 以外與裸 stash）、`git checkout` 帶 `--` 或 `.`、`git restore` 不帶 `--staged`/`-S` 或帶 `--worktree`/`-W`；git 的全域選項（`-C`、`-c`、`--git-dir`…）先跳過再取子指令，`/usr/bin/git` 取 basename
  - ⑤ `rm` 同時有遞迴（`-r`/`-R`/`--recursive`）與強制（`-f`/`--force`），任意順序與合寫；`--` 之後不當選項
  - ⑥ `rm` 任一參數含未加引號的 `*`、`?`、`[`，或原文含 `$(`、反引號（引號內也算）
  - ⑦ `pnpm deploy`、`pnpm cp`（跳過 `-C`/`--dir`/`--filter` 等選項）
  - ⑧ `DK_GUARD_DENY_RE` 對去掉前綴後的那段原文做 ERE 比對（`[[ =~ ]]`），樣式名「專案自訂」
  - `bash`/`sh`/`zsh`/`dash`/`ksh` 的 `-c`（含 `-lc` 這類合寫）字串遞迴判一層
- 拒絕：exit 2，stderr 一行 `dkbo guard: 已擋下 <樣式名>。<替代做法>。做不到就 dk-msg leader "[ESCALATE] …"，不要換寫法繞過。`；放行：exit 0、無輸出。
- 失敗放行：沒有 jq、stdin 不是 JSON、沒有 `.tool_input.command` 或它不是字串時 exit 0。`DK_ROOT` 沒設、`settings.env` 讀不到、`DK_GUARD_DENY_RE` 不是合法 ERE 時只略過專案自訂那一條。`DK_GUARD_DENY_RE` 只取 `settings.env` 的值（在子殼先 unset 再 source），繼承來的同名環境變數不算。
- 效能：`export LC_ALL=C` 按位元組掃描，引號內的普通字元整段搬。原本逐字元的版本跑 23KB 的 commit 訊息要 7.3 秒（UTF-8 下 `${s:i:1}` 是平方時間），現在 0.015 秒。
- 檔頭註解：用途、介面、比對方式、失敗放行與「不是安全邊界」、已知不處理的形狀；來源為 mattpocock/skills 的 `skills/misc/git-guardrails-claude-code`（MIT，copyright Matt Pocock，授權全文在同目錄 `LICENSE-mattpocock-skills`），並一句話說明改了什麼。
- 新檔 `.dkbo/hooks/LICENSE-mattpocock-skills`：從 request.md 末段逐字抽出，與本機那份上游複本 `diff` 一致。
- `.dkbo/settings.env`、`.dkbo/templates/seed/settings.seed.env`：在 `DK_SETUP_CMD` 那段之後加 `DK_GUARD_DENY_RE=""` 與一行註解。
- 依領導 DECISION（切片已把兩檔劃給我）：`tests/unit/23_leader_kind.bats:41` 的 `^DK_` 鍵數期望 11→12，註解補 `DK_GUARD_DENY_RE`；`tests/unit/34_kind_down.bats` 第 9 條的 `Nov 11th, 2026` 與 `2026-11-11T15:15` 同步改成 2030 年，lib 沒動。
- `tests/unit/37_shellcheck.bats`：`sc_targets` 加 `.dkbo/hooks/dk-guard`，覆蓋那條測試補一條 `grep -qx` 斷言（標題同步改）。
- 新檔 `tests/unit/40_guard.bats`：26 條（AC1 每一類、AC2 必放行與必拒絕清單、切段與前綴、git 全域選項、`bash -c` 遞迴、heredoc、註解、長的多位元組字串、四種失敗放行、`DK_ROOT` 不存在或沒設、AC3 命中／空字串／壞 ERE／環境變數不算、AC5 授權與檔頭）。

## 測試
### 紅
`tests/run.sh tests/unit/40_guard.bats tests/unit/37_shellcheck.bats`（dk-guard 與 LICENSE 還沒寫、settings 還沒加鍵，37 的集合已加 dk-guard）
`1..25`，`not ok 2 AC1 ① git push 任何形式都拒絕，替代做法是合併由領導做`……25 條紅 23 條（只有 37 的兩條自我驗證綠；37「零警告」那條紅，因為 shellcheck 報 dk-guard 不存在）
### 綠
`tests/run.sh tests/unit/40_guard.bats tests/unit/37_shellcheck.bats`
`1..26`，26/26 ok（綠之後補了一條「長的多位元組引號字串」測試）；`shellcheck .dkbo/hooks/dk-guard` 零輸出
### 其他
- 引用 settings 的相關檔 `01_common`、`14_install`、`25_docs_policy`、`35_test_hygiene`、`24_portability`：71/71 ok。
- 第一次跑完整 `tests/run.sh`：856 條 854 ok。紅的兩條：`23_leader_kind:41`，因為加了 `DK_GUARD_DENY_RE` 而紅（我造成的，已 ESCALATE）；`34_kind_down` #9，base 上也紅（寫死的 2026-11-11 已經過了）。領導 DECISION 之後兩檔照上面改：`tests/run.sh tests/unit/23_leader_kind.bats` 9/9 ok，`tests/run.sh tests/unit/34_kind_down.bats` 40/40 ok。
- 送 DONE 前再跑一次完整 `tests/run.sh`：856 條 855 ok，唯一紅的是 `09_watch` #336「AC5: 呼叫者是 nohup 起的…HUP 仍記 signal 行」。輸出是 `lib/common.sh: trap: unexpected EOF`，不是我的檔，看起來是同波夥伴正在改 dk-watch／common.sh 的中間狀態；`tests/run.sh tests/unit/09_watch.bats` 單跑三次都是 98/98 ok。交 backend-docs 跑最終全套時確認。

## 自我審查
- 對照 AC2 的必放行與必拒絕清單逐條寫進測試；拒絕訊息的格式由 `denies` 斷言開頭、結尾與恰好一行。
- 測試裡沒有 `! cmd`（35 綠）；沒有用 bash 4 語法（24 綠）；shellcheck 零警告。
- 手動試過：`git commit -m "$(cat <<'EOF' … EOF)"`（內文含 `git push`、`rm -rf`、不成對的括號與單引號）放行；`make test 2>&1 | tail`、`ls &>/dev/null && git status` 放行；`sleep 1 & git push` 拒絕；`git checkout HEAD -- a.txt` 拒絕；`git restore --staged --worktree a` 拒絕；`rm -- -rf` 放行；`sudo -E rm -rf x` 拒絕。
- 沒有啟動任何 agent，hook 在本任務內不會生效（領導與員工跑的是主樹的腳本）。

## 疑慮
- 已知缺口（AC2 指明不處理）：`xargs rm`、`find -delete`、`eval`、子殼 `( … )`、`{ …; }`（`(git push)` 的指令字是 `(git`，不會被認出）。背景 `&` 有順手當分隔符處理，`sleep 1 & git push` 會拒絕。
- `git checkout <路徑>`（沒有 `--`）同樣會覆寫工作樹，但跟 `git checkout <分支>` 分不出來，沒擋。
- `rm '$(x)'` 這種單引號裡的 `$(` 也會拒絕（AC1 寫「引號內也算」）。
- （已由審查 I2 修正）原本 `$( … )` 的配對只數括號，我在這裡寫「不會誤擋」是錯的：內文有不成對的 `)`、後面又有奇數個 `"` 時會誤擋，`(` 多於 `)` 時會漏擋。現在配對認引號、heredoc、巢狀與註解。
- 仍不處理（已知缺口）：`xargs rm`、`find -delete`、`eval`、子殼 `( … )`、`{ …; }`、`case` 分支裡的指令（`a) git push;;` 的指令字是 `a)`）。
- `DK_GUARD_DENY_RE` 比對的是該段原文（引號保留、字與字之間正規化成一個空白），不是去引號後的文字；README 的說明（backend-docs）若要寫範例，以 `^npm publish( |$)` 這種錨在指令字開頭的寫法為宜。
- `pnpm run deploy` 不擋（AC1 只列 `pnpm deploy`／`pnpm cp`），需要的專案可以用 `DK_GUARD_DENY_RE`。
- 23、34 已依領導 DECISION 處理（見 process 的 ruling）。

## 審查修正（[BUG] from leader：reviewer-a 的 Important 2、3 與 Minor 3）
### 做了什麼
- I2：`_paren_end` 改用 shell 規則走：認單雙引號、反斜線、巢狀 `$( … )`、反引號與 `#` 註解，`<<`／`<<-`（帶引號或不帶引號的結尾記號）的內文整段跳過。`git commit -m "$(cat <<'EOF' … EOF )"` 內文裡的 `a)`、`don't`、落單的 `"` 不會再讓配對提早結束；`(` 比 `)` 多時也不會吞到字串尾，後面的 `&& git push` 照樣擋。
- I3：`judge_seg` 的前綴多剝 `if then else elif do while until ! nohup`、`time`／`exec`（跳過它們的選項，`exec -a` 多跳一個參數）、`timeout`（跳過 `-s`／`-k`／`--signal`／`--kill-after` 與其他選項，再跳過時長）。
- Minor 3：檔頭的「acceptEdits 模式」改成實際的 `--permission-mode auto`（並指出 `kinds/claude.sh` 的 kind_args），比對說明也補上新剝的前綴。
- 40 號測試加了 3 條：I2 七例（含 reviewer 的兩個誤擋例、`don't`、巢狀引號、兩個「不得吞到字串尾」的拒絕例），I3 十七例（含 `for … do rm -rf`、`timeout -s KILL -k 5 9s git push`，以及三個放行例），Minor 3 一條。
### 紅
`tests/run.sh tests/unit/40_guard.bats`（新測試已加，dk-guard 還沒改）
`not ok 15 審查 I2：…`（`應放行卻 exit 2：git commit -m "$(cat <<'EOF'…`）、`not ok 16 審查 I3：…`（`應拒絕卻 exit 0：for f in a b; do rm -rf $f; done`）、`not ok 26 審查 Minor 3：…`（`refute_grep -q acceptEdits` failed）
### 綠
`tests/run.sh tests/unit/40_guard.bats tests/unit/37_shellcheck.bats` → `1..29`，全部 ok；`shellcheck .dkbo/hooks/dk-guard` 零警告
完整 `tests/run.sh` → `1..861`，861 ok，rc=0
效能：1000 行 heredoc commit 訊息（每行有 `a)`、`don't`、`"`）接 `&& git push`，0.086 秒，正確拒絕
