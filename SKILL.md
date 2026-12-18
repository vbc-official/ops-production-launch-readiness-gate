---
name: ops-production-launch-readiness-gate
description: >-
  Kích hoạt khi: Dự án chuẩn bị mở cửa chính thức cho người dùng thật (Go-Live) hoặc chuyển đổi từ hệ thống cũ sang hệ thống mới. Cổng kiểm duyệt tổng thể cuối cùng (Production Readiness Review - PRR) trước khi đưa hệ thống ra mắt người dùng thật: tổng hợp rà soát từ Bảo mật VPS/WAF, SSL/DNS, Sao lưu 3-2-1, Giám sát cảnh báo, Hiệu năng, Pháp lý dữ liệu đến kịch bản Rollback. Đầu ra: Bảng kiểm duyệt Production Readiness (Security, Data/Backup, Observability, Quality) đã ký xác nhận.
---

# Bộ tiêu chí kiểm duyệt an toàn cuối cùng trước khi Go-Live hệ thống

> **Nhóm chuyên môn:** Hạ tầng Cloud, VPS, DevOps & SecOps | **Repository:** `vbc-official/ops-production-launch-readiness-gate`

## 1. Khi nào kích hoạt
- Dự án chuẩn bị mở cửa chính thức cho người dùng thật (Go-Live) hoặc chuyển đổi từ hệ thống cũ sang hệ thống mới.
- Cần một buổi nghiệm thu Go/No-Go khách quan giữa Tech Lead, DevOps, QA và Product Owner.
- Muốn đảm bảo không bỏ sót bất kỳ cấu hình sống còn nào (như quên bật backup, quên đổi khóa Sandbox sang Production, quên tắt debug).

## 2. Căn cứ pháp lý & Chuẩn nghiệp vụ
- Google SRE Production Readiness Review (PRR) Methodology.
- Tổng hợp các chuẩn mực thực hành tốt nhất về Bảo mật (CIS/OWASP), Độ tin cậy (3-2-1 Backup/DR) và Quan sát hệ thống (Observability).
- Tuân thủ quy định pháp luật liên quan khi vận hành công khai (Chính sách bảo mật, Điều khoản sử dụng, Bảo vệ dữ liệu cá nhân theo Luật Bảo vệ dữ liệu cá nhân 91/2025/QH15 & Nghị định 356/2025/NĐ-CP).

## 3. Dữ liệu đầu vào cần thu thập
| Thông tin cần có | Mô tả & Yêu cầu cụ thể |
| :--- | :--- |
| **Thông tin hệ thống & Ngày Go-Live** | Kiến trúc tổng thể, tên miền chính thức, lịch dự kiến mở lưu lượng và đội ngũ trực Go-Live. |
| **Báo cáo kiểm thử trước phát hành** | Kết quả QA/UAT, kết quả quét lỗ hổng OWASP cơ bản và kết quả Load Test (nếu có). |
| **Danh sách tích hợp bên thứ ba** | Cổng thanh toán, gửi Email/SMS/Zalo OTP, Storage S3/R2, Webhook. |
| **Kế hoạch xử lý sự cố ngày đầu** | Ai trực chiến, kênh báo lỗi và điều kiện kích hoạt Rollback. |

## 4. Quy trình thực hiện từng bước
### Bước 1: Kiểm duyệt Hạ tầng, Mạng & Bảo mật biên (Security Gate)
  - Xác nhận VPS đã gia cố (tắt root/password SSH, bật UFW/Fail2ban, cổng quản trị sau VPN), Cloudflare bật SSL Full (Strict), WAF/Rate Limit hoạt động và IP gốc đã được ẩn/khóa.
  - Kiểm tra Security Headers, tệp .env/.git không truy cập được từ ngoài, không còn khóa Sandbox/Test lẫn vào môi trường Production và đã tắt hoàn toàn chế độ Debug/Stack Trace.

