# U-PIGG – app kiểm tra trang web lừa đảo

Dán một địa chỉ web vào app. Máy chủ U-PIG mở trang đó, đọc nội dung, chụp ảnh rồi cho biết trang có dấu hiệu lừa đảo không, vì sao và có thể liên quan tới thương hiệu nào. Điện thoại của bạn không phải mở trang đó.

App viết bằng Flutter, chạy trên Android, Windows và trình duyệt. App không tự chấm điểm, nên phải có máy chủ [BEPBL6](https://github.com/SongHao-afk/BEPBL6) đang chạy.

- [Chạy app lần đầu](#chạy-app-lần-đầu)
- [Cách sử dụng](#cách-sử-dụng)
- [Đọc kết quả](#đọc-kết-quả)
- [Khi gặp lỗi](#khi-gặp-lỗi)
- [Tạo file APK](#tạo-file-apk)
- [Dành cho người phát triển](#dành-cho-người-phát-triển)

## Chạy app lần đầu

Cần có Flutter 3.35 trở lên (Dart 3.9). Điện thoại cần Android 7.0 trở lên và đã bật gỡ lỗi USB.

### 1. Chạy máy chủ

Cài máy chủ theo README của BEPBL6. Trong `.env` của máy chủ, đặt `API_KEY` là một chuỗi ngẫu nhiên do bạn tự chọn, rồi chạy:

```powershell
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --workers 1
```

Phải có `--host 0.0.0.0` thì điện thoại mới gọi được vào máy tính.

### 2. Cấu hình app

```powershell
git clone https://github.com/SongHao-afk/UIPBL6.git
cd UIPBL6
Copy-Item .env.example .env
```

Mở `.env` và sửa ba dòng này. Thiếu file `.env` thì app không build được.

| Biến | Ý nghĩa |
| --- | --- |
| `APP_API_BASE_URL` | Địa chỉ máy chủ kèm cổng, không thêm đường dẫn phía sau |
| `APP_API_KEY` | Giống hệt `API_KEY` trong `.env` của máy chủ |
| `APP_ALLOW_HTTP` | `true` khi máy chủ dùng `http://`, `false` khi dùng `https://` |

Chọn `APP_API_BASE_URL` theo nơi chạy app:

| Chạy app trên | Địa chỉ |
| --- | --- |
| Điện thoại thật | `http://<IPv4 của máy tính>:8000`, lấy IPv4 bằng lệnh `ipconfig` |
| Máy ảo Android | `http://10.0.2.2:8000` |
| Windows hoặc Chrome trên cùng máy tính | `http://127.0.0.1:8000` |

Điện thoại và máy tính phải chung một mạng. IP của máy tính thường đổi khi đổi mạng, lúc đó sửa lại `.env`.

**Mỗi lần sửa `.env` phải dừng app và chạy lại từ đầu.** Hot reload không đọc lại file này.

### 3. Chạy app

```powershell
flutter pub get
flutter devices
flutter run -d <mã thiết bị>
```

Muốn chạy trên Chrome thì thêm `CORS_ORIGINS=http://localhost:5200` vào `.env` của máy chủ, khởi động lại máy chủ, rồi chạy đúng cổng đó:

```powershell
flutter run -d chrome --web-hostname localhost --web-port 5200
```

Trang chủ hiện **Sẵn sàng quét** là app đã nối được với máy chủ.

## Cách sử dụng

### Quét một trang

1. Ở tab **Quét**, dán địa chỉ vào ô **Địa chỉ trang web**. Chỉ gõ tên miền như `example.com` cũng được, app tự thêm `https://`.
2. Bấm **Quét trang web**.
3. Chờ kết quả, thường dưới một phút. Máy chủ quét lần lượt từng trang nên có thể phải đợi tới lượt.

Giữ app mở ở tab Quét trong lúc chờ. Nếu chuyển tab, thoát ra màn hình chính hoặc bấm **Dừng theo dõi**, app ngừng chờ và lần quét đó không được lưu vào lịch sử, dù máy chủ vẫn quét tiếp.

Chỉ quét được trang công khai dùng cổng mặc định. Địa chỉ trong mạng nội bộ bị máy chủ từ chối.

### Xem lại

Tab **Lịch sử** giữ 200 kết quả gần nhất trên máy. Bạn có thể tìm theo địa chỉ, lọc **Bị cảnh báo** hoặc **Không cảnh báo**, và xoá từng mục hay xoá hết.

Máy chủ chỉ giữ ảnh chụp và phần giải thích khoảng một giờ. Mở lại kết quả cũ hơn thì vẫn còn kết luận, điểm và thương hiệu.

### Cài đặt

Tab **Cài đặt** để đổi giao diện sáng hoặc tối, kiểm tra kết nối máy chủ và xoá lịch sử. Địa chỉ máy chủ chỉ đổi được trong `.env`.

## Đọc kết quả

### Kết luận

| App hiện | Nghĩa là |
| --- | --- |
| **Nhiều khả năng là trang lừa đảo** | Bị báo lừa đảo, điểm từ 80% trở lên. Đừng nhập thông tin hay chuyển tiền |
| **Trang này đáng nghi** | Đã vượt ngưỡng cảnh báo nhưng điểm dưới 80%. Kiểm tra kỹ địa chỉ trước |
| **Chưa đủ thông tin để kết luận** | Không đọc được trang nên chỉ xét địa chỉ. Đừng xem đây là an toàn |
| **Chưa đủ dấu hiệu lừa đảo, nhưng nên cẩn thận** | Chưa tới ngưỡng, nhưng đã quá nửa ngưỡng |
| **Chưa thấy dấu hiệu lừa đảo** | Điểm thấp |

**Điểm nghi ngờ** càng cao càng đáng ngờ. Vạch trên thanh điểm là ngưỡng cảnh báo. Ngưỡng này khác nhau tuỳ máy chủ lấy được những dữ liệu nào.

### Các phần còn lại

- **Giải thích kết quả:** lý do và việc nên làm. Phần nguồn dẫn chứng có thể hiện sau vài chục giây.
- **Thương hiệu:** thương hiệu có thể liên quan và tên miền có khớp với kho thương hiệu không. Phần này để tham khảo, không tính vào điểm và không chứng minh ai là chủ trang.
- **Ảnh chụp trang:** trang trông thế nào khi máy chủ mở. Bấm vào để phóng to.
- **Dữ liệu đã phân tích:** máy chủ dùng được những gì trong địa chỉ, nội dung và ảnh chụp, kèm lý do nếu thiếu.
- **Sao chép** và **Thông số quét:** chép kết quả để gửi người khác, hoặc xem số liệu chi tiết.

Đây là đánh giá tự động và có thể sai cả hai chiều: trang thật bị báo đáng nghi, hoặc trang lừa đảo không bị phát hiện.

## Khi gặp lỗi

| Hiện tượng | Cách xử lý |
| --- | --- |
| **Mất kết nối máy chủ** | Mở `http://<địa chỉ máy chủ>:8000/ready` bằng trình duyệt trên điện thoại. Không thấy `{"ready":true}` thì kiểm tra máy chủ đã chạy chưa, hai máy có chung mạng không, IP trong `.env` còn đúng không và tường lửa Windows có chặn Python không |
| Máy chủ từ chối khoá API | `APP_API_KEY` và `API_KEY` phải giống hệt nhau. Sửa xong thì chạy lại app |
| **Mô hình chưa sẵn sàng** | Máy chủ chưa nạp được mô hình, xem log của máy chủ |
| Chạy được trên điện thoại nhưng Chrome báo mất kết nối | Kiểm tra `CORS_ORIGINS` và chạy app đúng cổng 5200 |
| App không mở được, báo kiểm tra cấu hình | Xem lại `APP_API_BASE_URL`. Dùng `http://` thì `APP_ALLOW_HTTP` phải là `true` |
| Không có nguồn dẫn chứng, hoặc không kết nối được Brand Discovery | Quét lại trang đó. Nếu vẫn lỗi, kiểm tra `RAG_EXPLAIN_URL` và `BRAND_DISCOVERY_URL` trong `.env` của máy chủ |
| Quét quá lâu | Bấm **Theo dõi tiếp** nếu có, app sẽ chờ tiếp đúng lần quét đó |

## Tạo file APK

```powershell
flutter build apk --release
```

File nằm ở `build/app/outputs/flutter-apk/app-release.apk`.

- Địa chỉ máy chủ và `APP_API_KEY` nằm luôn trong APK và có thể bị lấy ra. Chỉ gửi APK cho người bạn tin.
- Bản này ký bằng khoá debug, đủ để cài thử. Muốn phát hành thì phải tạo khoá ký riêng.

App dùng mã `com.example.flutter_pbl6.v2` nên cài được song song với bản U-PIG cũ. Muốn tách thêm một bản nữa thì sửa `applicationId` trong `android/app/build.gradle.kts` và `android:label` trong `android/app/src/main/AndroidManifest.xml`. Giữ nguyên `namespace`.

## Dành cho người phát triển

### Cấu trúc

```text
lib/main.dart                  Khởi tạo rồi chạy app
lib/src/common/                Giao diện chung, kiểm tra địa chỉ, định dạng số
lib/src/core/
  app/                         Khung app và thanh điều hướng
  config/                      Đọc .env, lưu cài đặt
  di/                          Đăng ký GetIt
  network/                     Dio và đổi lỗi thành thông báo
  router/                      Mở trang kết quả
lib/src/module/phishing/
  domain/                      Entity, interface, use case
  data/                        Gọi API, DTO, lưu lịch sử
  cubit/                       Trạng thái quét, lịch sử, máy chủ
  presentation/                Trang, widget, câu chữ kết luận
test/                          Unit, widget và contract test
```

Luồng gọi: Widget → Cubit → UseCase → Repository → DataSource → API → máy chủ.

### API đang dùng

| Đường dẫn | Dùng để |
| --- | --- |
| `GET /health`, `GET /api/v1/model` | Trạng thái máy chủ và mô hình |
| `POST /api/v1/scans` | Tạo lần quét, gửi kèm `"explain": true` |
| `GET /api/v1/scans/{id}` | Hỏi kết quả, 2 giây một lần |
| `GET /api/v1/scans/{id}/explanation` | Phần giải thích và nguồn dẫn chứng |
| `GET /api/v1/scans/{id}/screenshot` | Ảnh chụp trang |

App không tự gửi lại `POST` khi lỗi để tránh tạo hai lần quét. Các thời gian chờ đặt trong `.env`, xem `.env.example`.

### Kiểm tra trước khi push

```powershell
flutter analyze
flutter test
```

Các test này không cần máy chủ. Muốn thử với máy chủ thật đang khai báo trong `.env`:

```powershell
flutter test test/live_backend_test.dart --dart-define=RUN_LIVE_UPIG=true --reporter expanded
```

Nếu sửa cách Android đọc `APP_ALLOW_HTTP`, chạy thêm `scripts/verify_android_env.ps1 -AllCases`. Script này sửa tạm `.env` rồi trả lại như cũ.

`.env` đã nằm trong `.gitignore`. Đừng đưa khoá API vào `.env.example`, code hay README.

### Giới hạn

- App chưa được build cho iOS và macOS. Hai bản này cần máy Mac, và iOS cần máy chủ HTTPS.
- Lịch sử lưu trên máy không được mã hoá, và có cả địa chỉ đã quét. Khoá API không được lưu vào lịch sử.
