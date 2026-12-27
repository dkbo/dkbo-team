# backend-docs 報告（波 2）
## 做了什麼
- `.dkbo/README.md` 新增「員工怎麼派：多窗格或子代理」：怎麼設、什麼情況選哪個、差異表、限制、需求 5 的四個問題（逐題附官方連結或標實測）。疑難排解加「沒有綁定任務」一列。
- `run/SKILL.md` 新增「子代理模式」7 步：交棒、派工三步、收件、傳話、qa 同波續做、卡住、換 session。第 0 步註明子代理任務不看那一條。
- README 中英各加一張短比較表與選法，細節指到 `.dkbo/README.md`；`settings.env` 鍵清單與 `dk-msg` 一列也補上。
- plan（`--staff`、`--kinds claude`、審查員怎麼開）、init（第 2f 步問 `DK_STAFF`）、LEADER、PROTOCOL（`--as`、派工單優先）、CLOUD（雲端用子代理模式、不要 export HERDR 變數）。
- `changes/2026-12-27-staff.md`、`tests/unit/25_docs_staff.bats`（8 條）。
## 測試
### 紅
指令：tests/run.sh tests/unit/25_docs_staff.bats（先寫測試、還沒改文件）
輸出：8 條裡 7 條紅，例 not ok 1 … 缺 DK_STAFF；第 7 條只驗腳本收那些旗標，本來就綠
### 綠
指令：tests/run.sh tests/unit/25_docs_staff.bats
輸出：1..8，全部 ok
### 其他
- 全綠：其餘 14 個 25_docs_*（policy 並行時逾時，單獨重跑 28 條全過）、04 10 14 21 24 31 37 42 53 58。
- 沒跑完：16_brief_check 並行時逾時，只看到 6 條 ok；它不讀文件，沒重跑。23、35 在第一輪跟別的檔一起跑，當時唯一的紅是 21，已修好。整套沒跑。
- 文件裡的官方連結錨點，都比對過文件副本的標題。
## 自我審查
- 21_version 只准 README 出現特定的 Claude Code 版號，所以「2.1.292 以上」寫在 run 篇，`.dkbo/README.md` 指過去，沒改既有斷言。
- 04 限制 run 篇 60 行：把空行拿掉騰出位置，現在剛好 60 行，內容沒刪。
- 新增內容查過，沒有 email、session 連結、環境編號、家目錄路徑。
## 疑慮
- 「四個問題」裡，權限那題、壓縮後再續傳、互動模式的 `/clear` 沒實測，文件已標明。
- run 篇已到行數上限，下次要加內容得先精簡或調上限。
- 沒改：別的 `dk-*` 在 `HERDR_ENV=1` 但沒有 herdr 指令時，`dk_herdr_check`（`lib/common.sh`）仍會一字不印就退出，同一個根因。那個檔不在我的所有權。
## 追加：沒有 herdr 也能裝、seed 設定
### 做了什麼
- `install.sh`：沒有 herdr 指令時看目標專案 `settings.env` 的 `DK_STAFF`（不吃環境變數；檔案不在或有語法錯誤當沒設）。`subagent` 照裝、stderr 一行說明；其他 exit 1 並印原因與出路。herdr 在就照舊驗版本。
- 以前一字不印的根因：`dk_herdr_check` 取版本那行因 pipefail 直接退出。
- seed 設定補 `DK_STAFF="herdr"`；README 中英、`.dkbo/README.md`、init、changes 改成新行為與第一次安裝步驟。
- 照 qa 報告更新「實測／未驗證」的標示，並在 run 篇補「整枝評議後先收審查員才能結案」。
### 紅
指令：tests/run.sh -f 'staff:' tests/unit/14_install.bats
輸出：4 條裡 3 條紅，例 not ok 1 … 沒有 herdr 而 DK_STAFF 是 subagent 就照裝；太舊那條本來就擋，原本就綠
### 綠
指令：tests/run.sh tests/unit/14_install.bats
輸出：1..29，全部 ok
另跑 04 21 23 24 25_docs_staff 25_docs_policy 25_docs_cloudchief 35 37 42 46 48 全綠，shellcheck 過。50_boss 逾時沒跑完，跑到的 41 條都 ok。整套沒跑。
## 波 2 審查退回的修正
### 做了什麼
- Important 1：plan 第 10 行、LEADER「流程級別」、brain 的分流都補上：不在 herdr 裡派不了雜務，小的改開子代理任務，級別填 `中`。根因：限制只寫在 `.dkbo/README.md`，領導照做的三篇沒有出路。
- Minor 1、4、5、6、9 已改：重派照 `dk-resume` 印的整串貼；接回 session 先試 SendMessage；`-p` 連結錨點；審查中換 session 時 `--auto` 會退回；英文指令一覽的用詞。
- 沒動：Minor 2（`herdr --version` 失敗仍無聲，跟 `lib/common.sh` 同根因，記 BACKLOG）、3、7、8、10。
### 紅
指令：tests/run.sh tests/unit/25_docs_staff.bats
輸出：not ok 7 staff review: 不在 herdr 裡派不了雜務… 缺 不在 herdr 裡
### 綠
指令：tests/run.sh tests/unit/25_docs_staff.bats
輸出：1..9，全部 ok
另跑其餘 25_docs_* 與 04 21 24 31 42，全綠。整套沒跑。
