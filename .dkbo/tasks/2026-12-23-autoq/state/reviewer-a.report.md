# autoq-reviewer-a 報告（波 1，兼整枝評議）— 第 2 輪複看
結論：**Important 0 條**。I1 與 M1–M4、M6–M8 都修對了，沒發現新回歸。新增 Minor 2 條，其中 N1 要在 merge 前改（一行數字）。
審的是 2026-12-23T21:24 打包的 `waves/1.diff`；套到基準版後與當時的工作樹逐檔相同。之後若因完整測試再改動，要重看。

## 規格合規
- ✅ AC1–AC10：第 1 輪唯一的 ❌（AC7 條件 b）已修正，其餘判定不變（細節見下方第 1 輪紀錄）。
- AC10 的完整測試我沒有跑；修復後的那一次由成員排隊跑，以他們的 `[FIXED]` 為準。
- ✅ 改動仍在所有權內，沒有新檔案、新設定鍵；既有測試沒有放寬。`g1` 改擺 `running`、結案測試拿掉 `.panes`，都是對齊 brief 的名詞定義。

## Important
（無）

第 1 輪的 I1：✅ 已修，`.dkbo/bin/dk-task-new:49-50`。`stopped`、`queued` 都 exit 6、不記 `gate1 approved`；首段提示失敗的情境也有測試。一般寫法的可改範圍（逗號分隔、`<名>:` 前綴、點號、連字號）實測仍放行。

## Minor
第 1 輪各條：
- M1 ✅ 兩份 README 的角色表回到原本那一節，並加了斷言。
- M2 ✅ 改看 `.panes`，與名詞定義一致。M8 ✅ 夾具同步修正，並比對整個資料夾沒被改寫。
- M3 ✅ `queue.run` 改在鎖內讀。
- M4 ✅ 原因改取 dk-leader 的診斷行，看得到提示失敗與 pane 還活著。
- M5 不修，依領導裁定進 BACKLOG。
- M6 ✅ 反引號、引號、大括號、空白、反斜線都停下。
- M7 ✅ 對帳會補建；先記編號再寫 `gate1-held`，不會建成兩條。實測 `drop` 之後不再補建，放棄後正常移出佇列。
- 累積的 `dk-wave-open:31`：維持可留、記 BACKLOG。

本輪新增：
- **N1（merge 前改）** `changes/2026-12-23-autoq.md` 測試行仍是「+59（44_queue 34、43_pending 15…）」；現在是 44_queue 42、43_pending 16、25_docs_autoq 8、10_resume 2，合計 **+68**。測試只驗格式，不會紅。
- N2 `.dkbo/bin/dk-queue:119`：停住的項目被人 `grant` 放行後，佇列狀態仍是 `stopped`，`dk-queue resume` 不會派執行器看著它（實測）；合併後對帳會正確轉成 `merged`。這是人明講同意後才會發生，可以留著，記 BACKLOG。

## 測試
在 scratchpad 的副本跑，沒有動工作樹。
- `tests/run.sh` 帶 43_pending、44_queue、10_resume、25_docs_autoq、05_task_new、13_leader → `1..181`，181 ok、0 not ok、0 skip、exit 0
- `shellcheck -x`（0.12.0）對 dk-queue、dk-pending、dk-task-new → 零警告
- 自寫探測 3 條：停住後 grant 到合併、held 後 drop 與放棄、一般寫法仍放行
- 完整測試沒有跑

### 紅
不適用: reviewer 不寫實作
### 綠
不適用: reviewer 不寫實作

## 疑慮
- 整套仍只在假 herdr 上驗過。

---
# 第 1 輪紀錄（已結）
結論：Important 1 條，Minor 8 條（其中 M1 建議 merge 前一起修）。
差異包套到基準版後與工作樹逐檔比對，25 檔全部相同，審的就是目前的內容。

### 第 1 輪：規格合規
- ✅ AC1 新增與列出：驗證、編號、通知、任意字元都對；資料只經 jq 進出。
- ✅ AC2 回答與授權：整批先驗後寫、同一把鎖；員工 pane 擋下；原話不補字。「已結案」的判法與名詞定義不同，見 M2。
- ✅ AC3 `dk-resume` 一行、0 項不印、唯讀。
- ✅ AC4 排入、查看、移除。員工跑 `list` 不對帳（避免員工改狀態），合理。
- ✅ AC5 執行器：狀態轉換、held／stopped、逾時起算、resume、stop、待決項都對。小洞見 M3、M4、M5。
- ✅ AC6 規劃領導：不帶 `--queue` 的提示不變；規劃 tab 只關一次、非佇列任務不關。
- ❌ AC7 自動過關卡①：條件 (b)「它是佇列任務」沒照名詞定義驗，見 I1。其餘 (a)(c)(d)(e)(f)、exit 6、審查上限、與 `--over-cap` 互斥都對。
- ✅ AC8 文件：要求的句子與答覆對照都在；行數 auto 35／plan 24／run 59／LEADER 30，沒超過。README 版面見 M1。
- ✅ AC9 兩條端到端測試都在，用真的 `dk-pending`，本次重跑通過。
- ✅ AC10 依 backend-docs 報告為 1219/1219、0 skip；我沒有重跑完整測試，只跑相關檔（見「測試」）。
- ✅ 全域約束：改動檔都在所有權內；新增檔與新設定鍵沒有多；`CHANGELOG.md`、`VERSION` 沒動；沒看到 bash 4 語法、`date -d`／`-r`、管線接 `grep -q`；既有測試只改期望值（13→15、skill 清單加 auto），沒有放寬。bash 3.2 只靠讀碼判斷，沒有實機跑。

