# Công Cụ Phân Tích Fload Infinty 9.2

## Build trên GitHub bằng một tệp

1. Tải riêng build-ipa.yml hoặc lấy tệp này từ .github/workflows trong ZIP. Trên iPhone, cách tải riêng tránh phải tìm thư mục ẩn.
2. Mở kho mã, vào .github/workflows rồi thay build-ipa.yml cũ bằng tệp mới. Nếu iOS thêm số vào tên tệp, đổi lại tên trước khi tải lên. Chỉ cần một tệp YML để chạy. Không tải cả ZIP vào thư mục workflows.
3. Commit thay đổi lên main hoặc master. Trong Actions, chọn lần chạy mới có tên **Fload Infinty 9.2 · IPA**. Chọn Run workflow để chạy thủ công trên nhánh có mã mới. Re-run jobs của lần lỗi cũ sẽ chạy lại mã cũ.
4. Sau khi hoàn tất, tải **Infinty-IPA** trong Artifacts và giải nén lấy **Infinty.ipa**. Đầu ra là IPA arm64 cho thiết bị iOS 15 trở lên, chưa ký. Cần ký bằng chứng chỉ và hồ sơ cấp phép thích hợp trước khi cài.

Nếu chưa có tệp riêng, workflow dùng mẫu tích hợp 46.192 byte. Muốn đổi mẫu, đặt một tệp assetindexer tương thích ở gốc kho, trong một thư mục cấp một hoặc ở Resources/avatar_default.bin. Tên tệp trong kho sẽ được đóng gói cùng ứng dụng. Chỉ dùng kho riêng nếu tệp không được phép công khai.

## Chẩn đoán build

Mã 65 cho biết Xcode đã kết thúc với lỗi. Xem dòng error đầu tiên trong Summary hoặc Annotations của lần chạy mới. Khi các bước ghi log đã chạy, tải Infinty-build-log. Tệp 04-swift.log có lỗi kiểm tra Swift với iOS SDK. Tệp 06-xcodebuild.log có kết quả build Release nếu tới được bước đó.

Bản này không có bước tìm shaders hoặc optionalavatarres. Nếu vẫn thấy cảnh báo tương ứng, hãy kiểm tra tên job và commit. Job mới có tên **Fload Infinty 9.2 · Build iOS arm64**.

## Mới trong 9.2 · Quản lý tệp

Mở **Trang chủ → Quản lý tệp** hoặc **Nạp tệp → Quản lý tệp**. Tính năng này tích hợp trình sửa từ bộ công cụ 3105 trong ZIP OGIOS-BUILD vào Infinty. Trình duyệt, kết nối với Avatar, nén ZIP và cơ chế lưu được triển khai cho Infinty trên iOS 15 trở lên. Bạn chỉ cần cài một app.

### Chọn nơi làm việc

- **Infinty** mở thư mục tài liệu của app. **Chọn thư mục** mở bộ chọn Tệp của iOS. **Gần đây** dùng lại lần cấp quyền gần nhất nếu còn hiệu lực. Chọn **… → Quên thư mục gần đây** để xóa lối tắt này.
- **Avatar** xuất hiện nếu đã liên kết một đích trong Cài đặt. Chạm để đến đúng thư mục. Muốn chỉnh hình nhân vật, chạm **…** cạnh tệp assetindexer rồi chọn **Nạp vào Infinty**. Tùy chọn này cũng hỗ trợ mẫu GLB của Infinty.
- Chạm vào thư mục để mở, chạm vào tệp để sửa. Nút **…** trên cùng cho phép tạo tệp, tạo thư mục, nhập nhiều tệp, làm mới và về thư mục gốc.
- Nhập tên rồi chạm **Tìm** để tìm cả thư mục con. Mỗi lần duyệt tối đa 12.000 mục và trả lại tối đa 250 kết quả. Chạm giữ một mục để đánh dấu **Yêu thích**, rồi mở danh sách bằng ngôi sao. Mỗi thư mục đã cấp quyền có danh sách riêng.

### Sửa tệp và khôi phục

