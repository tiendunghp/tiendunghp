import Foundation

struct PlanBlueprint: Identifiable {
    let id: String
    let title: String
    let emoji: String
    let category: String
    let durationWeeks: Int
    let summary: String
    let defaultAnchorNote: String
    let dailyNormalMinutes: Int
    let minimumViableMinutes: Int
    let minimumViableActivity: String
    let builder: (Date) -> ActionPlan
}

enum PlanBlueprintsCatalog {
    static var all: [PlanBlueprint] {
        [
            PlanBlueprint(
                id: "interview",
                title: "Chuẩn bị phỏng vấn việc làm",
                emoji: "💼",
                category: "Sự nghiệp",
                durationWeeks: 4,
                summary: "4 chặng từ chỉnh sửa CV, luyện câu hỏi hành vi đến phỏng vấn thử.",
                defaultAnchorNote: "Chinh phục vị trí mơ ước với thu nhập và môi trường xứng đáng.",
                dailyNormalMinutes: 30,
                minimumViableMinutes: 5,
                minimumViableActivity: "Đọc lại 1 câu hỏi phỏng vấn mẫu trong 5 phút",
                builder: { now in buildInterviewPlan(from: now) }
            ),
            PlanBlueprint(
                id: "moving",
                title: "Chuyển nhà gọn gàng không áp lực",
                emoji: "📦",
                category: "Đời sống",
                durationWeeks: 3,
                summary: "4 chặng có sẵn Nút thắt phụ thuộc giúp không sót hợp đồng, điện nước hay đồ đạc.",
                defaultAnchorNote: "Bắt đầu cuộc sống mới ngăn nắp, nhẹ nhàng và tràn đầy cảm hứng.",
                dailyNormalMinutes: 35,
                minimumViableMinutes: 5,
                minimumViableActivity: "Soạn gọn 1 ngăn tủ hoặc phân loại 5 món đồ",
                builder: { now in buildMovingHousePlan(from: now) }
            ),
            PlanBlueprint(
                id: "saving",
                title: "Tiết kiệm quỹ dự phòng 30 triệu",
                emoji: "💰",
                category: "Tài chính",
                durationWeeks: 12,
                summary: "4 chặng rà soát chi tiêu, cắt khoản rò rỉ và tự động trích quỹ hàng tuần.",
                defaultAnchorNote: "An tâm tài chính, tự chủ trước mọi biến cố và có nền tảng đầu tư.",
                dailyNormalMinutes: 15,
                minimumViableMinutes: 5,
                minimumViableActivity: "Ghi nhanh các khoản chi hôm nay trong 5 phút",
                builder: { now in buildSavingPlan(from: now) }
            ),
            PlanBlueprint(
                id: "new_skill",
                title: "Học kỹ năng mới từ con số 0",
                emoji: "🧠",
                category: "Phát triển bản thân",
                durationWeeks: 6,
                summary: "4 chặng học cốt lõi, thực hành dự án nhỏ và tổng kết thành quả.",
                defaultAnchorNote: "Nâng cấp giá trị bản thân mỗi ngày để mở ra nhiều cơ hội mới.",
                dailyNormalMinutes: 30,
                minimumViableMinutes: 5,
                minimumViableActivity: "Xem 1 bài học ngắn hoặc ôn 3 ghi chú cốt lõi (5p)",
                builder: { now in buildNewSkillPlan(from: now) }
            ),
            PlanBlueprint(
                id: "family_trip",
                title: "Du lịch tự túc cùng gia đình",
                emoji: "🏖️",
                category: "Gia đình",
                durationWeeks: 3,
                summary: "4 chặng đặt vé → đặt phòng → lịch trình → hành lý có liên kết thứ tự chặt chẽ.",
                defaultAnchorNote: "Tận hưởng kỳ nghỉ trọn vẹn, nạp lại năng lượng bên gia đình.",
                dailyNormalMinutes: 20,
                minimumViableMinutes: 5,
                minimumViableActivity: "Lưu 1 quán ngon hoặc điểm tham quan vào danh sách",
                builder: { now in buildTravelPlan(from: now) }
            )
        ]
    }

