import Foundation

enum SmartTaskBreakdownEngine {
    static func generateSteps(for task: ReminderTask) -> [TaskSubstep] {
        let text = "\(task.title) \(task.notes)".lowercased()

        if text.contains("slide") || text.contains("thuyết trình") || text.contains("trình chiếu") {
            return [
                TaskSubstep(title: "Mở mẫu trình chiếu và ghi tên tiêu đề trang bìa", estimatedMinutes: 5),
                TaskSubstep(title: "Gạch nhanh 3 ý chính quan trọng nhất cần truyền đạt", estimatedMinutes: 8),
                TaskSubstep(title: "Tìm 2–3 hình ảnh hoặc biểu đồ minh họa", estimatedMinutes: 10),
                TaskSubstep(title: "Điền nội dung ngắn gọn cho từng trang", estimatedMinutes: 10),
                TaskSubstep(title: "Đọc lướt lại một lượt và chỉnh lỗi chính tả", estimatedMinutes: 5)
            ]
        }

        if text.contains("báo cáo") || text.contains("tổng kết") || text.contains("kpi") {
            return [
                TaskSubstep(title: "Mở file báo cáo mẫu kỳ trước để lấy bố cục", estimatedMinutes: 5),
                TaskSubstep(title: "Thu thập 3–5 con số chính cần cập nhật", estimatedMinutes: 10),
                TaskSubstep(title: "Viết phần tóm tắt kết quả nổi bật trong 5 dòng", estimatedMinutes: 8),
                TaskSubstep(title: "Liệt kê việc tồn đọng và kế hoạch tiếp theo", estimatedMinutes: 7),
                TaskSubstep(title: "Kiểm tra lại định dạng và gửi đi", estimatedMinutes: 5)
            ]
        }

        if text.contains("hóa đơn") || text.contains("đóng tiền") || text.contains("thanh toán") || text.contains("ngân hàng") {
            return [
                TaskSubstep(title: "Kiểm tra số tiền và mã khách hàng trên hóa đơn", estimatedMinutes: 3),
                TaskSubstep(title: "Mở ứng dụng ngân hàng và kiểm tra số dư", estimatedMinutes: 2),
                TaskSubstep(title: "Thực hiện chuyển khoản thanh toán", estimatedMinutes: 3),
                TaskSubstep(title: "Chụp màn hình biên lai lưu lại để đối chiếu", estimatedMinutes: 2)
            ]
        }

        if text.contains("học") || text.contains("ôn thi") || text.contains("đọc sách") || text.contains("tiếng anh") {
            return [
                TaskSubstep(title: "Dọn gọn bàn học và để điện thoại chế độ im lặng", estimatedMinutes: 3),
                TaskSubstep(title: "Đọc lướt mục lục hoặc xem lại bài cũ trong 5 phút", estimatedMinutes: 5),
                TaskSubstep(title: "Tập trung học 1 phần nhỏ nhất (10 phút)", estimatedMinutes: 10),
                TaskSubstep(title: "Ghi lại 3 ý vừa nhớ bằng lời của mình", estimatedMinutes: 5)
            ]
        }

        if text.contains("dọn") || text.contains("vệ sinh") || text.contains("nhà") || text.contains("giặt") {
            return [
                TaskSubstep(title: "Bật một bản nhạc yêu thích để lấy cảm hứng", estimatedMinutes: 2),
                TaskSubstep(title: "Thu gom rác và đồ không dùng trong 5 phút", estimatedMinutes: 5),
                TaskSubstep(title: "Xếp gọn khu vực nhỏ nhất trước (bàn hoặc góc phòng)", estimatedMinutes: 8),
                TaskSubstep(title: "Lau bề mặt chính và hoàn tất", estimatedMinutes: 5)
            ]
        }

        if text.contains("họp") || text.contains("kế hoạch") || text.contains("dự án") {
            return [
                TaskSubstep(title: "Ghi ra mục tiêu duy nhất cần đạt sau buổi làm việc", estimatedMinutes: 5),
                TaskSubstep(title: "Liệt kê 3 câu hỏi hoặc quyết định cần chốt", estimatedMinutes: 7),
                TaskSubstep(title: "Chuẩn bị sẵn tài liệu hoặc liên kết liên quan", estimatedMinutes: 8),
                TaskSubstep(title: "Gửi trước nội dung ngắn cho mọi người liên quan", estimatedMinutes: 5)
            ]
        }

        return [
            TaskSubstep(title: "Chuẩn bị đúng tài liệu/dụng cụ cần thiết (không làm gì khác)", estimatedMinutes: 5),
            TaskSubstep(title: "Bắt đầu bước đầu tiên dễ nhất trong đúng 5 phút", estimatedMinutes: 5),
            TaskSubstep(title: "Hoàn thành phần lõi chính của: \(task.title)", estimatedMinutes: 10),
            TaskSubstep(title: "Kiểm tra nhanh một lượt và đánh dấu hoàn thành", estimatedMinutes: 5)
        ]
    }
}