1. Chọn tệp. Trong **Thông tin** có kích thước, thời gian sửa, quyền POSIX, đường dẫn, mã SHA-256 và danh sách các phiên bản. Chọn **Tạo bản sao lưu ngay** nếu muốn giữ thêm một mốc.
2. **Văn bản** hỗ trợ UTF-8 tối đa 2 MiB. **Plist** hiển thị dưới dạng XML, kiểm tra dữ liệu trước khi lưu và giữ định dạng gốc khi có thể. Khi tạo tệp mới đuôi .plist, app khởi tạo một từ điển rỗng.
3. **Hex** hiển thị tám byte mỗi dòng. Nhập địa chỉ hệ 16 có tiền tố 0x, ví dụ 0xA282, hoặc số thập phân như 41602, rồi chạm **Đi đến**. Chạm byte để nhập hai chữ số HEX hoặc thay bốn byte bằng **Float32 LE**. Ô màu cam là phần đã đổi. Có thể sửa tệp tối đa 128 KiB, tệp lớn hơn chỉ xem theo trang.
4. Chọn **Lưu → Sao lưu và lưu tệp**. App từ chối ghi nếu tệp trên đĩa thay đổi từ lúc mở. Bạn cần lưu hoặc bỏ thay đổi trước khi chuyển chế độ.
5. Muốn quay lại, mở **Thông tin → Sao lưu và khôi phục**, chọn phiên bản và xác nhận. App kiểm tra SHA-256, giữ lại phiên bản hiện tại trước khi khôi phục. Lịch sử gắn theo đường dẫn. Đổi tên, di chuyển hoặc mất quyền truy cập có thể làm lịch sử tạm thời không xuất hiện. Gỡ app sẽ xóa lịch sử.

**Lưu ý với đích Avatar**. Trình sửa tệp lưu lịch sử riêng. Nếu chỉnh trực tiếp đích Avatar, app tắt tự ghi để tránh xung đột. Hãy khôi phục phiên bản trước khi sửa trực tiếp trong **Thông tin** rồi bật lại tự ghi. Nếu muốn dùng quy trình khôi phục bản gốc của Avatar, ưu tiên **Nạp từ đích** và xuất qua trình chỉnh Avatar hoặc Cơ thể.

### Thao tác nhiều tệp và ZIP

- Chọn **Chọn** rồi đánh dấu các mục và mở **Thao tác**. Với một mục, chạm giữ hoặc chọn **…**. Bạn có thể chia sẻ, xem nhanh định dạng tương thích, đổi tên, sao chép, di chuyển hoặc nén ZIP.
- Khi sao chép hoặc di chuyển, mở thư mục nhận trong cùng vùng đã chọn rồi nhấn **Dán vào đây** hoặc **Di chuyển đến đây**. Để chuyển sang vùng khác, sử dụng chia sẻ hoặc nhập qua Tệp. Tên trùng không được ghi đè.
- **Chuyển vào thùng rác** đưa mục đến thư mục **Thùng rác Infinty** ở gốc vùng hiện tại. Dùng **Di chuyển** để đưa mục ra ngoài. App không tự xóa vĩnh viễn các mục này.
- Để giải nén, chọn **… → Giải nén** trên tệp ZIP rồi đặt tên thư mục mới. Hỗ trợ ZIP thông thường không mã hóa, kiểu lưu nguyên hoặc Deflate. Giới hạn 512 mục, 16 MiB cho tệp ZIP, 12 MiB dữ liệu sau giải nén. App từ chối các đường dẫn không an toàn, liên kết, mục trùng tên hoặc sai CRC. Thao tác ZIP chạy trên máy.

Bản 9.2 không dò vùng riêng của ứng dụng khác. Thư mục chỉ có thể mở khi iOS cấp quyền. ZIP người dùng gửi không kèm đầy đủ dịch vụ của dự án gốc để đọc và áp dụng gói Patch .3105. Tính năng này chưa được tích hợp.

## Ghi vào thư mục Avatar và khôi phục