    private static func day(_ offset: Int, from now: Date) -> Date {
        let cal = Calendar.current
        let d = cal.date(byAdding: .day, value: offset, to: now) ?? now
        return cal.date(bySettingHour: 9, minute: 0, second: 0, of: d) ?? d
    }

    private static func buildInterviewPlan(from now: Date) -> ActionPlan {
        let cvID = UUID()
        let applyID = UUID()
        return ActionPlan(
            title: "Chuẩn bị phỏng vấn việc làm",
            emoji: "💼",
            anchorNote: "Chinh phục vị trí mơ ước với thu nhập và môi trường xứng đáng.",
            createdAt: now,
            targetEndDate: day(28, from: now),
            dailyNormalMinutes: 30,
            minimumViableMinutes: 5,
            minimumViableActivity: "Luyện nói 1 câu giới thiệu bản thân trong 5 phút",
            stages: [
                PlanStage(orderIndex: 0, title: "Chặng 1 • Tuần 1: Hoàn thiện hồ sơ", subtitle: "Nền tảng gây ấn tượng ngay từ vòng lọc CV", steps: [
                    PlanStep(id: cvID, title: "Cập nhật CV nổi bật số liệu thành tích", estimatedMinutes: 30, scheduledDate: day(1, from: now)),
                    PlanStep(id: applyID, title: "Lập danh sách 10 công ty mục tiêu & nộp hồ sơ", estimatedMinutes: 25, scheduledDate: day(3, from: now), dependsOnStepID: cvID),
                    PlanStep(title: "Tối ưu hồ sơ LinkedIn / Portfolio cá nhân", estimatedMinutes: 20, scheduledDate: day(5, from: now))
                ]),
                PlanStage(orderIndex: 1, title: "Chặng 2 • Tuần 2: Luyện chuyên môn cốt lõi", subtitle: "Ôn kiến thức trọng tâm hay được hỏi nhất", steps: [
                    PlanStep(title: "Tổng hợp 15 câu hỏi chuyên môn phổ biến", estimatedMinutes: 30, scheduledDate: day(8, from: now)),
                    PlanStep(title: "Chuẩn bị 3 dự án tâm đắc theo cấu trúc STAR", estimatedMinutes: 25, scheduledDate: day(11, from: now))
                ]),
                PlanStage(orderIndex: 2, title: "Chặng 3 • Tuần 3: Phỏng vấn thử & Tinh chỉnh", subtitle: "Tạo phản xạ tự tin khi đối đáp", steps: [
                    PlanStep(title: "Tự ghi âm trả lời 5 câu hỏi khó & nghe lại", estimatedMinutes: 20, scheduledDate: day(16, from: now)),
                    PlanStep(title: "Nhờ bạn bè phỏng vấn thử 30 phút", estimatedMinutes: 30, scheduledDate: day(19, from: now))
                ]),
                PlanStage(orderIndex: 3, title: "Chặng 4 • Tuần 4: Sẵn sàng tỏa sáng", subtitle: "Hoàn tất chuẩn bị trước ngày phỏng vấn", steps: [
                    PlanStep(title: "Chuẩn bị 3 câu hỏi thông minh hỏi ngược nhà tuyển dụng", estimatedMinutes: 15, scheduledDate: day(23, from: now)),
                    PlanStep(title: "Kiểm tra trang phục, lịch hẹn & nghỉ ngơi sớm", estimatedMinutes: 10, scheduledDate: day(27, from: now))
                ])
            ]
        )
    }

