# boss-backend-seat 報告（波 1）
## 做了什麼
- `.dkbo/lib/boss-seat.sh`（新）：契約四支 `boss_home`、`boss_seat_start`、`boss_seat_alive`、`boss_wake`，另附 `boss_env <鍵> <預設>`（讀 `boss.env`，只當資料解析，`dk-boss` 讀 `BOSS_MAX` 可直接用）。
- `boss_seat_start` 退出碼：0 成功；1 執行失敗；2 前置不過（不在 herdr、沒有 claude、ws 不存在、不是 dkbo 路徑）。stdout 只有 pane id；claude 已開、只差首段提示時回 1 但 pane id 照印。`dk-boss` 在 `set -e` 下請用 `|| rc=$?` 接。
- 座位紀錄在 `.boss/state/`：`seat.tab`、`seat.pane`、`seat.root`、`seat.pending`、`seat.lock`；hook 的提醒記號在 `.boss/state/session-hook/`。`state/source` 我不讀不寫，用哪份 dkbo 由呼叫者傳入。
- 第一次開：新資料夾會跳 claude 的信任確認，`agent start` 可能因此失敗。這時回 1、印出要去哪個 pane 按；按過再跑一次 `dk-boss start` 就接回同一個 session、註冊名字、補送首段提示。
- 換了一份 dkbo：舊 pane 的 `DK_ROOT` 改不了，所以開新 tab（舊 tab 不關）。shell 不在 `.boss/` 時同樣開新 tab。
- `boss_wake` 一次最多等 30 秒（`BOSS_WAKE_MS` 可調），不重試，免得排程器被卡住；沒送到由排程器下一輪再試。
- `hooks/dk-session` 認得 BOSS：補身分、boss 篇、notes 尾端 3000 字元、`dk-boss status`；太長時截看板中間，因為跨產品那段在最後。不送「接著做」。長度門檻固定 150000。
- `install.sh` 的 skill 清單加 `boss`；`14_install` 與 `37_shellcheck` 的斷言跟著加。
- 審查 Important 3：重用舊 pane 前查它 shell 的環境變數，確定沒有 `DK_BOSS=1` 就開新 tab，查不到照舊重用。claude 活著但 pane 沒有時仍回 0，另在 stderr 提醒關掉那個 tab 再跑 `dk-boss start`。根因：`boss__reusable` 只比對紀錄檔、tab、pane 與 cwd，沒確認 `tab create` 帶的環境變數還在。
## 測試
實作前後各跑 `tests/run.sh tests/unit/51_boss_seat.bats`、`47_session_hook.bats`、`14_install.bats`。交件前在共用 worktree 跑一次 `tests/run.sh`：rc 0，1591 條全 ok、沒有 skip（含 shellcheck 與當時夥伴未 commit 的檔，他們之後的改動不在內）。
### 紅
$ tests/run.sh tests/unit/51_boss_seat.bats（14 條中 12 條 not ok；第 10、14 條在沒有實作時就會過，不算取紅）
not ok 1 boss_home：建家與預設檔，再跑一次不覆蓋
not ok 3 AC1: 開 tab（label BOSS、cwd 在 .boss/、帶 DK_BOSS 與 DK_WS）、起 claude、送首段提示，stdout 只有 pane id
$ tests/run.sh tests/unit/47_session_hook.bats（新的 5 條全 not ok）
not ok 23 boss AC2: clear、resume、compact 補身分、boss 篇、notes 與 status；不自動送接著做
not ok 27 boss AC2: 長度門檻固定 150000（不看 settings），訊息叫它記進 notes
$ tests/run.sh tests/unit/14_install.bats
not ok 2 install.sh links all seven skills into both skill dirs（missing symlink .claude/skills/dkbo-boss）
$ tests/run.sh tests/unit/51_boss_seat.bats（Important 3，修之前：新的 4 條全 not ok）
not ok 15 Important 3: 舊 pane 的 shell 沒有 DK_BOSS=1 → 不重用，開新 tab
not ok 18 Important 3: claude 活著但 pane 沒有 DK_BOSS → 照舊 0、印 pane，stderr 提醒關 tab 重開；有的話不提醒
### 綠
$ tests/run.sh tests/unit/51_boss_seat.bats
ok 1 … ok 14（14/14）
$ tests/run.sh tests/unit/47_session_hook.bats
ok 1 … ok 27（27/27，既有 22 條沒有改）
$ tests/run.sh tests/unit/14_install.bats
ok 1 … ok 15（15/15）
$ tests/run.sh tests/unit/51_boss_seat.bats（Important 3 修好後）
ok 1 … ok 18（18/18）；37_shellcheck 8/8、50_boss 50/50。照 fix-1.md 沒有重跑完整測試
## 自我審查
- 任務領導那條路：hook 只在 `DK_BOSS=1` 且 session 屬於 `.boss/` 時分岔，既有測試原封不動全過。
- 與 AC2 字面的差異：cwd 不是 `.boss/`、但 `CLAUDE_PROJECT_DIR`（session 起始資料夾）是，也算 BOSS。對話中途 `cd` 之後 hook 的 cwd 會變，只看 cwd 會漏補。
- `--add-dir` 只給 BOSS 用的那份 `.dkbo`，不給整個專案。
- 名字 `boss` 若在別的 ws 的 session 上，不會誤認、也不會往它送。
## 疑慮
- 沒有在真 herdr 上起過 BOSS，只唯讀核對了 `agent get`、`pane get` 的欄位與錯誤形狀。第一次實跑先看：信任確認與 RC 確認按過後再跑一次 `dk-boss start` 能否接回；`/clear` 後有沒有補上進度。
- 「停在確認畫面時不會打字進去」靠 herdr 把信任畫面判成 blocked：herdr 0.9.5 執行檔內有對應的比對字串，沒有實測。
- herdr 重啟後自己還原的 claude 可能沒帶 `--settings`，會被當成在跑，但清對話不會補進度；要關掉那個 tab 再 `dk-boss start`（`start` 會提醒）。還原後 pane id 不變、環境變數遺失是依本倉既有記載，沒有真的重啟 herdr 驗過。
