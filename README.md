# Nhắc Việc — Ứng dụng Nhắc Việc, Báo Hạn, Chuông & Ghi Chú Màn Hình Chính (iOS & Android)

Dự án gồm **2 phương án hoàn chỉnh** trong cùng repository:

1. **`mobile/` — Ứng dụng đa nền tảng React Native / Expo (iOS + Android)** tối ưu giao diện riêng cho từng hệ điều hành:
   - **iOS (Apple HIG)**: Canvas nhóm chuẩn iOS, thanh Tab bán trong suốt, điều hướng mượt với Haptics, hỗ trợ `Time-Sensitive` & Dark Mode chuẩn OLED (`#000000`).
   - **Android (Material You / Material 3)**: Bề mặt tonal Material 3 (`#FEF7FF` / `#141218`), `NavigationBar` có pill trạng thái, nút **FAB** vùng ngón cái thao tác 1 tay, vùng chạm ≥ `48dp`, Edge-to-Edge và Notification Channel báo khẩn cấp riêng.
   - **Ghi chú dính màu thích ứng Dark Mode**: 6 màu ghi chú tối ưu độ tương phản cho cả ban ngày & ban đêm, không chói mắt.
   - **5 âm thanh chuông tích hợp sẵn** (`gentle_chime.wav`, `crystal_bell.wav`, `urgent_pulse.wav`, `morning_marimba.wav`, `classic_alarm.wav`), báo trước hạn (`-15p / -1g / -1n`), lặp lại (`ngày / tuần / tháng`), nút **Hoàn thành / Báo lại (Snooze)** ngay trên thông báo.

2. **Native iOS SwiftUI + WidgetKit + Dynamic Island (`NhacViec/`, `NhacViecWidget/`, `Shared/`, `project.yml`)**:
   - Đầy đủ **3 Widget màn hình chính & màn hình khóa iPhone** (Ghi chú dính màu lật trực tiếp, Nhắc việc tick trực tiếp, Đếm ngược hạn chót) + **Live Activity Dynamic Island**.

---

## Chạy bản đa nền tảng iOS & Android (`mobile/`)

```bash
cd mobile
npm install
npm run typecheck   # Kiểm tra TypeScript
npm test            # Chạy unit tests
npx expo start      # Quét mã QR bằng Expo Go trên iPhone hoặc Android
```

### Build file cài đặt từ xa không cần Mac (EAS Build)
```bash
cd mobile
npx eas-cli login
npx eas-cli build -p android --profile preview   # Xuất file .apk cài thẳng lên Android
npx eas-cli build -p ios --profile preview       # Build iOS từ xa trên cloud Expo
```

---

## Chạy bản Native iOS SwiftUI + WidgetKit (trên macOS)

```bash
brew install xcodegen
xcodegen generate
open NhacViec.xcodeproj
```

Chọn Team ký ứng dụng cho cả target **NhacViec** và **NhacViecWidgetExtension**, sau đó nhấn **Run (`⌘R`)** lên iPhone.
