import SwiftUI

struct VocabularySettingsView: View {
    @AppStorage("vocabulary") private var vocabulary = ""

    var body: some View {
        Form {
            Section {
                TextEditor(text: $vocabulary)
                    .font(.body)
                    .frame(height: 220)
            } header: {
                Text("Từ vựng riêng")
            } footer: {
                Text(
                    "Tên người, dự án, thuật ngữ hay dùng, mỗi dòng một từ. Áp dụng cho lần chép lời sau; "
                        + "với bản ghi cũ, bấm chuột phải rồi chọn Chép lại.")
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }
}