    private static func buildMovingHousePlan(from now: Date) -> ActionPlan {
        let contractID = UUID()
        let truckID = UUID()
        return ActionPlan(
            title: "Chuyển nhà gọn gàng không áp lực",
            emoji: "📦",
            anchorNote: "Bắt đầu cuộc sống mới ngăn nắp, nhẹ nhàng và tràn đầy cảm hứng.",
            createdAt: now,
            targetEndDate: day(21, from: now),
            dailyNormalMinutes: 35,
            minimumViableMinutes: 5,
            minimumViableActivity: "Phân loại gọn 1 kệ đồ trong 5 phút",
            stages: [
                PlanStage(orderIndex: 0, title: "Chặng 1 • Chốt hợp đồng & Thanh lọc đồ", subtitle: "Giảm 30% đồ không dùng trước khi đóng thùng", steps: [
                    PlanStep(id: contractID, title: "Chốt hợp đồng nhà mới & ngày nhận chìa khóa", estimatedMinutes: 20, scheduledDate: day(1, from: now)),
                    PlanStep(title: "Thanh lý / tặng bớt quần áo và đồ ít dùng", estimatedMinutes: 30, scheduledDate: day(3, from: now)),
                    PlanStep(id: truckID, title: "Đặt lịch xe tải chuyển nhà & đội bốc xếp", estimatedMinutes: 15, scheduledDate: day(5, from: now), dependsOnStepID: contractID)
                ]),
                PlanStage(orderIndex: 1, title: "Chặng 2 • Đóng gói thông minh theo phòng", subtitle: "Dán nhãn từng thùng để dỡ đồ siêu nhanh", steps: [
                    PlanStep(title: "Mua thùng carton, băng keo & màng chống sốc", estimatedMinutes: 20, scheduledDate: day(8, from: now)),
                    PlanStep(title: "Đóng gói sách, đồ trang trí & đồ trái mùa", estimatedMinutes: 35, scheduledDate: day(10, from: now)),
                    PlanStep(title: "Chuẩn bị 1 balo đồ thiết yếu dùng trong ngày đầu", estimatedMinutes: 15, scheduledDate: day(13, from: now))
                ]),
                PlanStage(orderIndex: 2, title: "Chặng 3 • Ngày vận chuyển & Chốt điện nước", subtitle: "Di chuyển an toàn đúng lịch", steps: [
                    PlanStep(title: "Chụp chỉ số điện nước nhà cũ & bàn giao", estimatedMinutes: 15, scheduledDate: day(16, from: now), dependsOnStepID: truckID),
                    PlanStep(title: "Kiểm đếm thùng đồ và lắp đặt đồ thiết yếu", estimatedMinutes: 40, scheduledDate: day(17, from: now))
                ]),
                PlanStage(orderIndex: 3, title: "Chặng 4 • Ổn định tổ ấm mới", subtitle: "Sắp xếp hoàn chỉnh và cập nhật địa chỉ", steps: [
                    PlanStep(title: "Lắp mạng Internet & kiểm tra khóa cửa", estimatedMinutes: 20, scheduledDate: day(19, from: now)),
                    PlanStep(title: "Cập nhật địa chỉ giao hàng & đăng ký tạm trú", estimatedMinutes: 15, scheduledDate: day(21, from: now))
                ])
            ]
        )
    }