Infinty dùng bộ chọn thư mục của ứng dụng Tệp trên iOS. Đường dẫn bạn yêu cầu là `com.garena.ffvn/Documents/contcache/compulsory/ios/gameassetbundles/avatar`. Đây là gợi ý tìm thư mục trong vùng đã cấp quyền. Tên thư mục không chứng minh đó là dữ liệu game đang dùng. iOS thường giữ kín dữ liệu của từng ứng dụng. Khi thư mục riêng không hiện trong Tệp hoặc không cho ghi, Infinty không thể tự truy cập nó.

**Thiết lập trước khi chỉnh**

1. Mở **Cài đặt → Thư mục Avatar → Chọn thư mục**. Chọn trực tiếp thư mục **avatar** hoặc một thư mục cha trong chuỗi đường dẫn trên mà Tệp cho phép truy cập.
2. Chạm đúng tên tệp **assetindexer** hiện có trong danh sách. Mỗi lần chỉ liên kết với một đích. Infinty nhớ quyền đã cấp nếu iOS và dịch vụ lưu trữ cho phép. Chọn lại thư mục khi quyền hết hạn.
3. Chọn **Nạp từ đích** và dùng thông số của tệp mới. Kiểm tra tên tệp. Nếu muốn tự động thay tệp, bật **Tự ghi khi xuất** và xác nhận. Chế độ này mặc định tắt.
4. Chỉnh trong Cơ thể, AIM hoặc Avatar rồi tạo bản xuất. Tự ghi bắt đầu ngay khi bản xuất được tạo, kể cả khi sau đó bạn đóng bảng lưu hoặc đổi tên bản chia sẻ. Với AIM R8, thao tác bắt đầu khi bấm **Xuất bản sao R8**. Quét, xem trước, đổi thanh trượt hoặc xuất GLB không kích hoạt ghi.
5. Kiểm tra thông báo kết quả trong bảng xuất hoặc ở **Cài đặt → Thư mục Avatar**. Với lần ghi đầu, chọn **Lưu bản gốc ra Tệp** sau khi sao lưu thành công để phòng trường hợp gỡ app.

**Đã tạo tệp rồi mới chọn đích**

Trong bảng xuất của Cơ thể, AIM hoặc Avatar, chọn **Chọn thư mục avatar**. Sau khi liên kết tệp, quay lại và chọn **Ghi vào avatar → Sao lưu và ghi**. Bật tự ghi trong màn hình này có hiệu lực từ lần xuất tiếp theo. App chỉ ghi khi tên nguồn và cấu trúc tương thích. Lần đầu cần nguồn giống hệt đích. Đổi tên bản chia sẻ không làm đổi đích đã liên kết.

**Thử trên một bản trong Infinty**

Chọn **Dùng bản cục bộ trong Infinty** khi đang mở một tệp tương thích. App sẽ đặt một bản nguồn vào **Trên iPhone → Fload Infinty → avatar** nếu chưa có tệp cùng tên. Nếu đã có, dùng **Nạp từ đích** để bắt đầu từ bản đó. Bạn có thể thử ghi và khôi phục trong thư mục này mà không thay đổi tệp của game.

**Khôi phục bản gốc**

Trong **Cài đặt → Thư mục Avatar**, kiểm tra tên tệp rồi chọn **Khôi phục bản gốc → Khôi phục và tắt tự ghi**. Nạp lại từ đích để chỉnh tiếp. Khôi phục không làm thay đổi phiên chỉnh đang mở. Bản gốc là nội dung trước lần ghi đầu tiên tại đích đó, kể cả khi tệp đã được chỉnh từ trước. Infinty không thể suy ra bản xuất xưởng từ tệp đã sửa.

Infinty giữ bản sao riêng trong Application Support trước khi thay tệp. App kiểm tra SHA-256, đối chiếu nguồn, thay tệp bằng ghi nguyên tử rồi đọc lại. Các lần ghi sau không thay bản gốc. Khi đích đã đổi ngoài Infinty, app dừng ghi và dừng khôi phục tự động. Dùng **Lưu bản gốc ra Tệp** để lấy riêng bản đã giữ. Nếu bị ngắt liên kết, hãy chọn lại đúng thư mục và tên tệp. Việc di chuyển hoặc đổi tên tệp có thể làm mất liên kết. Gỡ app sẽ xóa dữ liệu cục bộ.

