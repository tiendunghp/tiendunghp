import SwiftUI
import PhotosUI
import UIKit

enum CaptureMode: String, CaseIterable, Identifiable {
    case nlpVoice = "Nói / Gõ thông minh"
    case ocrScan = "Quét hóa đơn"
    case linkPaste = "Dán liên kết"

    var id: String { rawValue }
}

struct QuickCaptureToolsSheet: View {
    @EnvironmentObject private var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var voiceService = VoiceCaptureService()

    @State var selectedMode: CaptureMode = .nlpVoice
    var autoStartVoice: Bool = false
    @State private var hasAutoStartedVoice: Bool = false
    @State private var nlpInput: String = ""
    @State private var selectedBillPhoto: PhotosPickerItem? = nil
    @State private var isScanning: Bool = false
    @State private var ocrResult: ScannedDocumentResult? = nil

    @State private var linkURLText: String = ""
    @State private var linkTitleText: String = ""

    private var parsedPreview: ParsedVietnameseTask? {
        let trimmed = nlpInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return VietnameseNLPParser.parse(trimmed)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Picker("Chế độ bắt việc", selection: $selectedMode) {
                    ForEach(CaptureMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)

                ScrollView {
                    VStack(spacing: 14) {
                        switch selectedMode {
                        case .nlpVoice:
                            nlpVoiceSection
                        case .ocrScan:
                            ocrSection
                        case .linkPaste:
                            linkCaptureSection
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
            }
            .padding(.top, 8)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Nhắc việc nhanh (LTD)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") {
                        voiceService.stopRecording()
                        dismiss()
                    }
                }
            }
            .onChange(of: voiceService.transcript) { _, newText in
                if !newText.isEmpty {
                    nlpInput = newText
                }
            }
            .onChange(of: selectedBillPhoto) { _, newItem in
                guard let newItem else { return }
                isScanning = true
                Task {
                    defer { isScanning = false }
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let uiImg = UIImage(data: data) {
                        ocrResult = await ReceiptOCRService.recognize(image: uiImg)
                    }
                }
            }
            .onAppear {
                if autoStartVoice && !hasAutoStartedVoice && selectedMode == .nlpVoice {
                    hasAutoStartedVoice = true
                    Task { await voiceService.startRecording() }
                }
            }
            .onDisappear {
                voiceService.stopRecording()
            }
        }
    }

    // MARK: - 1. Vietnamese LTD Voice + Natural Text Capture

    private var nlpVoiceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Nhắc việc nhanh bằng giọng nói & Nhập liệu tiếng Việt (LTD)")
                .font(.subheadline.weight(.bold))

            Text("Gõ hoặc nói tự nhiên bằng tiếng Việt — ứng dụng tự tách ngày giờ, lặp lại, mức năng lượng và lưu lại câu gợi ý đã dùng.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                TextField("VD: Gọi cho mẹ 8h tối mai...", text: $nlpInput, axis: .vertical)
                    .lineLimit(2...4)
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                Button {
                    FeedbackService.shared.gentleTap()
                    voiceService.toggleRecording()
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: voiceService.isRecording ? "stop.circle.fill" : "mic.fill")
                            .font(.title2)
                        Text(voiceService.isRecording ? "Dừng" : "Nói")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(.white)
                    .frame(width: 58, height: 58)
                    .background(voiceService.isRecording ? Color.red : viewModel.preferences.theme.preset.accentColor, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            if let err = voiceService.errorMessage {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }

            // Saved previous user suggestions (LTD history)
            if !viewModel.recentSuggestions.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Gợi ý đã tạo trước đó", systemImage: "clock.arrow.circlepath")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(viewModel.preferences.theme.preset.accentColor)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(viewModel.recentSuggestions, id: \.self) { saved in
                                HStack(spacing: 5) {
                                    Button(saved) {
                                        nlpInput = saved
                                    }
                                    .font(.caption2.weight(.semibold))
                                    .buttonStyle(.plain)

                                    Button {
                                        viewModel.removeRecentSuggestion(saved)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                            }
                        }
                    }
                }
            } else {
                // Quick example chips when user hasn't saved any history yet
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach([
                            "Gọi cho mẹ 8h tối mai",
                            "Đóng tiền điện mùng 5 hàng tháng",
                            "Nghe bài nói tiếng Anh khi đeo tai nghe",
                            "Tưới cây khi về đến nhà"
                        ], id: \.self) { sample in
                            Button(sample) {
                                nlpInput = sample
                            }
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            if let parsed = parsedPreview {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Tự động nhận diện:", systemImage: "sparkles")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(viewModel.preferences.theme.preset.accentColor)

                    Text(parsed.title)
                        .font(.headline)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 6) {
                        Label(parsed.dueDate.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar.badge.clock")
                        Label(parsed.repeatRule.title, systemImage: "repeat")
                        Label(parsed.energyLevel.title, systemImage: parsed.energyLevel.iconName)
                        Label(parsed.contextTrigger == .none ? parsed.contextCategory.title : parsed.contextTrigger.title, systemImage: parsed.contextTrigger.iconName)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    Button {
                        viewModel.createTaskFromNLP(nlpInput)
                        dismiss()
                    } label: {
                        Label("Tạo nhắc việc ngay", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(viewModel.preferences.theme.preset.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    // MARK: - 2. Bill / Handwritten Note OCR

    private var ocrSection: some View {
        let accent = viewModel.preferences.theme.preset.accentColor
        return VStack(alignment: .leading, spacing: 12) {
            Text("Chọn ảnh tờ hóa đơn điện, nước, cước mạng hoặc giấy ghi chú viết tay — ứng dụng tự nhận diện chữ tiếng Việt, số tiền và ngày hạn đóng.")
                .font(.caption)
                .foregroundStyle(.secondary)

            PhotosPicker(selection: $selectedBillPhoto, matching: .images) {
                HStack {
                    Image(systemName: "doc.text.viewfinder")
                        .font(.title2)
                    Text(isScanning ? "Đang quét chữ tiếng Việt..." : "Chọn ảnh hóa đơn / giấy ghi chú")
                        .font(.subheadline.weight(.bold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .foregroundStyle(.white)
            }

            if isScanning {
                ProgressView("Đang nhận diện văn bản...")
                    .frame(maxWidth: .infinity)
                    .padding()
            }

            if let result = ocrResult {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Kết quả quét ảnh")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(result.suggestedTitle)
                        .font(.headline)
                    if let amount = result.amountText {
                        Label("Số tiền phát hiện: \(amount)", systemImage: "dongsign.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                    if let date = result.detectedDueDate {
                        Label("Hạn đóng phát hiện: \(date.formatted(date: .abbreviated, time: .omitted))", systemImage: "calendar")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.indigo)
                    }
                    if !result.recognizedText.isEmpty {
                        Text(result.recognizedText)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(5)
                            .padding(8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }

                    Button {
                        let task = ReminderTask(
                            title: result.suggestedTitle,
                            notes: result.recognizedText,
                            dueDate: result.detectedDueDate ?? Date().addingTimeInterval(24 * 3600),
                            priority: .high,
                            advanceAlerts: viewModel.preferences.defaultAdvanceAlerts,
                            alarmSound: viewModel.preferences.defaultSound,
                            isTimeSensitive: true,
                            snoozeMinutes: viewModel.preferences.defaultSnoozeMinutes,
                            tags: ["Quét hóa đơn"],
                            energyLevel: .quick,
                            estimatedMinutes: 5,
                            contextCategory: .personal
                        )
                        viewModel.upsertTask(task)
                        dismiss()
                    } label: {
                        Label("Tạo nhắc việc từ ảnh quét", systemImage: "bell.badge.fill")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.green, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    // MARK: - 3. Quick Link Capture (Safari / YouTube / Zalo)

    private var linkCaptureSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Lưu nhanh bài viết, video YouTube hoặc liên kết từ Zalo để tối nay xem lại mà không bị quên.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                if let pasted = UIPasteboard.general.string {
                    linkURLText = pasted
                    if linkTitleText.isEmpty {
                        linkTitleText = "Xem lại liên kết đã lưu"
                    }
                    FeedbackService.shared.gentleTap()
                }
            } label: {
                Label("Dán nhanh từ bộ nhớ tạm", systemImage: "doc.on.clipboard")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(viewModel.preferences.theme.preset.accentColor.opacity(0.15), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(viewModel.preferences.theme.preset.accentColor)
            }
            .buttonStyle(.plain)

            TextField("Tiêu đề ghi nhớ (VD: Xem video hướng dẫn tối nay)", text: $linkTitleText)
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            TextField("Đường dẫn (https://...)", text: $linkURLText)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            Button {
                let cal = Calendar.current
                let tonight = cal.date(bySettingHour: 20, minute: 30, second: 0, of: Date()) ?? Date().addingTimeInterval(3600)
                let due = tonight > Date() ? tonight : Date().addingTimeInterval(3600)
                let task = ReminderTask(
                    title: linkTitleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Xem lại liên kết đã lưu" : linkTitleText.trimmingCharacters(in: .whitespacesAndNewlines),
                    notes: linkURLText.trimmingCharacters(in: .whitespacesAndNewlines),
                    dueDate: due,
                    priority: .medium,
                    advanceAlerts: [.fifteenMinutes],
                    alarmSound: viewModel.preferences.defaultSound,
                    tags: ["Liên kết"],
                    energyLevel: .quick,
                    estimatedMinutes: 10,
                    contextCategory: .personal,
                    attachedURL: linkURLText.trimmingCharacters(in: .whitespacesAndNewlines)
                )
                viewModel.upsertTask(task)
                dismiss()
            } label: {
                Label("Lưu để tối nay xem lại (20:30)", systemImage: "bookmark.fill")
                    .font(.subheadline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(viewModel.preferences.theme.preset.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .foregroundStyle(.white)
            }
            .disabled(linkURLText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .buttonStyle(.plain)
        }
    }
}