    private static func buildSavingPlan(from now: Date) -> ActionPlan {
        let auditID = UUID()
        return ActionPlan(
            title: "Tiết kiệm quỹ dự phòng 30 triệu",
            emoji: "💰",
            anchorNote: "An tâm tài chính, tự chủ trước mọi biến cố và có nền tảng đầu tư.",
            createdAt: now,
            targetEndDate: day(84, from: now),
            dailyNormalMinutes: 15,
            minimumViableMinutes: 5,
            minimumViableActivity: "Ghi lại các khoản chi trong ngày (5p)",
            stages: [
                PlanStage(orderIndex: 0, title: "Chặng 1 • Tháng 1: Bịt lỗ hổng chi tiêu", subtitle: "Biết rõ tiền đi đâu trước khi tối ưu", steps: [
                    PlanStep(id: auditID, title: "Thống kê chi tiêu 30 ngày gần nhất", estimatedMinutes: 20, scheduledDate: day(1, from: now)),
                    PlanStep(title: "Hủy các gói đăng ký ít dùng & đặt hạn mức tuần", estimatedMinutes: 15, scheduledDate: day(4, from: now), dependsOnStepID: auditID),
                    PlanStep(title: "Mở sổ tiết kiệm tự động trích 2.5 triệu/tuần", estimatedMinutes: 10, scheduledDate: day(7, from: now))
                ]),
                PlanStage(orderIndex: 1, title: "Chặng 2 • Tháng 2: Tăng tốc mốc 15 triệu", subtitle: "Giữ kỷ luật chi tiêu & tạo thêm thu nhập phụ", steps: [
                    PlanStep(title: "Áp dụng quy tắc chờ 48 giờ trước mọi đơn mua sắm", estimatedMinutes: 10, scheduledDate: day(30, from: now)),
                    PlanStep(title: "Kiểm tra mốc 50% quỹ dự phòng (15 triệu)", estimatedMinutes: 15, scheduledDate: day(45, from: now))
                ]),
                PlanStage(orderIndex: 2, title: "Chặng 3 • Tháng 3: Cán đích 30 triệu", subtitle: "Hoàn tất quỹ khẩn cấp an toàn", steps: [
                    PlanStep(title: "Rà soát dòng tiền tháng cuối & nộp phần còn thiếu", estimatedMinutes: 15, scheduledDate: day(70, from: now)),
                    PlanStep(title: "Đạt mốc 30 triệu & phân bổ kỳ hạn sinh lời", estimatedMinutes: 15, scheduledDate: day(84, from: now))
                ])
            ]
        )
    }

    private static func buildNewSkillPlan(from now: Date) -> ActionPlan {
        let roadmapID = UUID()
        return ActionPlan(
            title: "Học kỹ năng mới từ con số 0",
            emoji: "🧠",
            anchorNote: "Nâng cấp giá trị bản thân mỗi ngày để mở ra nhiều cơ hội mới.",
            createdAt: now,
            targetEndDate: day(42, from: now),
            dailyNormalMinutes: 30,
            minimumViableMinutes: 5,
            minimumViableActivity: "Ôn lại 3 ý cốt lõi trong 5 phút",
            stages: [
                PlanStage(orderIndex: 0, title: "Chặng 1 • Tuần 1: Chọn tài liệu & Học 20% cốt lõi", subtitle: "Tránh lan man bằng lộ trình tinh gọn", steps: [
                    PlanStep(id: roadmapID, title: "Chọn 1 khóa học / giáo trình duy nhất và cài công cụ", estimatedMinutes: 20, scheduledDate: day(1, from: now)),
                    PlanStep(title: "Hoàn thành 3 bài học nền tảng đầu tiên", estimatedMinutes: 30, scheduledDate: day(4, from: now), dependsOnStepID: roadmapID)
                ]),
                PlanStage(orderIndex: 1, title: "Chặng 2 • Tuần 2–3: Thực hành bài tập nhỏ", subtitle: "Học đi đôi với làm thực tế", steps: [
                    PlanStep(title: "Làm 2 bài thực hành ngắn có hướng dẫn", estimatedMinutes: 30, scheduledDate: day(10, from: now)),
                    PlanStep(title: "Tự làm lại 1 bài không xem đáp án", estimatedMinutes: 30, scheduledDate: day(17, from: now))
                ]),
                PlanStage(orderIndex: 2, title: "Chặng 3 • Tuần 4–5: Xây dựng sản phẩm đầu tay", subtitle: "Áp dụng toàn bộ kiến thức vào dự án thật", steps: [
                    PlanStep(title: "Lên khung mini-project ứng dụng kỹ năng mới", estimatedMinutes: 25, scheduledDate: day(24, from: now)),
                    PlanStep(title: "Hoàn thiện 80% sản phẩm mẫu", estimatedMinutes: 40, scheduledDate: day(32, from: now))
                ]),
                PlanStage(orderIndex: 3, title: "Chặng 4 • Tuần 6: Trình bày & Đánh giá", subtitle: "Đóng gói thành quả vào hồ sơ năng lực", steps: [
                    PlanStep(title: "Xin góp ý từ người có kinh nghiệm & chỉnh sửa", estimatedMinutes: 20, scheduledDate: day(38, from: now)),
                    PlanStep(title: "Tổng kết hành trình & chia sẻ sản phẩm đầu tay", estimatedMinutes: 15, scheduledDate: day(42, from: now))
                ])
            ]
        )
    }

