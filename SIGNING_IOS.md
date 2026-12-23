# Hướng dẫn Ký & Cài `NhacViec-iOS-Unsigned.ipa` lên iPhone (Apple ID miễn phí)

File **`NhacViec-iOS-Unsigned.ipa`** được đóng gói tự động bằng Xcode trên macOS (GitHub Actions) gồm đầy đủ app **Nhắc Việc**, **Widget màn hình chính** (`NhacViecWidgetExtension.appex`), **Dynamic Island** và **5 file chuông `.wav`**.

---

## Cách 1: Ký & cài bằng Sideloadly (Windows hoặc macOS — Nhanh nhất, không cần Mac)

1. Tải file **`NhacViec-iOS-Unsigned-IPA.zip`** từ tab **Actions → Package iOS IPA (Nhắc Việc) → Artifacts** trên GitHub, rồi giải nén lấy file `NhacViec-iOS-Unsigned.ipa`.
2. Tải & cài **Sideloadly** tại `https://sideloadly.io` (trên Windows cần cài thêm iTunes & iCloud bản web từ Apple, không dùng bản Microsoft Store).
3. Cắm iPhone vào máy tính bằng cáp USB (chọn **Tin cậy / Trust** trên iPhone).
4. Mở **Sideloadly**:
   - Kéo thả file `NhacViec-iOS-Unsigned.ipa` vào ô **IPA**.
   - Nhập **Apple ID** cá nhân của bạn (tài khoản iCloud miễn phí đều dùng được).
   - Mở **Advanced Options**: giữ mặc định (Sideloadly tự ký lại cả App + Widget Extension và loại bỏ entitlement chỉ dành cho tài khoản trả phí).
   - Nhấn **Start** → nhập mật khẩu Apple ID & mã 2FA (nếu có).
5. Trên iPhone, vào **Cài đặt (Settings) → Cài đặt chung (General) → Quản lý VPN & Thiết bị (VPN & Device Management)** → chạm vào Apple ID của bạn → bấm **Tin cậy (Trust)**.
6. Nếu iOS yêu cầu bật Chế độ nhà phát triển: vào **Cài đặt → Quyền riêng tư & Bảo mật → Chế độ nhà phát triển (Developer Mode)** → bật lên và khởi động lại iPhone.

> **Lưu ý với Apple ID miễn phí**: Chứng chỉ ký cá nhân có hiệu lực **7 ngày**. Sideloadly hỗ trợ tự động gia hạn qua Wi-Fi (bật **Wi-Fi Refresh** trong Sideloadly) mà không mất dữ liệu ghi chú/nhắc việc.

---

## Cách 2: Ký & cài bằng AltStore / SideStore (Tự gia hạn trên iPhone & giữ đồng bộ App Group tốt cho Widget)

1. Cài **AltStore** (`https://altstore.io`) hoặc **SideStore** (`https://sidestore.io`) lên iPhone.
2. Tải file `NhacViec-iOS-Unsigned.ipa` trực tiếp về ứng dụng **Tệp (Files)** trên iPhone.
3. Mở **AltStore / SideStore → My Apps → nút `+`** → chọn `NhacViec-iOS-Unsigned.ipa`.
4. Khi được hỏi về **App Extensions (Widget)**: chọn **Keep App Extensions** để giữ cả Widget màn hình chính & Dynamic Island!

---

## Cách 3: Tự động ký `.ipa` trực tiếp trên GitHub Actions (khi có Apple Developer \$99/năm)

Nếu sau này bạn có tài khoản Apple Developer trả phí, chỉ cần vào **GitHub Repo → Settings → Secrets and variables → Actions** và thêm 5 secret:
- `IOS_P12_BASE64`: File chứng chỉ Distribution `.p12` đã mã hóa base64
- `IOS_P12_PASSWORD`: Mật khẩu file `.p12`
- `IOS_APP_PROFILE_BASE64`: File Provisioning Profile Ad-Hoc của `com.tiendunghp.nhacviec` (base64)
- `IOS_WIDGET_PROFILE_BASE64`: File Provisioning Profile Ad-Hoc của `com.tiendunghp.nhacviec.widgets` (base64)
- `IOS_TEAM_ID`: Mã Team ID 10 ký tự trong Apple Developer Portal

Khi chạy lại workflow `Package iOS IPA`, GitHub Actions sẽ tự xuất thêm artifact **`NhacViec-iOS-Signed-IPA`** đã ký sẵn!