### Bước 2: Kiểm duyệt Dữ liệu, Sao lưu & Cấu hình Production (Data Gate)
  - Xác nhận Database Migration đã chạy đủ, các bảng quan trọng đã có Index, kết nối DB/Redis chạy qua mạng nội bộ có mật khẩu mạnh.
  - Xác nhận hệ thống Backup 3-2-1 đã chạy thành công ít nhất 1 lần và ĐÃ kiểm thử Restore thành công; các dịch vụ bên thứ ba (Thanh toán, Email SPF/DKIM/DMARC, S3/R2) đều đã chuyển sang khóa Live/Production.

### Bước 3: Kiểm duyệt Giám sát, Cảnh báo & Nhật ký (Observability Gate)
  - Xác nhận Uptime Monitor, cảnh báo CPU/RAM/Disk và cảnh báo hết hạn SSL/Domain đã bật và bắn tin thử nghiệm thành công về Zalo/Telegram.
  - Xác nhận Log Rotation (Docker/Nginx) đang hoạt động, ứng dụng không ghi bí mật/PII vào log và công cụ theo dõi lỗi (như Sentry) đã gắn đúng môi trường Production.

### Bước 4: Kiểm duyệt Hiệu năng, SEO & Tuân thủ người dùng (Quality Gate)
  - Kiểm tra robots.txt (đảm bảo không còn Disallow: / từ Staging), sitemap.xml, trang lỗi 404/500 thân thiện, favicon và thẻ OpenGraph.
  - Xác nhận trang Chính sách bảo mật, Điều khoản sử dụng và cơ chế đồng ý xử lý dữ liệu cá nhân (nếu thu thập thông tin người dùng) đã hiển thị đầy đủ.

### Bước 5: Họp quyết định Go / No-Go và trực chiến hậu Go-Live
  - Rà soát toàn bộ hạng mục Chặn (Blocker): chỉ cần 1 hạng mục Critical chưa đạt (như chưa có Backup, lộ DB port, lỗi Auth/Thanh toán) -> quyết định No-Go và lùi lịch để vá.
  - Khi đạt Go: mở lưu lượng, theo dõi liên tục biểu đồ lỗi 5xx, độ trễ API, CPU/RAM và hàng đợi trong 2-4 giờ đầu tiên với kịch bản Rollback sẵn sàng.

## 5. Công thức & Quy tắc kiểm soát
- Nguyên tắc Chặn cứng (Hard Blocker): Tuyệt đối KHÔNG Go-Live nếu thiếu một trong 4 trụ cột: (1) Khóa cổng DB/SSH an toàn, (2) SSL hợp lệ, (3) Backup tự động ngoài site, (4) Giám sát Uptime & Disk.
- Quy tắc Chuyển khóa Live: Kiểm tra chéo 100% biến môi trường để chắc chắn không còn Webhook URL hoặc API Key của môi trường Staging/Sandbox.
- Chuẩn bị sẵn kịch bản Rollback và đội ngũ trực chiến ít nhất 24 giờ sau thời điểm Go-Live.

## 6. Lỗi thường gặp & Checklist nghiệm thu
### Lỗi thực tế cần tránh
- [!] Quên gỡ thẻ noindex hoặc Disallow: / trong robots.txt khi đẩy từ Staging lên Production khiến website biến mất khỏi Google nhiều tuần.
- [!] Để sót API Key chế độ Test/Sandbox của cổng thanh toán hoặc gửi OTP khiến người dùng thật không thanh toán được.
- [!] Go-Live vào tối Thứ 6 hoặc trước kỳ nghỉ lễ dài ngày khi đội kỹ thuật không có mặt đầy đủ để xử lý sự cố.

### Checklist đầu ra bắt buộc
- [ ] Bảng kiểm duyệt Production Readiness (Security, Data/Backup, Observability, Quality) đã ký xác nhận.
- [ ] Xác nhận 0 lỗi Blocker và toàn bộ biến môi trường/API Key đang ở chế độ Live.
- [ ] Kênh cảnh báo Zalo/Telegram và trang theo dõi lỗi hoạt động bình thường.
- [ ] Danh sách phân công trực chiến 24 giờ đầu sau Go-Live và lệnh Rollback sẵn sàng.