## Chỉnh đầu và AIM R8

- Vào **Cơ thể → Đầu** và chọn **Trên cổ**. Nếu đầu đang ẩn, chọn **Gốc**, **Ngực**, **Bụng** hoặc **Hông** để hiện lại. Chỉnh vị trí và kích thước theo ý muốn. Muốn sửa cả hai mẫu, bật đồng bộ trước khi chỉnh.
- **Xương** ghi vào biến đổi cục bộ của đầu thật. **Lưới · Thử nghiệm** lưu vị trí và tỉ lệ qua ma trận liên kết trên hai mẫu tương thích. Dùng khi góc đầu còn chuẩn và đã tắt Đầu cột. Cắt đầu, gắn vào thân hoặc bật Đầu cột chuyển về Xương. Không có bảo đảm phần mềm khác sử dụng các trường này.
- Trong bảng xuất, xem **Đã đọc lại đầu từ bản xuất** để đối chiếu vị trí và tỉ lệ nam nữ. Nếu tạo thêm tệp qua Avatar, chọn **Giữ đầu Cơ thể** để tránh ghi đè. Đầu đã ẩn, gắn thân hoặc dùng Lưới được giữ tự động cho cả hai mẫu.
- Đoạn HEX 64 byte R8 khớp vị trí **bone_Left_Weapon** trên mẫu nam. Hai tệp mẫu có 16 byte ở giữa hai nửa đoạn HEX. Bộ quét nhận cả dạng liền và có khoảng cách. Các trường không chọn vẫn được giữ nguyên. Đây là điểm gắn vũ khí tay trái. Mẫu này không chứng minh việc tự ngắm đầu hoặc thay đổi vùng trúng đạn.

## Nhạc nền

Mở **Cài đặt → Nhạc nền → Chọn nhạc từ Tệp**. Chọn MP3, M4A hoặc WAV đọc được trên iOS, tối đa 64 MB. Bật nhạc, chỉnh âm lượng hoặc tắt nhanh từ Trang chủ. Nhạc phát lặp khi mở app. App lưu một bản riêng và ghi nhớ lựa chọn. Nếu chưa nghe thấy, kiểm tra chế độ im lặng và âm lượng máy.

Bản tải về không kèm bài nhạc. Để đóng gói sẵn một bài bạn được phép dùng khi build trên GitHub, đặt một tệp tên **InfintyMusic.m4a**, **InfintyMusic.mp3** hoặc **InfintyMusic.wav** ở gốc kho hoặc trong Resources. Dự án Xcode độc lập nhận tệp đó ở Infinty-iOS/Resources.

## Dùng trên iPhone

