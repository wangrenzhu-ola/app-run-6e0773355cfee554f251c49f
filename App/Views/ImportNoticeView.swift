import SwiftUI

struct ImportNoticeView: View {
    @EnvironmentObject private var store: AppStore

    @State private var draftText = ""
    @State private var childName = ""
    @State private var title = ""
    @State private var assignee = "我"
    @State private var hasDueDate = false
    @State private var dueDate = Date()
    @State private var selectedSourceID: UUID?
    @State private var isRecognizing = false
    @State private var isRequestingAI = false
    @State private var showPhotoPicker = false
    @State private var showCloudConsent = false
    @State private var localError: String?

    private let ocr = VisionOCRService()
    private let kimi = KimiActionService()
    private let keychain = KeychainStore()

    private var selectedSource: NoticeSource? {
        guard let selectedSourceID else { return nil }
        return store.source(for: selectedSourceID)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ImportHeader()
                SourceInputSection(
                    draftText: $draftText,
                    isRecognizing: isRecognizing,
                    onPickImages: { showPhotoPicker = true },
                    onSaveText: saveTextSource
                )

                if !store.snapshot.sources.isEmpty {
                    ImportedSourcePicker(
                        sources: store.snapshot.sources,
                        selectedSourceID: $selectedSourceID
                    )
                }

                if let source = selectedSource {
                    SourceReviewSection(source: source, onUpdate: updateSource)
                        .id(source.id)
                    ProposalComposerSection(
                        childName: $childName,
                        title: $title,
                        assignee: $assignee,
                        hasDueDate: $hasDueDate,
                        dueDate: $dueDate,
                        caregivers: store.snapshot.caregivers,
                        isRequestingAI: isRequestingAI,
                        onManual: createManualProposal,
                        onAI: { showCloudConsent = true }
                    )
                }

                if !store.proposedCards.isEmpty {
                    ProposalReviewSection()
                }

                if let message = localError ?? store.lastError {
                    InlineNotice(text: message, systemImage: "exclamationmark.triangle", color: RelayTheme.warning)
                }
            }
            .padding(20)
        }
        .background(RelayTheme.paper.opacity(0.45).ignoresSafeArea())
        .navigationTitle("导入校讯")
        .sheet(isPresented: $showPhotoPicker) {
            PhotoPicker(maxSelectionCount: 8, onComplete: recognize)
        }
        .alert(isPresented: $showCloudConsent) {
            Alert(
                title: Text("发送最小化文字给 Kimi？"),
                message: Text("仅发送下方已核对的识别文字，不发送截图、相册、通讯录或群聊凭据。提议仍需您编辑并确认。"),
                primaryButton: .default(Text("同意并提议"), action: requestAIProposals),
                secondaryButton: .cancel(Text("保持本地"))
            )
        }
    }

    private func saveTextSource() {
        guard let source = store.addSource(text: draftText) else { return }
        selectedSourceID = source.id
        draftText = ""
        localError = nil
    }

    private func recognize(_ images: [UIImage]) {
        guard !images.isEmpty else { return }
        isRecognizing = true
        localError = nil
        ocr.recognize(images: images) { result in
            isRecognizing = false
            switch result {
            case .success(let texts):
                var firstImportedSourceID: UUID?
                for text in texts {
                    if let source = store.addSource(text: text) {
                        firstImportedSourceID = firstImportedSourceID ?? source.id
                    }
                }
                selectedSourceID = firstImportedSourceID
                if texts.count > 1 {
                    store.lastMessage = "已保留 \(texts.count) 张截图的独立来源。请逐条选择来源并建立行动提议。"
                }
            case .failure(let error):
                localError = error.localizedDescription
            }
        }
    }

    private func updateSource(_ text: String) {
        guard var source = selectedSource else { return }
        source.editableText = text
        store.updateSource(source)
    }

    private func createManualProposal() {
        guard let source = selectedSource else { return }
        guard !childName.trimmingCharacters(in: .whitespaces).isEmpty else {
            localError = "请填写孩子称呼，避免把事项接给错误的人。"
            return
        }
        store.addManualProposal(
            source: source,
            childName: childName,
            title: title,
            dueDate: hasDueDate ? dueDate : nil,
            assignee: assignee
        )
        title = ""
        localError = nil
    }

    private func requestAIProposals() {
        guard let source = selectedSource else { return }
        guard !childName.trimmingCharacters(in: .whitespaces).isEmpty else {
            localError = "请先填写孩子称呼，再生成提议。"
            return
        }
        isRequestingAI = true
        localError = nil
        kimi.propose(
            minimalText: source.editableText,
            childName: childName,
            assignee: assignee,
            sourceID: source.id,
            apiKey: keychain.read("kimi-api-key")
        ) { result in
            isRequestingAI = false
            switch result {
            case .success(let cards):
                store.addAIProposals(cards)
            case .failure(let error):
                localError = error.localizedDescription
            }
        }
    }
}
