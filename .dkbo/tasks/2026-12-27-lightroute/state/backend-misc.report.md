# lightroute-backend-misc 報告（波 1）
## 做了什麼
- AC12：`backend`、`frontend` 的 M 改 `opus/low`，`roles/README.md` 同步；init、add-role 篇寫明 dev 角色的建議值。`kinds/claude.sh` 沒動。
- AC13：PROTOCOL、run、plan 篇、三個角色檔寫明「續用原本那位」「員工只跑相關測試檔」「整枝評議裁定後、合併前領導跑一次整套」；切片預設文字（`lib/brief.sh`）與 `templates/brief.md` 改成同一個意思。
- AC14：`tests/run.sh --parallel [N]`。沒跑完時 stdout 另印 `Bail out!`，`dk-known-red` 才不會把殘缺的結果當成跑完。
- AC15：`CLOUD.md` 預設子代理、兩個原因、範本多一行、驗證到哪裡。
- AC16：`dk-task-close` 寫自由文字的五處 `awk -v` 都改走 `ENVIRON`。剩下的 `awk -v row=` 是單行的 repo 名與 sha，不用改。
- AC17：README 三份、PROJECT.md、`changes/2026-12-27-lightroute.md`。
## 測試
### 紅
```
tests/run.sh tests/unit/12_task_close.bats -f '時間表多行'
not ok 2 mawk（反斜線被解讀）／not ok 3 original-awk（newline in string，結案中斷）／not ok 4 busybox awk
tests/run.sh tests/unit/54_shard.bats -f 'parallel'
not ok 1–5（5 條全紅）
tests/run.sh tests/unit/25_docs_lightroute.bats
not ok 1–6（6 條全紅）
```
### 綠
```
tests/run.sh tests/unit/12_task_close.bats      127 條無紅（gawk 那條 skip）
tests/run.sh tests/unit/54_shard.bats           18/18
tests/run.sh tests/unit/25_docs_lightroute.bats 6/6
tests/run.sh tests/unit/<檔>，逐檔跑：25_docs_* 全部、04、10、15、18、24、41、42 無紅
07_spawn：整檔 72 條紅 1 條（--model 那條的舊期望值），改好後只重跑 -f 'model|effort' 13 條全綠，沒有再跑整檔
shellcheck -x tests/run.sh .dkbo/bin/dk-task-close .dkbo/lib/brief.sh   零警告
```
## 自我審查
- 改了輸入的既有測試（M 檔已是 opus/low，照舊的輸入會測不出「有換」）：`07_spawn` 三條（`--model opus`→`sonnet` 兩條、`--effort low`→`high` 一條）、`25_docs_tierstats` 一條（frontend-cart 換成 `sonnet/high`，才會跟 backend 分成兩列）。檢查沒有減少。
- `25_docs_policy` 一條原本斷言「完整測試只在送 DONE 前跑一次」，跟 AC13 相反，改成斷言新規則。
- `--parallel` 另在暫存副本用真的 bats-core 跑 4 檔 49 條（含一條故意紅）：exit 1、編號連續、清單正確。沒有用它跑過真的整套。
## 疑慮
- gawk 沒實測：容器沒裝，那條 skip。macOS 內建 awk 也沒實測，用同源的 original-awk 代替。
- 雲端「先提交再開新 session」還不夠：定義檔在 `.gitignore`，要靠 setup script 在 session 啟動前跑 `install.sh`。`CLOUD.md` 照這樣寫；交代範本也多一句「找不到 dkbo-worker 就停下來說」，這會讓執行 session 多一個停下的時機，請領導確認。

## 第二輪（light、subs 交件後核對）
- 指令名、旗標、檔名對照實作都相符。補了四個行為細節：不是 claude 的 kind 預設用 S 檔、`--files` 太寬也擋、腳本自己乾淨接主分支的 commit 不用重審、超時提醒平常不含 `dk-process`。
- `CLOUD.md` 換成實測結果（內容照領導給的，我沒有自己重測）；升級說明加「重跑 install.sh 後開新 session」。
- 測試數重數：仍是 +73，八檔的數字都沒變。
- 測試（`LC_ALL=C.UTF-8`，逐檔 `tests/run.sh tests/unit/<檔>.bats`）全綠：25_docs_lightroute 6、25_docs_cloudchief 11、25_docs_subworker 21、25_docs_lanes 12（1 條 skip）、25_docs_policy 28、37_shellcheck 8（沒有 skip）、04_docs 10、42_changelog_release 24。

## 第三輪（reviewer-a 退回）
- Minor 2（README 那句）：「雜務沒有審查」改成「雜務不自動合併」，並註明輕量雜務碰到 `DK_RISK_PATHS` 時帶 `--allow-risk` 也不放行。根因：加輕量路線時只改了該段開頭，沒回頭查同段的舊句子。
- Minor 4：過時註解改掉。根因：第二輪更新 `CLOUD.md` 時沒一起改測試註解；斷言本身沒變。
- `changes/` 多一條 `fix(chore)`：多 repo 收尾只認 `settings.env` 的 `DK_TEST_CMD_<名>`。看過 `lib/common.sh` 的修法，說法一致；那個修正我沒有自己測。
- 測試數照指示沒改（仍寫 +73），等領導叫我重數。
- 測試：25_docs_* 16 檔、04_docs、42_changelog_release 全綠。這輪沒改腳本；我先前改的三支重跑 `shellcheck -x` 零警告。

## 第四輪（重數測試）
- `changes/` 測試數 +73 → +88：61_light 32 → 42、62_subagents_gap 19 → 24，其他檔沒變。拿起點 d918d56 逐檔比 `@test` 條數。
- 根因：審查退回後 light、subs 又加了測試，+73 是在那之前數的。
- `CLOUD.md` 範本那句停下條件，領導已裁定保留。
- 測試：25_docs_lightroute 6/6、42_changelog_release 24/24。
