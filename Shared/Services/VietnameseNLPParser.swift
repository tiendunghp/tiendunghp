import Foundation

struct ParsedVietnameseTask: Equatable {
    var title: String
    var dueDate: Date
    var repeatRule: RepeatRule
    var priority: TaskPriority
    var energyLevel: EnergyLevel
    var estimatedMinutes: Int
    var contextCategory: ContextCategory
    var contextTrigger: ContextTrigger
    var attachedURL: String?
}

enum VietnameseNLPParser {
    static func parse(_ rawInput: String, referenceDate: Date = Date(), calendar: Calendar = .current) -> ParsedVietnameseTask {
        var working = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = working.lowercased()

        // 1. Extract URL if present
        var attachedURL: String?
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
            let range = NSRange(working.startIndex..., in: working)
            if let match = detector.firstMatch(in: working, options: [], range: range),
               let url = match.url,
               let swiftRange = Range(match.range, in: working) {
                attachedURL = url.absoluteString
                working.removeSubrange(swiftRange)
            }
        }

        // 2. Detect Priority
        var priority: TaskPriority = .medium
        if lower.contains("khẩn cấp") || lower.contains("gấp") || lower.contains("ngay lập tức") {
            priority = .urgent
        } else if lower.contains("quan trọng") || lower.contains("ưu tiên") || lower.contains("hạn chót") {
            priority = .high
        }

        // 3. Detect Repeat Rule
        var repeatRule: RepeatRule = .none
        if lower.contains("hàng ngày") || lower.contains("mỗi ngày") || lower.contains("mỗi sáng") || lower.contains("mỗi tối") {
            repeatRule = .daily
        } else if lower.contains("hàng tuần") || lower.contains("mỗi tuần") {
            repeatRule = .weekly
        } else if lower.contains("hàng tháng") || lower.contains("mỗi tháng") {
            repeatRule = .monthly
        }

        // 4. Detect Context Trigger (AirPods / Arriving Home)
        var trigger: ContextTrigger = .none
        if lower.contains("airpods") || lower.contains("tai nghe") || lower.contains("nghe podcast") {
            trigger = .airpodsConnected
        } else if lower.contains("về đến nhà") || lower.contains("về nhà") || lower.contains("wi-fi nhà") || lower.contains("wifi nhà") {
            trigger = .arrivingHome
        }

        // 5. Detect Context Category (Work vs Personal)
        var category: ContextCategory = .personal
        let workKeywords = ["báo cáo", "họp", "sếp", "dự án", "khách hàng", "công ty", "thuyết trình", "hợp đồng", "công việc", "gửi mail"]
        if workKeywords.contains(where: { lower.contains($0) }) {
            category = .work
        }