- **Trang chủ** hiển thị tên nguồn, số byte, tín hiệu từ dữ liệu tệp và số thông số đã đổi trong phiên. Nút Nạp tệp mở bộ chọn iOS, mẫu gốc và các bản sao. Có thể tiếp tục với assetindexer UMA UnityFS đã chỉnh nếu cấu trúc xương còn nhận diện được. Giới hạn 32 MB. Các tệp nén hoặc khác cấu trúc có thể không mở được.
- **Avatar** giữ các tên mẫu cũ, có lưu mẫu và hỗ trợ mã TUN-AV-. Nút Tạo tệp Avatar áp dụng lên bản xuất hiện tại của Cơ thể và AIM. Có thể xem lại kết quả rồi chọn Dùng làm nguồn mới. Với thông số đầu, hãy kiểm tra lựa chọn giữ đầu khi tạo tệp.
- **AIM** có bốn công tắc độc lập cho Tay cột và Vai cột bên trái, bên phải. Chọn Nam hoặc Nữ. Bật Đồng bộ để áp dụng các lần chỉnh tiếp theo lên cả hai mẫu. Chỉnh cỡ mở bộ phận tương ứng trong Cơ thể. Bên chọn cho XYZ chỉ áp dụng cho điểm gắn tay. Nút Đặt lại AIM khôi phục cả bốn công tắc và vị trí tay đang chọn theo tệp nguồn.
- **AIM R8** quét đủ 16 Float32 trong một hoặc nhiều tệp. Mẫu đã sửa có thể không khớp. Các thay đổi chỉ áp dụng cho dữ liệu trên thiết bị. Tác động trong trò chơi chưa được xác nhận.
- **Cơ thể** có mô hình SceneKit, tùy chỉnh đầu, vai, tay, thân, chân, súng và Float32. Kéo để xoay, chụm ngón tay để đổi độ phóng. Chạm số để nhập trực tiếp. Dùng HEX để đối chiếu. Xuất GLB để lưu mô hình một giới tính. Để lưu đầy đủ cả hai giới tính, vị trí điểm gắn và dữ liệu phụ, hãy giữ bản assetindexer.
- **Xuất tệp** cho phép đổi tên, lưu qua Tệp iOS, lưu bản sao trong app hoặc chia sẻ. Nạp tệp → So sánh với bản xuất dùng để kiểm tra tệp đã lưu. Chỉ xóa bản sao trong app khi đã sao lưu. Thao tác này gồm cả tệp người dùng đã đưa vào thư mục tài liệu của Infinty. Tệp bên ngoài app được giữ nguyên.
- **Cài đặt** có sáu màu và bộ chọn màu. Màu quá tối được nâng sáng để đọc trên nền tối. Thời tiết mặc định tắt. Khi bật, app dùng tên thành phố để lấy thời tiết từ Open-Meteo qua HTTPS, không truy cập GPS. Dữ liệu được làm mới khi bật, cập nhật thủ công hoặc trở lại app sau tối thiểu 15 phút.
- FPS đo nhịp giao diện Infinty khi mở app bằng CADisplayLink. IDFV do iOS cấp theo nhà phát triển, có thể đổi khi gỡ các app của cùng nhà phát triển. Không thu thập UDID phần cứng.

## Kết nối và chia sẻ

Mở Kết nối bằng mã trên hai iPhone ở gần, bật Wi-Fi và cho phép Mạng cục bộ. Một máy chọn Tạo mã kết nối. Máy kia nhập 6 chữ số trong 2 phút. Kiểm tra tên hiển thị của máy kia rồi chấp nhận. Sau khi ghép, bấm Gửi cấu hình hiện tại. Máy nhận xem lại và bấm Áp dụng. Đóng trang để ngắt kết nối. Ghép máy dùng MultipeerConnectivity với phiên mã hóa. Chỉ ghép với thiết bị tin cậy.

Có thể sao chép mã cấu hình TUN-AV- và nhập thủ công. Mã này chứa thông số Avatar và có thể đọc được bởi người nhận. Chia sẻ cấu hình không chuyển tệp nguồn, IDFV hay mô hình. Để chuyển toàn bộ chỉnh sửa AIM và Cơ thể, hãy xuất và chia sẻ assetindexer.

## Mở dự án trên Mac

Trong thư mục giải nén, dùng Xcode và XcodeGen.

    cd Infinty-iOS
    xcodegen generate --spec project.yml
    open Infinty.xcodeproj

Để cài trực tiếp từ Xcode, cấu hình lại Signing, Team và bundle identifier của target Infinty. Bản mặc định tắt ký cho quy trình đóng gói trên GitHub. Tên hiển thị là Fload Infinty. Giữ nguyên định danh bundle cũ và khóa dữ liệu nội bộ để có thể kế thừa các mẫu cũ khi phương thức ký cho phép.

Giao diện dùng SwiftUI, phần 3D dùng SceneKit, bộ tính toán tệp chạy qua JavaScriptCore. Không cần WebView hay máy chủ HTML. CoreSource chứa mã tính toán. Khi cần sửa bộ tính toán trên Mac, chạy npm install, npm run build và node bake.cjs trong CoreSource. Bản YML tự chứa dùng mã nhúng trong YML, không tự đọc các thay đổi trong thư mục Infinty-iOS.