### 第 1 輪：Important
### I1 停住或還沒開跑的佇列項也會自動過關卡①
`.dkbo/bin/dk-task-new:45-46`

brief 的名詞定義是「短名與某個 `running` 佇列項相同的任務」，程式只看佇列資料夾在不在、有沒有原話，沒看 `state`。實測（暫存副本，其餘五條都成立）：
- `state=stopped` → `--gate1 --auto` exit 0，記下 `gate1-auto`、`gate1 approved`、`finish merge-close`。
- `state=queued`（佇列還沒開它，任務是別人自己建的）→ 同樣 exit 0。

會發生的情境：`dk-leader --queue` 的首段提示 15 秒內沒等到 working 就 exit 1，但 pane 還活著（1 核機器上不難遇到）。執行器把它標成 `stopped`、停下佇列、請人決定；那個規劃領導卻繼續做，自動過關、交棒、最後自動合併。我用假 herdr 讓提示失敗重現了這個 `stopped`，再跑 `--auto`，結果是 exit 0。單項逾時後的規劃領導也一樣。人看到的是「佇列停住、等你決定」，實際上任務正往合併走，而且執行器已退出、沒有人監看。

建議：(b) 加一條「`dk_queue_get "$short" state` 不是 `running` 就 hold，原因寫明目前狀態」。正常流程此時一定是 `running`，不受影響。測試補 `stopped` 與 `queued` 各一條；`44_queue.bats:213` 的 `g1` 要先擺成 `running`。

### 第 1 輪：Minor
累積的 Minor：
- `dk-wave-open:31` 沒錨定行首：可以留，記 BACKLOG。題目或原話要剛好含「 wave-open 2 」才會誤判，且不在本任務所有權內。

本次新增：
- **M1（建議 merge 前修）** `README.md:68`、`README.en.md:68`：「自動佇列」一節插在「角色與 kind」的說明與表格之間，角色表和後面的 kind 說明變成掛在「自動佇列」底下。把整節移到「指令一覽」／「Commands」之前即可。
- M2 `.dkbo/bin/dk-pending:91`：brief 定義「已結案＝沒有 `.panes`」，程式改看 process.md 的結案行。實測一個沒有 `.panes`、也沒有結案行的任務，`grant` 會寫進它的 process.md。主樹現有任務沒有一個會踩到（唯一不符的 `2026-09-19-briefrev` 沒有 process.md，會被當成已結案），所以列 Minor；補上 `[ ! -f "$1/.panes" ] ||` 就符合定義。
- M3 `.dkbo/bin/dk-queue:182`：執行器在鎖外讀 `queue.run`，而 `start`／`resume` 在執行器跑著時會先清空再寫（:270、:287）。剛好讀到空檔會讓執行器 rc 1 退出（實測把檔清空可重現），但指令已回「執行器已在跑」。空窗很短、`resume` 救得回來；把這行移到 `lock` 之後即可。
- M4 `.dkbo/bin/dk-queue:152`：原因取輸出的最後一行，提示逾時的時候那一行是 `leader-login wB:p101`，人在待決清單看到「開不起規劃領導：leader-login wB:p101」，看不出是逾時、也看不出 pane 還活著。
- M5 `.dkbo/bin/dk-queue:104-106`：停住的項目後來自己合併，原本那條待決項還留在清單上問「同意合併的話請講明」（實測）。回答它不會造成損害，只是多問一題。
- M6 `.dkbo/bin/dk-task-new:29-34`：可改欄用反引號包住完整路徑（`` `.dkbo/PROTOCOL.md` ``）時比不到 `DK_GATE1_HOLD`，會放行（實測）。之後結波的所有權閘認不得這個寫法，所以不會直接溜過去；把反引號列入「判不了」較穩。
- M7 `.dkbo/bin/dk-task-new:73-74`：關卡①停下時若待決項沒建成，只印 stderr；`held` 不像 `stopped` 會在對帳時補建（`dk-queue:116-117`），人可能不知道有一項在等。
- M8 `tests/unit/43_pending.bats`「任務已結案…」那條：夾具留著 `.panes` 卻寫結案行，跟名詞定義相反；改 M2 時一起調整。

### 第 1 輪：測試
都在 scratchpad 的副本跑，沒有動工作樹。
- `tests/run.sh tests/unit/43_pending.bats tests/unit/44_queue.bats tests/unit/10_resume.bats` → `1..70`，70 ok、0 not ok、0 skip、exit 0
- `shellcheck -x`（0.12.0）對 7 支改動的腳本 → 零警告
- 自寫探測 8 條，涵蓋 I1、M2–M6；M1、M7、M8 是讀碼判斷
- 完整測試沒有重跑

#### 紅
不適用: reviewer 不寫實作
#### 綠
不適用: reviewer 不寫實作

### 第 1 輪：疑慮
- 整套只在假 herdr 上驗過，提示逾時、tab 延遲關閉這類時序要等第一次實跑才知道。
