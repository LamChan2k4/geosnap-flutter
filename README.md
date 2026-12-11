# 📱 GeoSnap — Ứng dụng Di động Hỗ trợ Khảo sát & Phân loại Đá Địa chất

> **Đồ án môn học:** Lập trình Ứng dụng Di động Đa nền tảng 1
>
> **Nền tảng & Công nghệ cốt lõi:** Flutter, Dart, TensorFlow Lite (Edge Inference), Geolocator, Flutter Map, Supabase

**GeoSnap** là ứng dụng di động đa nền tảng được xây dựng bằng **Flutter**, hỗ trợ người dùng chụp ảnh, định vị tọa độ GPS, phân loại nhanh 6 loại đá địa chất phổ biến ngay trên thiết bị (*Offline*) và đồng bộ dữ liệu khảo sát lên hệ thống đám mây **Supabase**.

## 🎯 Mục tiêu & Bài toán Di động Giải quyết

Trong quá trình khảo sát thực địa, việc ghi chép thủ công vị trí lấy mẫu, hình ảnh và nhận diện sơ bộ mẫu vật thường rời rạc và phụ thuộc vào kết nối Internet. **GeoSnap** giải quyết bài toán này thông qua quy trình khép kín trên thiết bị di động:

1. **Thu thập dữ liệu đa phương tiện & cảm biến:** Kết hợp Camera/Thư viện ảnh với cảm biến định vị GPS thời gian thực.
2. **Xử lý ngoại tuyến tại biên (On-Device Processing):** Nhúng trực tiếp mô hình `.tflite` vào ứng dụng Flutter để suy luận không cần mạng, kèm cơ chế kiểm tra độ tin cậy để cảnh báo mẫu cần gửi phòng thí nghiệm.
3. **Đồng bộ & Trực quan hóa dữ liệu không gian:** Lưu trữ đám mây với Supabase (Storage + PostgreSQL) và hiển thị các điểm khảo sát lên bản đồ tương tác.

---

## 🔄 Luồng Hoạt động của Ứng dụng (Application Workflow)

Dưới đây là quy trình xử lý khép kín từ lúc người dùng mở ứng dụng đến khi dữ liệu khảo sát được lưu trữ và trực quan hóa trên bản đồ:

```text
[1. Khởi chạy App (main.dart)]
       │
       ├──► Khởi tạo Supabase SDK & Nạp mô hình TFLite vào bộ nhớ (MLService)
       │
       ▼
[2. Màn hình Khảo sát AI (ScanScreen)]
       │
       ├──► Người dùng chọn "Chụp ảnh" (Camera) hoặc "Thư viện" (ImagePicker)
       │
       ▼
[3. Xử lý Song song & Bất đồng bộ (Async Pipeline)]
       ├───┬──► [Luồng A: Định vị GPS (GpsService)]
       │   │     • Kiểm tra quyền & trạng thái GPS thiết bị
       │   │     • Lấy tọa độ hiện tại (có cơ chế dự phòng getLastKnownPosition)
       │   │
       │   └──► [Luồng B: Suy luận AI Ngoại tuyến (MLService)]
       │         • Giải mã ảnh -> Resize 224x224 -> Chuẩn hóa Tensor [0.0, 1.0]
       │         • Chạy TFLite Interpreter -> Trích xuất Top-3 xác suất
       │         • Đánh giá độ bất định (Top-1 < 70% hoặc chênh lệch < 15%)
       │
       ▼
[4. Cập nhật Giao diện & Đồng bộ Đám mây (SupabaseService)]
       ├──► Hiển thị ngay kết quả Top-3 & Cảnh báo Lab (nếu có) lên UI
       ├──► Upload file ảnh lên Supabase Storage (Bucket: rock-images)
       └──► Lưu bản ghi JSON (Nhãn, Xác suất, GPS, Link ảnh) vào PostgreSQL
       │
       ▼
[5. Trực quan hóa Không gian (MapScreen)]
       └──► Chuyển tab "Bản đồ & Mẫu" -> Truy vấn PostgreSQL -> Vẽ Marker lên FlutterMap
```

