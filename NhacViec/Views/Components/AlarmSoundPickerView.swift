import SwiftUI

struct AlarmSoundPickerView: View {
    @Binding var selectedSound: AlarmSoundOption
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                ForEach(AlarmSoundOption.allCases) { option in
                    HStack(spacing: 12) {
                        Button {
                            selectedSound = option
                            NotificationManager.shared.previewSound(option)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: selectedSound == option ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selectedSound == option ? Color.indigo : Color.secondary)
                                    .font(.title3)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(option.title)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(.primary)
                                    Text(option.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button {
                            NotificationManager.shared.previewSound(option)
                        } label: {
                            Image(systemName: "speaker.wave.2.fill")
                                .font(.subheadline)
                                .foregroundStyle(.indigo)
                                .padding(8)
                                .background(Color.indigo.opacity(0.12), in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Nghe thử \(option.title)")
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text("Chọn kiểu chuông báo hạn")
            } footer: {
                Text("Chạm vào biểu tượng loa để nghe thử. Chuông tùy chỉnh sẽ vang ngay cả khi màn hình khóa.")
            }
        }
        .navigationTitle("Âm thanh chuông")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            NotificationManager.shared.stopPreview()
        }
    }
}
