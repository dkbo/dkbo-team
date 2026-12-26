# cloudchief-backend 報告（波 1）
## 做了什麼
- `.dkbo/lib/brief.sh`：新增 `dk_brief_test_gate`。brief 有非空白的 `## 測試閘` 段就逐字輸出；沒有就印生效的 `DK_TEST_CMD`（多 repo 逐 repo 一行，不退回主 repo）；本機覆寫註明來自 `settings.local.env`；空字串寫明沒有測試指令、要自己跑。
- `.dkbo/bin/dk-wave-open`、`.dkbo/templates/brief-member.md`：切片在「同波成員」前多一段「## 測試閘」。輸出、退出碼、process 行沒動。
- `.dkbo/templates/brief.md`：標頭加一行提示（不在任何 `## ` 段內，不會進切片，新任務也不會帶出測試閘段）。
- `.dkbo/README.md` 兩處各一句（含 `CLOUD.md` 連結，放在「每台主機自己的設定」節尾）；`BACKLOG.md` 刪掉那一列、另加一列截斷問題；新增 `changes/2026-12-26-cloudchief.md`。
- `tests/unit/18_wave_open.bats`：+9 條，既有 17 條未改。`lib/repos.sh` 不需要改。

## 測試
- `tests/run.sh tests/unit/18_wave_open.bats`：26/26。
- `15_brief_lib`、`16_brief_check`、`49_multirepo_close` 單獨跑：都 exit 0、全過（依序 18、68、33 條）。
- 測試閘 `tests/run.sh --version && ls tests/unit/{04,18,24,29,33,35,52,55}_*.bats tests/unit/25_docs_*.bats | LC_ALL=C.UTF-8 xargs -P4 -I{} tests/run.sh {}`：exit 0，227 ok、0 not ok（當時工作樹含 backend-docs 的檔）。
- `shellcheck -x .dkbo/bin/dk-wave-open .dkbo/lib/brief.sh`：exit 0、零警告。
- 第一次跑 `tests/run.sh` 時它照慣例把 bats-core clone 進 `tests/lib/`（不在版控）。

返工（review 3 項，文字修正）之後重跑：
- `15_brief_lib`、`16_brief_check`、`18_wave_open`、`49_multirepo_close`：都 exit 0（18、68、26、33 條）。
- 測試閘同上一條指令：exit 0，230 ok、0 not ok（含 backend-docs 返工後的檔）。

### 紅
指令：`tests/run.sh tests/unit/18_wave_open.bats`（只加了測試、還沒改實作）
輸出：`exit 1`；1–17 `ok`，18–26 全部 `not ok`，例如 `not ok 18 gate AC1: brief 的測試閘段逐字進每位成員的切片（兩種標題）`、`not ok 26 gate AC6: brief 範本講得出測試閘段怎麼用，但預設不帶出一段`返工重現（repro.sh：grep 三處文字）：改之前 `NG 1 多 repo 不準的句子 2 處`、`NG 2 CLOUD.md 那行不在節尾`、`NG 3 BACKLOG 沒有那一列`

### 綠
指令：`tests/run.sh tests/unit/18_wave_open.bats`
輸出：`1..26`，`ok 1` 到 `ok 26`，沒有 `not ok`
返工重現同一支 repro.sh：改之後 `ok 1`、`ok 2`、`ok 3`；`grep -c 測試閘段 .dkbo/tasks/BACKLOG.md` 為 0

## 自我審查
- AC1–AC6 各有對應測試；AC1 的內文含反引號、`&`、`\|`，bash 5.2 下 `dk_render` 沒有把 `&` 換掉。bash 3.2 沒有實機跑過。
- `TEST_GATE` 放在 `dk_render` 最後一個鍵，段裡的 `{{…}}` 字樣不會被再換掉。
- changes 測試行的 `25_docs_cloudchief` 條數取自 backend-docs 的 state 檔並核對過 `@test` 數。
- 返工根因：句子只照單 repo 寫，漏了多 repo 的 `DK_TEST_CMD_<名>`；`CLOUD.md` 那行插錯位置；截斷問題只寫在 report、沒進 BACKLOG。
- changes 測試行改成 +19（backend-docs 返工後 `25_docs_cloudchief` 10 條）。

## 疑慮
- 測試閘段裡若有行首是 `## ` 的內容（例如 code block 裡的註解），會從那行被截掉。這是 `dk_brief_section` 既有行為，沒改。
- 「來自 settings.local.env」只在本機值與專案值不同時標。另外若父行程已 export 本機的 `DK_TEST_CMD_<名>`、而 `settings.env` 沒寫那個鍵，值照樣對、註記會漏（`lib/common.sh` 只讀，讀碼推論、未實測）。
- brief 有測試閘段時照抄，不檢查是否與 `DK_TEST_CMD` 一致，靠範本提示提醒領導。
- 領導跑的是主樹腳本，切片的新段要等合併後的下一個任務才生效。