### Chi tiết các giai đoạn xử lý:
* **Giai đoạn 1 — Khởi tạo & Cấp phát tài nguyên:** Khi ứng dụng khởi động, `Supabase.initialize()` thiết lập kết nối backend và `MLService` nạp sẵn tệp `rock_model.tflite` cùng danh sách nhãn `labels.txt` để sẵn sàng suy luận tức thì.
* **Giai đoạn 2 — Thu nhận đầu vào đa phương tiện:** Trên tab **Khảo sát AI**, người dùng tương tác với `ImagePicker` để chụp ảnh mẫu đá ngoài thực địa hoặc chọn ảnh có sẵn từ bộ nhớ máy.
* **Giai đoạn 3 — Xử lý phần cứng & Suy luận tại biên:** Ứng dụng kích hoạt trạng thái tải (`isLoading = true`), đồng thời gọi dịch vụ định vị lấy tọa độ `(latitude, longitude)` và đưa ảnh qua bộ tiền xử lý RGB để chạy suy luận trên CPU/GPU điện thoại.
* **Giai đoạn 4 — Phản hồi UI & Đồng bộ Cloud:** Kết quả phân loại được render ngay lập tức qua các thanh tiến trình phần trăm. Song song đó, `SupabaseService` đẩy ảnh lên Storage, nhận về `publicUrl` và chèn một dòng dữ liệu mới vào bảng `rock_samples`.
* **Giai đoạn 5 — Tra cứu & Bản đồ thực địa:** Tại tab **Bản đồ & Mẫu**, ứng dụng tải danh sách các mẫu đã lưu, hiển thị vị trí từng mẫu bằng ghim tọa độ trên bản đồ số và cho phép xem lại chi tiết lịch sử khảo sát.

---

## ✨ Các Chức năng Chính của Ứng dụng

* **Quản lý điều hướng đa màn hình (Bottom Navigation):** Chuyển đổi mượt mà giữa màn hình **Khảo sát AI** và màn hình **Bản đồ & Mẫu**.
* **Tích hợp Camera & Thư viện ảnh (`image_picker`):** Cho phép chụp ảnh trực tiếp ngoài thực địa hoặc chọn ảnh có sẵn, tự động nén và chuẩn hóa kích thước ảnh trước khi xử lý.
* **Định vị GPS & Gắn thẻ địa lý (`geolocator`):** Xử lý luồng xin quyền truy cập vị trí (`LocationPermission`), kiểm tra trạng thái bật/tắt dịch vụ GPS của thiết bị và lấy tọa độ chính xác kèm cơ chế dự phòng vị trí gần nhất khi tín hiệu yếu.
* **Suy luận ngoại tuyến & Cảnh báo bất định (`tflite_flutter`):** Chạy suy luận trên luồng xử lý cục bộ, trích xuất Top-3 kết quả có xác suất cao nhất và tự động hiển thị cảnh báo trực quan trên UI nếu độ tự tin thấp hoặc độ chênh lệch Top-1/Top-2 quá nhỏ.
* **Đồng bộ đám mây bất đồng bộ (`supabase_flutter`):** Thực hiện chuỗi tác vụ bất đồng bộ (`async/await`): tải tệp ảnh lên **Supabase Storage** $\rightarrow$ lấy đường dẫn công khai $\rightarrow$ ghi bản ghi siêu dữ liệu vào **PostgreSQL**.
* **Bản đồ tương tác & Danh sách khảo sát (`flutter_map`):** Hiển thị các ghim tọa độ (Markers) tương ứng với từng loại đá đã thu thập trên bản đồ số và xem lại chi tiết lịch sử khảo sát.

## 🏗️ Kiến trúc Ứng dụng & Tổ chức Mã nguồn

