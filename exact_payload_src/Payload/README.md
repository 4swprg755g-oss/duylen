Gồm 8 gói có sẵn ở chế độ chỉ đọc. Nova3105 đọc thông tin đầu gói, không giải mã hoặc áp dụng patch. Nếu dùng GitHub Actions, các tệp này cũng sẽ được tải lên kho và có trong IPA. Hãy dùng kho riêng tư nếu cần giữ kín.

# Build Nova3105
Bản này chỉ quản lý tệp .3105. Chưa có bộ đọc hoặc áp dụng patch của ZORO.

Trên Mac có Xcode, mở Terminal tại thư mục chứa README này và chạy `bash build-ipa.sh`.

Nếu dùng GitHub, đưa nội dung thư mục này vào gốc kho của bạn, gồm cả .github/workflows/ios.yml. Chọn Actions → Nova3105 unsigned IPA → Run workflow. Khi thành công, tải Nova3105-unsigned trong Artifacts và giải nén.

Nova3105-unsigned.ipa cần được ký với hồ sơ cấp phép phù hợp trước khi cài. Để chạy trực tiếp từ Xcode, xem Nova3105/README.md.