    private static func buildTravelPlan(from now: Date) -> ActionPlan {
        let flightID = UUID()
        let hotelID = UUID()
        return ActionPlan(
            title: "Du lịch tự túc cùng gia đình",
            emoji: "🏖️",
            anchorNote: "Tận hưởng kỳ nghỉ trọn vẹn, nạp lại năng lượng bên gia đình.",
            createdAt: now,
            targetEndDate: day(21, from: now),
            dailyNormalMinutes: 20,
            minimumViableMinutes: 5,
            minimumViableActivity: "Lưu 1 địa điểm đẹp vào bản đồ chuyến đi",
            stages: [
                PlanStage(orderIndex: 0, title: "Chặng 1 • Vé & Lưu trú (theo thứ tự)", subtitle: "Đặt vé trước rồi mới chốt phòng & xe", steps: [
                    PlanStep(id: flightID, title: "Đặt vé máy bay / tàu xe khứ hồi", estimatedMinutes: 20, scheduledDate: day(1, from: now)),
                    PlanStep(id: hotelID, title: "Đặt phòng khách sạn / homestay", estimatedMinutes: 20, scheduledDate: day(3, from: now), dependsOnStepID: flightID),
                    PlanStep(title: "Đặt xe đưa đón sân bay & di chuyển nội thành", estimatedMinutes: 10, scheduledDate: day(5, from: now), dependsOnStepID: hotelID)
                ]),
                PlanStage(orderIndex: 1, title: "Chặng 2 • Lịch trình ăn uống & Vui chơi", subtitle: "Chọn lọc điểm đến phù hợp mọi thành viên", steps: [
                    PlanStep(title: "Chốt lịch trình chi tiết từng ngày (Sáng/Chiều/Tối)", estimatedMinutes: 25, scheduledDate: day(10, from: now)),
                    PlanStep(title: "Đặt trước vé tham quan / bàn ăn nổi tiếng", estimatedMinutes: 15, scheduledDate: day(13, from: now))
                ]),
                PlanStage(orderIndex: 2, title: "Chặng 3 • Chuẩn bị hành lý & Khởi hành", subtitle: "Kiểm tra giấy tờ đầy đủ trước ngày đi", steps: [
                    PlanStep(title: "Kiểm tra CCCD/hộ chiếu, thuốc men & sạc dự phòng", estimatedMinutes: 15, scheduledDate: day(19, from: now)),
                    PlanStep(title: "Xếp vali & check-in trực tuyến trước 24 giờ", estimatedMinutes: 20, scheduledDate: day(20, from: now))
                ])
            ]
        )
    }
}

