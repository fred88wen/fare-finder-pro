# TODO

## 要驗證什麼（草稿，待確認；2026-12-24）
- 假設：有人願意為機票比價通知付費訂閱。
- 怎樣算成功：（待你填：例如 30 天內幾位付費訂閱）
- 判讀：（待你填）。開發收費功能前，先過這一關。
- 判讀不過就停，不再加功能；數字與日期不得事後改（出處：claude-config\plans\VibeCoding課程對照改善建議-2026-12-23.md 第三項）。

## 待辦

- [ ] **2027-01-14 前後確認保活排程沒被 GitHub 停用**（2026-12-25 建立；bigwen 提醒 r_7a7319）
  - **背景**：GitHub 對 60 天沒有 commit 的 repo 會自動停掉排程。workflow 每次跑都會呼叫「啟用排程」API 防停，但這招能不能重置計時還沒驗證過。
  - **確認**：`gh run list -R fred88wen/fare-finder-pro -L 5` 最近一筆在 1 天內、`gh workflow list -R fred88wen/fare-finder-pro` 顯示 active。若被停，手動 `gh workflow enable` 並改用其他防停法。

- [x] **2026-11-28 複查 Supabase 沒再被暫停**（2026-11-18 建立；2026-12-25 完成）
  - **結果（2026-12-25 實測）**：Supabase 狀態 ACTIVE_HEALTHY；保活排程 11/17 起全部成功（約 55 筆、0 失敗），11/18 Restore 後沒再被暫停。「即將暫停」警告信只到 12/09（11/24、12/01、12/09 每週一封，都在只讀表的階段）；12/10 改成每 6 小時寫入後，12/16、12/23 兩個週期都沒再收到。**結論：不需要升 Pro。**
  - **背景**：Supabase 11/8–11/10 間第二次被暫停（假帳號登入保活無效）。11/18 已 Restore，新增 `public.keepalive` 表（只開讀取），排程改每天讀它一次；兩個 repo 補上 Telegram 金鑰，失敗會直接通知。
  - **複查**：Supabase 狀態須為 ACTIVE_HEALTHY、`gh run list -R fred88wen/fare-finder-pro` 近 10 天全綠。若仍被暫停，改評估付費方案或換保活方式。
  - **還原**：`drop table public.keepalive;` ＋ 還原 commit 9b3ebc2。

- [ ] **測試把 `node_modules` 移出 OneDrive**（2026-10-05 建立）
  - **背景**：fare-finder-pro 的檔案數約 26,000 個，其中 `node_modules` 約 25,451 個。OneDrive 個人版不遵守 GPO 排除名單（2026-10-05 實測），目前只能靠移出 OneDrive 解決。
  - **目標**：刪除 `node_modules`，改在 `C:\dev-env\fare-finder-pro\` 重建依賴，並讓 Node 找得到它。
  - **步驟**：
    1. 在複本上測試（不動原專案）：`npm install` 到 `C:\dev-env` 的方式，以及用 junction 指向該目錄的方式，二擇一。
    2. 驗證：`npm run build`、本機啟動、`aws` 建置與部署腳本都能正常運作。
    3. 通過後才套用到原專案，刪除 `node_modules` 並重建，再確認 OneDrive 不再同步它。
  - **注意**：junction 放在 OneDrive 內時，OneDrive 處理方式不穩定，可能又把真正檔案同步上去，需要實測確認。
  - **狀態**：❌ 2026-10-25 實測 junction 不可行——OneDrive 會跟著捷徑把目標內容上傳，且 CPU 飆高（見 memory `feedback_onedrive_junction_uploads_target`）。node_modules 維持原位；要根治只能把整個專案搬出 OneDrive、改靠 GitHub 同步（另案評估）。