Dự án áp dụng mô hình **Phân tầng chức năng (Layered Architecture)** giúp tách biệt rõ ràng giữa giao diện người dùng (UI), mô hình dữ liệu (Models) và các dịch vụ tích hợp phần cứng/mạng (Services):

```text
lib/
├── core/
│   └── app_constants.dart         # Hằng số cấu hình (URL/Key Supabase, ngưỡng cảnh báo, kích thước ảnh)
├── data/
│   ├── models/
│   │   └── rock_sample.dart       # Lớp đối tượng RockSample, chuyển đổi dữ liệu JSON <-> Dart Object
│   └── services/
│       ├── ml_service.dart        # Dịch vụ nạp model .tflite, tiền xử lý ma trận pixel RGB & chạy suy luận
│       ├── gps_service.dart       # Dịch vụ quản lý quyền và truy xuất tọa độ GPS thiết bị
│       └── supabase_service.dart  # Dịch vụ giao tiếp API: Upload ảnh Storage & truy vấn PostgreSQL
├── presentation/
│   ├── screens/
│   │   ├── home_screen.dart       # Màn hình khung chính quản lý BottomNavigationBar & trạng thái tab
│   │   ├── scan_screen.dart       # Màn hình chính: thao tác ảnh, hiển thị tiến trình xử lý & kết quả Top-3
│   │   └── map_screen.dart        # Màn hình bản đồ tương tác & danh sách các điểm đã khảo sát
│   └── widgets/                   # Các Widget tùy biến tái sử dụng (thẻ kết quả, thanh tiến trình xác suất)
└── main.dart                      # Điểm khởi chạy ứng dụng, khởi tạo WidgetsFlutterBinding & Supabase SDK
```

## 🛠️ Công nghệ & Thư viện Flutter Sử dụng

| Nhóm chức năng | Thư viện / Package | Vai trò trong ứng dụng |
| :--- | :--- | :--- |
| **Framework & Ngôn ngữ** | `Flutter SDK` / `Dart` | Xây dựng giao diện Material Design đa nền tảng và xử lý bất đồng bộ. |
| **Phần cứng & Cảm biến** | `image_picker`, `geolocator` | Truy cập Camera, thư viện ảnh hệ thống và cảm biến định vị GPS. |
| **Xử lý Ảnh & Suy luận** | `image`, `tflite_flutter` | Giải mã ảnh, thay đổi kích thước (`224x224`), chuẩn hóa tensor RGB và chạy mô hình ngoại tuyến. |
| **Backend & Cloud** | `supabase_flutter` | Xác thực kết nối, lưu trữ tệp hình ảnh (Storage) và cơ sở dữ liệu quan hệ (PostgreSQL). |
| **Bản đồ & Không gian** | `flutter_map`, `latlong2` | Hiển thị bản đồ số dạng tile và đánh dấu tọa độ các mẫu vật thực địa. |

## ⚙️ Thông số Tích hợp Mô hình Ngoại tuyến (`ml_service.dart`)

Để đảm bảo ứng dụng hoạt động ổn định ngoài thực địa khi không có kết nối mạng, dịch vụ `MLService` nhúng trực tiếp mô hình đã tối ưu hóa vào gói cài đặt ứng dụng (`assets/models/rock_model.tflite`):

* **Kiến trúc & Định dạng:** DenseNet121 (Transfer Learning + Fine-tuning khối `conv5`), chuyển đổi sang TensorFlow Lite (`.tflite`, dung lượng ~28 MB).
* **Thông số Tensor trên Flutter:**
  * **Input Tensor:** `[1, 224, 224, 3]` (`Float32`), dải giá trị pixel chuẩn hóa `[0.0, 1.0]` qua thư viện `image` (các bước chuẩn hóa phân phối ImageNet được đóng gói sẵn bên trong đồ thị mô hình).
  * **Output Tensor:** `[1, 6]` (`Float32`) — phân phối xác suất Softmax cho 6 lớp: `Basalt`, `Coal`, `Granite`, `Limestone`, `Quartzite`, `Sandstone`.
