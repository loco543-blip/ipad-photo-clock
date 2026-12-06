# 時光相框 (PhotoClockFrame) — iPad 4 (iOS 10.3.3 越獄版)

專為 **iPad 4（32 位元 armv7 / iOS 10.3.3 越獄）** 打造的原生 Objective-C 電子相框與時鐘 App。  
直接透過系統 `Photos.framework` 讀取 iPad 內建相簿，支援指定相簿、多種切換動畫、防螢幕休眠與高度自訂的時鐘顯示。

## 功能特色

- **直接讀取 iPad 系統相簿**：支援「所有照片」、智慧型相簿（喜好項目、最近新增、自拍、截圖）以及所有自建相簿。
- **定時自動輪播與切換動畫**：
  - 間隔時間可選：5 秒、10 秒、15 秒、30 秒、1 分鐘、3 分鐘、5 分鐘、10 分鐘
  - 動畫效果：淡入淡出、柔焦縮放淡入、滑動切換、立即切換
  - 支援隨機順序或依時間順序播放
- **照片顯示模式**：
  - 完整顯示（模糊背景）— 直式/橫式照片自動搭配毛玻璃背景，不裁切畫面
  - 填滿螢幕（裁切）
  - 完整顯示（黑色留邊）
- **自訂時鐘與日期**：
  - 5 種位置（左下、右下、左上、右上、畫面中央）
  - 5 種字體風格（極細現代、等寬數字、粗體醒目、Georgia 襯線、Avenir 幾何）與 3 種字體大小
  - 支援 24/12 小時制、秒數顯示、中文日期與星期、半透明底框
- **專為電子相框設計的操作體驗**：
  - 螢幕恆亮（自動關閉系統鎖定休眠）
  - 支援橫直向四方向旋轉
  - 輕點畫面喚出／隱藏控制列（上一張、暫停／繼續、下一張、設定），6 秒無操作自動隱藏
  - 左右滑動手勢快速切換照片

---

## 編譯方式（產生 `.deb` 與 `.ipa`）

因為 iPad 4 是 **32 位元 (`armv7`)**，現代新版 Xcode 已移除 32 位元支援，因此本專案使用 **Theos + iOS 10.3 SDK** 編譯。

### 方法一：使用 GitHub Actions 雲端自動編譯（最簡單，Windows 免裝環境）

1. 在 GitHub 建立一個新的 Repository（公開或私人皆可）。
2. 將 `ipad-photo-clock` 資料夾內的檔案推送到該 Repository。
3. 進入 GitHub 專案的 **Actions** 分頁，等待 `Build iPad 4 (iOS 10.3.3 armv7) App` 執行完成（或點 **Run workflow** 手動觸發）。
4. 在結果頁面的 **Artifacts** 下載 `PhotoClockFrame-iOS10-armv7`，解壓縮即可取得：
   - `com.samcheng.photoclockframe_1.0.0_iphoneos-arm.deb`（推薦，越獄機永久安裝）
   - `PhotoClockFrame.ipa`

### 方法二：在本機 Windows WSL2 (Ubuntu) 使用 Theos 編譯

在 WSL2 Ubuntu 終端機中執行：

```bash
# 1. 安裝相依套件與 Theos
sudo apt-get update
sudo apt-get install -y build-essential fakeroot git perl unzip zip curl xz-utils
git clone --recursive https://github.com/theos/theos.git ~/theos
export THEOS=~/theos

# 2. 安裝 Linux iOS Clang 工具鏈
mkdir -p $THEOS/toolchain/linux/iphone
curl -sL https://github.com/sbingner/llvm-project/releases/download/v10.0.0-1/linux-ios-arm64e-clang-toolchain.tar.lzma \
  | tar --lzma -xf - -C $THEOS/toolchain/linux/iphone --strip-components=1

# 3. 下載 iOS 10.3 SDK（含 32 位元 armv7 支援）
mkdir -p $THEOS/sdks
curl -sL https://github.com/theos/sdks/archive/refs/heads/master.zip -o /tmp/sdks.zip
unzip -q /tmp/sdks.zip "sdks-master/iPhoneOS10.3.sdk/*" -d /tmp/
mv /tmp/sdks-master/iPhoneOS10.3.sdk $THEOS/sdks/

# 4. 進入專案目錄編譯 .deb 與 .ipa
cd /mnt/c/Users/samcheng0131/ai_repo/ipad-photo-clock
make package
make ipa
```

編譯完成後檔案會輸出在 `packages/` 資料夾中。

---

## 安裝到越獄的 iPad 4 (iOS 10.3.3)

### 方式 A：安裝 `.deb`（推薦，無 7 天簽名限制）

1. 將 `.deb` 傳送到 iPad（可用 Filza WebDAV、AirDrop、3uTools 或 `scp`）。
2. 在 iPad 上用 **Filza** 點擊 `.deb` 檔案 → 右上角點「安裝」，安裝腳本會自動執行 `uicache`。
3. 或透過 SSH 連線到 iPad 執行：
   ```bash
   dpkg -i com.samcheng.photoclockframe_1.0.0_iphoneos-arm.deb
   uicache
   ```
4. 回到主畫面即可看到「**時光相框**」圖示。首次開啟時請點選「**好**」以允許存取照片權限。

### 方式 B：安裝 `.ipa`

1. 確認 iPad 已透過 Cydia 安裝 **AppSync Unified**。
2. 將 `PhotoClockFrame.ipa` 傳送到 iPad，用 Filza 直接安裝，或使用電腦端 Sideloadly / 3uTools 安裝。