        // 6. Detect Estimated Duration & Energy Level
        var estimatedMinutes = 15
        if let durMatch = firstRegexMatch(in: lower, pattern: #"(\d+)\s*(phút|p\b)"#),
           let mins = Int(durMatch[1]), mins > 0, mins <= 240 {
            estimatedMinutes = mins
        } else if let hrMatch = firstRegexMatch(in: lower, pattern: #"(\d+)\s*(tiếng|giờ)\b"#),
                  !lower.contains("hôm") && !lower.contains("mai") && !lower.contains("lúc"),
                  let hrs = Int(hrMatch[1]), hrs > 0, hrs <= 6 {
            estimatedMinutes = hrs * 60
        }

        let energyLevel: EnergyLevel
        if estimatedMinutes <= 5 || lower.contains("nhanh") || lower.contains("gọi ") || lower.contains("uống ") || lower.contains("nhắn ") {
            energyLevel = .quick
            if estimatedMinutes > 10 { estimatedMinutes = 5 }
        } else if estimatedMinutes >= 45 || lower.contains("thuyết trình") || lower.contains("báo cáo") || lower.contains("học ") || lower.contains("lập kế hoạch") || lower.contains("tập trung") {
            energyLevel = .deep
            if estimatedMinutes < 30 { estimatedMinutes = 45 }
        } else {
            energyLevel = .medium
        }

        // 7. Parse Date & Time
        var targetDate = referenceDate.addingTimeInterval(3600)
        var explicitHour: Int?
        var explicitMinute: Int = 0
        var hasExplicitDay = false

        // Day of month: "mùng 5", "ngày 15", "15/03"
        if let dayMonthMatch = firstRegexMatch(in: lower, pattern: #"(\d{1,2})/(\d{1,2})"#),
           let d = Int(dayMonthMatch[1]), let m = Int(dayMonthMatch[2]),
           (1...31).contains(d), (1...12).contains(m) {
            var comps = calendar.dateComponents([.year], from: referenceDate)
            comps.month = m
            comps.day = d
            comps.hour = 9
            comps.minute = 0
            if let candidate = calendar.date(from: comps) {
                targetDate = candidate < referenceDate
                    ? (calendar.date(byAdding: .year, value: 1, to: candidate) ?? candidate)
                    : candidate
                hasExplicitDay = true
            }
        } else if let mungMatch = firstRegexMatch(in: lower, pattern: #"(?:mùng|mồng|ngày)\s*(\d{1,2})\b"#),
                  let d = Int(mungMatch[1]), (1...31).contains(d) {
            var comps = calendar.dateComponents([.year, .month], from: referenceDate)
            comps.day = d
            comps.hour = 9
            comps.minute = 0
            if let candidate = calendar.date(from: comps) {
                targetDate = candidate < referenceDate
                    ? (calendar.date(byAdding: .month, value: 1, to: candidate) ?? candidate)
                    : candidate
                hasExplicitDay = true
            }
        } else if lower.contains("ngày kia") || lower.contains("mốt") {
            targetDate = calendar.date(byAdding: .day, value: 2, to: referenceDate) ?? targetDate
            hasExplicitDay = true
        } else if lower.contains("ngày mai") || lower.contains("tối mai") || lower.contains("sáng mai") || lower.contains("chiều mai") || lower.contains("trưa mai") || lower.hasSuffix(" mai") {
            targetDate = calendar.date(byAdding: .day, value: 1, to: referenceDate) ?? targetDate
            hasExplicitDay = true
        } else if lower.contains("hôm nay") || lower.contains("tối nay") || lower.contains("chiều nay") || lower.contains("trưa nay") || lower.contains("sáng nay") {
            targetDate = referenceDate
            hasExplicitDay = true
        } else if lower.contains("cuối tuần") {
            targetDate = nextWeekday(7, from: referenceDate, calendar: calendar) // Saturday
            hasExplicitDay = true
        } else if let weekday = detectVietnameseWeekday(in: lower) {
            targetDate = nextWeekday(weekday, from: referenceDate, calendar: calendar)
            hasExplicitDay = true
        }

        // Relative offset: "sau 30 phút", "15 phút nữa"
        if let relMin = firstRegexMatch(in: lower, pattern: #"(?:sau\s*(\d+)\s*(?:phút|p)|(\d+)\s*(?:phút|p)\s*nữa)"#) {
            let mins = Int(relMin[1].isEmpty ? relMin[2] : relMin[1]) ?? 15
            targetDate = referenceDate.addingTimeInterval(TimeInterval(mins * 60))
        } else {
            // Explicit time: "8h30", "14:30", "8 giờ tối", "7h sáng"
            if let timeMatch = firstRegexMatch(in: lower, pattern: #"(\d{1,2})\s*(?:h|g|:|giờ)\s*(\d{1,2})?"#),
               let rawH = Int(timeMatch[1]), (0...23).contains(rawH) {
                var h = rawH
                let m = Int(timeMatch[2]) ?? 0
                if (lower.contains("tối") || lower.contains("đêm") || lower.contains("chiều")) && h >= 1 && h <= 11 {
                    h += 12
                } else if lower.contains("trưa") && h >= 1 && h <= 5 {
                    h += 12
                }
                explicitHour = h
                explicitMinute = min(59, max(0, m))
            } else if lower.contains("sáng") {
                explicitHour = 8
            } else if lower.contains("trưa") {
                explicitHour = 12
            } else if lower.contains("chiều") {
                explicitHour = 15
            } else if lower.contains("tối") {
                explicitHour = 20
            }

            if let hour = explicitHour {
                if let built = calendar.date(bySettingHour: hour, minute: explicitMinute, second: 0, of: targetDate) {
                    if !hasExplicitDay && built <= referenceDate {
                        targetDate = calendar.date(byAdding: .day, value: 1, to: built) ?? built
                    } else {
                        targetDate = built
                    }
                }
            } else if hasExplicitDay {
                targetDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: targetDate) ?? targetDate
            }
        }

        // 8. Clean up parsed time/repeat tokens from title so it reads crisply
        let stripPatterns = [
            #"(?i)\b(lúc\s*)?\d{1,2}\s*(h|g|:|giờ)\s*\d{0,2}\b"#,
            #"(?i)\b(sáng|trưa|chiều|tối|đêm)\s*(nay|mai)?\b"#,
            #"(?i)\b(hôm nay|ngày mai|ngày kia|cuối tuần này|cuối tuần)\b"#,
            #"(?i)\b(thứ\s*[2-7]|chủ nhật|cn)\b"#,
            #"(?i)\b(mùng|mồng|ngày)\s*\d{1,2}\b"#,
            #"(?i)\b\d{1,2}/\d{1,2}\b"#,
            #"(?i)\b(hàng ngày|mỗi ngày|hàng tuần|mỗi tuần|hàng tháng|mỗi tháng|mỗi sáng|mỗi tối)\b"#,
            #"(?i)\b(khi về đến nhà|khi về nhà|khi đeo tai nghe|khi kết nối airpods)\b"#,
            #"(?i)\b(khẩn cấp|gấp:?)(\s|$)"#
        ]
        var cleanTitle = working
        for pat in stripPatterns {
            if let regex = try? NSRegularExpression(pattern: pat) {
                let range = NSRange(cleanTitle.startIndex..., in: cleanTitle)
                cleanTitle = regex.stringByReplacingMatches(in: cleanTitle, range: range, withTemplate: " ")
            }
        }
        cleanTitle = cleanTitle
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: ",-:;")))

        if cleanTitle.isEmpty {
            cleanTitle = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let first = cleanTitle.first {
            cleanTitle = first.uppercased() + cleanTitle.dropFirst()
        }

        return ParsedVietnameseTask(
            title: cleanTitle,
            dueDate: targetDate,
            repeatRule: repeatRule,
            priority: priority,
            energyLevel: energyLevel,
            estimatedMinutes: estimatedMinutes,
            contextCategory: category,
            contextTrigger: trigger,
            attachedURL: attachedURL
        )
    }

    private static func detectVietnameseWeekday(in lower: String) -> Int? {
        if lower.contains("chủ nhật") { return 1 }
        if lower.contains("thứ 2") || lower.contains("thứ hai") { return 2 }
        if lower.contains("thứ 3") || lower.contains("thứ ba") { return 3 }
        if lower.contains("thứ 4") || lower.contains("thứ tư") { return 4 }
        if lower.contains("thứ 5") || lower.contains("thứ năm") { return 5 }
        if lower.contains("thứ 6") || lower.contains("thứ sáu") { return 6 }
        if lower.contains("thứ 7") || lower.contains("thứ bảy") { return 7 }
        return nil
    }

    private static func nextWeekday(_ weekday: Int, from date: Date, calendar: Calendar) -> Date {
        let comps = DateComponents(weekday: weekday)
        return calendar.nextDate(after: date, matching: comps, matchingPolicy: .nextTime)
            ?? date.addingTimeInterval(86400)
    }

    private static func firstRegexMatch(in text: String, pattern: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range) else { return nil }
        return (0..<match.numberOfRanges).map { idx in
            let r = match.range(at: idx)
            guard r.location != NSNotFound, let swiftRange = Range(r, in: text) else { return "" }
            return String(text[swiftRange])
        }
    }
}