* **Cơ chế định lượng độ bất định (UI Decision Logic):**
  * Kích hoạt cờ cảnh báo (`needs_lab_review = true`) trên giao diện khi xác suất cao nhất $\text{Top-1} < 70\%$ hoặc hiệu số $\text{Top-1} - \text{Top-2} < 15\%$.
* **Hiệu năng kiểm thử thực tế (trên tập 3.369 ảnh — 80% Train / 20% Validation):**
  * **Độ chính xác tổng thể (Validation Accuracy):** **92.42%** (`val_loss = 0.2433`).
  * **Chi tiết từng lớp trên tập kiểm thử (673 mẫu):**
    * `Coal`: Precision **98%** | Recall **96%** | F1-score **0.97**
    * `Sandstone`: Precision **94%** | Recall **97%** | F1-score **0.95**
    * `Quartzite`: Precision **97%** | Recall **92%** | F1-score **0.95**
    * `Limestone`: Precision **92%** | Recall **87%** | F1-score **0.89**
    * `Granite`: Precision **71%** | Recall **95%** | F1-score **0.81**
    * `Basalt`: Precision **70%** | Recall **74%** | F1-score **0.72**

## 🚀 Hướng dẫn Cài đặt & Triển khai

### 1. Yêu cầu môi trường phát triển
* **Flutter SDK:** `>= 3.19.0`
* **Dart SDK:** `>= 3.3.0`
* **Thiết bị chạy thử:** Điện thoại Android thực tế (Android 10+) hoặc Android Emulator có bật giả lập GPS và Camera.

### 2. Cấu hình Backend trên Supabase
1. Tạo một dự án mới trên [Supabase](https://supabase.com).
2. Trong mục **Storage**, tạo một bucket tên `rock-images` và thiết lập quyền **Public**.
3. Trong mục **SQL Editor**, chạy đoạn mã sau để khởi tạo bảng lưu trữ mẫu khảo sát:

```sql
CREATE TABLE public.rock_samples (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    rock_type TEXT NOT NULL,
    confidence DOUBLE PRECISION NOT NULL,
    top3_predictions JSONB,
    needs_lab_review BOOLEAN DEFAULT FALSE,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    image_url TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

ALTER TABLE public.rock_samples ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Allow public read and insert" ON public.rock_samples
FOR ALL USING (true) WITH CHECK (true);
```

### 3. Cấu hình quyền thiết bị (Android)
Đảm bảo tệp `android/app/src/main/AndroidManifest.xml` đã khai báo đầy đủ các quyền truy cập phần cứng cần thiết:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

### 4. Chạy ứng dụng

```bash
# 1. Tải mã nguồn về máy
git clone https://github.com/LamChan2k4/geosnap-flutter.git
cd geosnap-flutter

# 2. Cài đặt các gói thư viện trong pubspec.yaml
flutter pub get

# 3. Điền thông tin SUPABASE_URL và SUPABASE_ANON_KEY vào lib/core/app_constants.dart

# 4. Biên dịch và chạy ứng dụng
flutter run
```

## 📌 Hướng Phát triển Nâng cao cho Phiên bản Tiếp theo

* **Lưu trữ cục bộ & Đồng bộ hàng đợi (Offline-First Queue):** Sử dụng `sqflite` hoặc `hive` để lưu tạm dữ liệu khảo sát ngay trên bộ nhớ máy khi thiết bị mất kết nối mạng hoàn toàn, tự động đẩy lên Supabase khi có tín hiệu Internet trở lại.
* **Quản lý trạng thái nâng cao:** Nâng cấp từ `StatefulWidget` sang **Riverpod** hoặc **BLoC** để tối ưu hóa việc chia sẻ trạng thái giữa các màn hình khi quy mô ứng dụng mở rộng.
* **Xuất dữ liệu thực địa:** Bổ sung tính năng xuất danh sách các điểm khảo sát ra định dạng **CSV / GeoJSON** trực tiếp từ điện thoại.