/// On-device Vietnamese AI Plan Generator: turns 1 sentence (e.g. "Tôi muốn chạy bộ được 5km trong 6 tuần tới") into a complete staged ActionPlan!
enum VietnameseAIPlanGenerator {
    static func generate(from rawPrompt: String, referenceDate: Date = Date()) -> ActionPlan {
        let prompt = rawPrompt.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = prompt.lowercased()
        let cal = Calendar.current

        // 1. Detect timeframe in weeks/days/months (e.g., "6 tuần", "2 tháng", "30 ngày")
        var totalDays = 28
        if let weeks = extractNumber(matching: #"(\d{1,2})\s*tuần"#, in: lower) {
            totalDays = max(7, min(180, weeks * 7))
        } else if let months = extractNumber(matching: #"(\d{1,2})\s*tháng"#, in: lower) {
            totalDays = max(14, min(365, months * 30))
        } else if let days = extractNumber(matching: #"(\d{1,3})\s*ngày"#, in: lower) {
            totalDays = max(5, min(365, days))
        }

        let numWeeks = max(2, min(8, Int(round(Double(totalDays) / 7.0))))
        let targetEnd = cal.date(byAdding: .day, value: totalDays, to: referenceDate) ?? referenceDate.addingTimeInterval(Double(totalDays) * 86400)
        let sched: (Double) -> Date = { fraction in
            let offset = max(0, Int(round(Double(totalDays) * fraction)))
            let d = cal.date(byAdding: .day, value: offset, to: referenceDate) ?? referenceDate
            return cal.date(bySettingHour: 9, minute: 0, second: 0, of: d) ?? d
        }

        // 2. Build domain-tailored weekly stages
        if lower.contains("chạy") || lower.contains("km") || lower.contains("giảm cân") || lower.contains("tập gym") {
            let targetKm = extractNumber(matching: #"(\d{1,2})\s*km"#, in: lower) ?? 5
            let stagesCount = max(3, min(6, numWeeks))
            var stages: [PlanStage] = []
            for idx in 0..<stagesCount {
                let fracStart = Double(idx) / Double(stagesCount)
                let fracMid = (Double(idx) + 0.45) / Double(stagesCount)
                let fracEnd = (Double(idx) + 0.85) / Double(stagesCount)
                let kmMark = max(1, Int(round(Double(targetKm) * Double(idx + 1) / Double(stagesCount))))
                let s1ID = UUID()
                let stageTitle: String
                if idx == 0 {
                    stageTitle = "Chặng 1 • Tuần 1: Làm quen & Xây nền tảng"
                } else if idx == stagesCount - 1 {
                    stageTitle = "Chặng \(idx + 1) • Tuần \(idx + 1): Chinh phục mốc \(targetKm)km"
                } else {
                    stageTitle = "Chặng \(idx + 1) • Tuần \(idx + 1): Nâng sức bền lên \(kmMark)km"
                }
                stages.append(PlanStage(
                    orderIndex: idx,
                    title: stageTitle,
                    subtitle: "Tăng dần cự ly an toàn, tránh chấn thương",
                    steps: [
                        PlanStep(id: s1ID, title: idx == 0 ? "Khởi động kỹ & đi bộ nhanh xen chạy nhẹ 15p" : "Buổi 1: Chạy chậm giữ nhịp thở \(max(1, kmMark - 1))km", estimatedMinutes: 20, scheduledDate: sched(fracStart)),
                        PlanStep(title: "Buổi 2: Tập bổ trợ cơ chân & giãn cơ 15p", estimatedMinutes: 15, scheduledDate: sched(fracMid), dependsOnStepID: idx == 0 ? s1ID : nil),
                        PlanStep(title: idx == stagesCount - 1 ? "Buổi về đích: Hoàn thành trọn vẹn \(targetKm)km!" : "Buổi 3: Chạy thử sức bền mốc \(kmMark)km", estimatedMinutes: 25 + idx * 3, scheduledDate: sched(fracEnd))
                    ]
                ))
            }
            return ActionPlan(
                title: cleanGoalTitle(prompt, fallback: "Chạy bộ \(targetKm)km trong \(numWeeks) tuần"),
                emoji: "🏃‍♂️",
                anchorNote: "Rèn thể lực bền bỉ, tinh thần sảng khoái và vượt qua giới hạn bản thân.",
                createdAt: referenceDate,
                targetEndDate: targetEnd,
                dailyNormalMinutes: 30,
                minimumViableMinutes: 5,
                minimumViableActivity: "Giãn cơ và đi bộ nhanh 5 phút để giữ mạch",
                autoFeedEnabled: true,
                isPriority: true,
                stages: stages
            )
        }

        if lower.contains("tiếng anh") || lower.contains("ielts") || lower.contains("toeic") || lower.contains("học") || lower.contains("thi") || lower.contains("đọc sách") {
            let s1ID = UUID()
            return ActionPlan(
                title: cleanGoalTitle(prompt, fallback: "Lộ trình học tập \(numWeeks) tuần"),
                emoji: "📚",
                anchorNote: "Tích lũy kiến thức bền vững mỗi ngày để bứt phá kết quả.",
                createdAt: referenceDate,
                targetEndDate: targetEnd,
                dailyNormalMinutes: 30,
                minimumViableMinutes: 5,
                minimumViableActivity: "Ôn nhanh 5 từ vựng hoặc đọc 2 trang sách (5p)",
                autoFeedEnabled: true,
                isPriority: true,
                stages: [
                    PlanStage(orderIndex: 0, title: "Chặng 1 • Đánh giá đầu vào & Chọn tài liệu", subtitle: "Thiết lập khung học tập không lan man", steps: [
                        PlanStep(id: s1ID, title: "Làm bài kiểm tra ngắn đánh giá trình độ hiện tại", estimatedMinutes: 20, scheduledDate: sched(0.05)),
                        PlanStep(title: "Chọn bộ tài liệu cốt lõi & lập khung giờ học cố định", estimatedMinutes: 15, scheduledDate: sched(0.15), dependsOnStepID: s1ID)
                    ]),
                    PlanStage(orderIndex: 1, title: "Chặng 2 • Nắm chắc kiến thức nền tảng", subtitle: "Xây nền vững vàng trước khi tăng tốc", steps: [
                        PlanStep(title: "Học và ghi chú tóm tắt 3 chủ điểm quan trọng nhất", estimatedMinutes: 30, scheduledDate: sched(0.32)),
                        PlanStep(title: "Luyện bài tập ứng dụng & sửa lỗi sai trọng tâm", estimatedMinutes: 25, scheduledDate: sched(0.46))
                    ]),
                    PlanStage(orderIndex: 2, title: "Chặng 3 • Thực hành tốc độ & Dự án thực tế", subtitle: "Biến kiến thức thành phản xạ tự nhiên", steps: [
                        PlanStep(title: "Luyện đề / thực hành bấm giờ như thật", estimatedMinutes: 35, scheduledDate: sched(0.64)),
                        PlanStep(title: "Tổng hợp sổ tay lỗi hay gặp để tránh lặp lại", estimatedMinutes: 20, scheduledDate: sched(0.76))
                    ]),
                    PlanStage(orderIndex: 3, title: "Chặng 4 • Tổng ôn & Về đích", subtitle: "Tự tin hoàn thành mục tiêu", steps: [
                        PlanStep(title: "Ôn lướt toàn bộ sơ đồ tư duy trọng tâm", estimatedMinutes: 20, scheduledDate: sched(0.90)),
                        PlanStep(title: "Kiểm tra tổng kết & đánh dấu hoàn thành mục tiêu!", estimatedMinutes: 30, scheduledDate: sched(0.98))
                    ])
                ]
            )
        }

        if lower.contains("tiết kiệm") || lower.contains("tiền") || lower.contains("tài chính") {
            var plan = PlanBlueprintsCatalog.all.first(where: { $0.id == "saving" })!.builder(referenceDate)
            plan.title = cleanGoalTitle(prompt, fallback: plan.title)
            plan.targetEndDate = targetEnd
            plan.smartReschedule(from: referenceDate)
            return plan
        }

        if lower.contains("phỏng vấn") || lower.contains("việc làm") || lower.contains("cv") {
            var plan = PlanBlueprintsCatalog.all.first(where: { $0.id == "interview" })!.builder(referenceDate)
            plan.title = cleanGoalTitle(prompt, fallback: plan.title)
            plan.targetEndDate = targetEnd
            plan.smartReschedule(from: referenceDate)
            return plan
        }

        if lower.contains("chuyển nhà") {
            var plan = PlanBlueprintsCatalog.all.first(where: { $0.id == "moving" })!.builder(referenceDate)
            plan.title = cleanGoalTitle(prompt, fallback: plan.title)
            plan.targetEndDate = targetEnd
            plan.smartReschedule(from: referenceDate)
            return plan
        }

        if lower.contains("du lịch") || lower.contains("chuyến đi") {
            var plan = PlanBlueprintsCatalog.all.first(where: { $0.id == "family_trip" })!.builder(referenceDate)
            plan.title = cleanGoalTitle(prompt, fallback: plan.title)
            plan.targetEndDate = targetEnd
            plan.smartReschedule(from: referenceDate)
            return plan
        }

        // Universal smart 4-stage Action Track for any custom Vietnamese goal
        let cleanTitle = cleanGoalTitle(prompt, fallback: "Kế hoạch mới (\(numWeeks) tuần)")
        let step1ID = UUID()
        return ActionPlan(
            title: cleanTitle,
            emoji: "🚀",
            anchorNote: "Biến ý định thành từng bước nhỏ rõ ràng — mỗi ngày tiến thêm một chút.",
            createdAt: referenceDate,
            targetEndDate: targetEnd,
            dailyNormalMinutes: 25,
            minimumViableMinutes: 5,
            minimumViableActivity: "Dành đúng 5 phút cho bước nhỏ nhất để không đứt mạch",
            autoFeedEnabled: true,
            isPriority: true,
            stages: [
                PlanStage(orderIndex: 0, title: "Chặng 1 • Khởi động & Chốt phạm vi", subtitle: "Xác định đích đến và chuẩn bị tài nguyên", steps: [
                    PlanStep(id: step1ID, title: "Gạch ra 3 tiêu chí thành công cho: \(cleanTitle)", estimatedMinutes: 10, scheduledDate: sched(0.05)),
                    PlanStep(title: "Chuẩn bị công cụ, tài liệu và lịch thực hiện", estimatedMinutes: 15, scheduledDate: sched(0.16), dependsOnStepID: step1ID)
                ]),
                PlanStage(orderIndex: 1, title: "Chặng 2 • Thực thi cốt lõi (50% chặng đường)", subtitle: "Tập trung hoàn thành phần quan trọng nhất", steps: [
                    PlanStep(title: "Triển khai phiên làm việc đầu tiên (25 phút)", estimatedMinutes: 25, scheduledDate: sched(0.32)),
                    PlanStep(title: "Hoàn thành bản nháp / cột mốc giữa kỳ", estimatedMinutes: 30, scheduledDate: sched(0.48))
                ]),
                PlanStage(orderIndex: 2, title: "Chặng 3 • Tinh chỉnh & Tăng tốc", subtitle: "Sửa điểm yếu và đẩy nhanh tiến độ", steps: [
                    PlanStep(title: "Rà soát tiến độ và gỡ bỏ các điểm nghẽn", estimatedMinutes: 20, scheduledDate: sched(0.66)),
                    PlanStep(title: "Hoàn thiện các chi tiết quan trọng còn lại", estimatedMinutes: 30, scheduledDate: sched(0.80))
                ]),
                PlanStage(orderIndex: 3, title: "Chặng 4 • Hoàn tất & Tổng kết", subtitle: "Đóng gói kết quả và ăn mừng", steps: [
                    PlanStep(title: "Kiểm tra lần cuối toàn bộ hạng mục", estimatedMinutes: 15, scheduledDate: sched(0.92)),
                    PlanStep(title: "Cán đích mục tiêu & lưu lại bài học kinh nghiệm", estimatedMinutes: 10, scheduledDate: sched(0.99))
                ])
            ]
        )
    }

    private static func extractNumber(matching pattern: String, in text: String) -> Int? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range),
              let swiftRange = Range(match.range(at: 1), in: text) else { return nil }
        return Int(text[swiftRange])
    }

    private static func cleanGoalTitle(_ raw: String, fallback: String) -> String {
        var s = raw
        let prefixes = ["tôi muốn ", "mình muốn ", "hãy lập kế hoạch ", "lập kế hoạch ", "muốn "]
        for p in prefixes {
            if s.lowercased().hasPrefix(p) {
                s = String(s.dropFirst(p.count))
                break
            }
        }
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return fallback }
        return s.prefix(1).uppercased() + s.dropFirst()
    }
}
