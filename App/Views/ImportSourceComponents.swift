import SwiftUI

struct ImportHeader: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("先看原文，再接行动")
                .font(.system(.title2, design: .rounded).weight(.bold))
                .foregroundColor(RelayTheme.ink)
            Text("截图只在设备上识别。任何云端提议都会先征求同意，并在保存前交给您逐项核对。")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct SourceInputSection: View {
    @Binding var draftText: String
    let isRecognizing: Bool
    let onPickImages: () -> Void
    let onSaveText: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("校讯来源", systemImage: "doc.text.magnifyingglass")
                .font(.headline)
            Button(action: onPickImages) {
                HStack {
                    Image(systemName: isRecognizing ? "hourglass" : "photo.on.rectangle.angled")
                    Text(isRecognizing ? "正在本地识别…" : "选择截图（最多 8 张）")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
            }
            .disabled(isRecognizing)
            .accessibilityLabel("选择校讯截图并在本地识别")

            TextEditor(text: $draftText)
                .frame(minHeight: 120)
                .padding(10)
                .background(Color(.tertiarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.secondary.opacity(0.18))
                )
                .accessibilityLabel("粘贴或输入校讯原文")

            Button("保存文字来源", action: onSaveText)
                .buttonStyle(RelaysPrimaryButtonStyle())
                .disabled(draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .relayCard()
    }
}

struct ImportedSourcePicker: View {
    let sources: [NoticeSource]
    @Binding var selectedSourceID: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("已导入来源", systemImage: "square.stack.3d.up")
                .font(.headline)
            Text("多张截图会分别保留。选择一条核对并建卡，提议会绑定对应来源片段。")
                .font(.caption)
                .foregroundColor(.secondary)
            ForEach(Array(sources.enumerated()), id: \.element.id) { index, source in
                Button(action: { selectedSourceID = source.id }) {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: selectedSourceID == source.id ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(selectedSourceID == source.id ? RelayTheme.accent : .secondary)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("来源 \(index + 1)")
                                .font(.subheadline.weight(.semibold))
                            Text(source.editableText)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel("选择来源 \(index + 1)")
            }
        }
        .relayCard()
    }
}

struct SourceReviewSection: View {
    let source: NoticeSource
    let onUpdate: (String) -> Void
    @State private var editableText: String

    init(source: NoticeSource, onUpdate: @escaping (String) -> Void) {
        self.source = source
        self.onUpdate = onUpdate
        _editableText = State(initialValue: source.editableText)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("核对识别文字", systemImage: "text.viewfinder")
                    .font(.headline)
                Spacer()
                Text("仅本地")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(RelayTheme.leaf)
            }
            TextEditor(text: $editableText)
                .frame(minHeight: 130)
                .padding(8)
                .background(RelayTheme.paper.opacity(0.55))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Button("保存修正") {
                onUpdate(editableText)
            }
            .disabled(editableText == source.editableText)
        }
        .relayCard()
    }
}

struct InlineNotice: View {
    let text: String
    let systemImage: String
    let color: Color

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.footnote)
            .foregroundColor(color)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
