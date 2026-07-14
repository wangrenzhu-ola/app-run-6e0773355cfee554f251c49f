import UIKit
import UniformTypeIdentifiers
import Vision

final class ShareViewController: UIViewController {
    private let statusLabel = UILabel()
    private let activity = UIActivityIndicatorView(style: .medium)

    override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        collectSharedContent()
    }

    private func configureUI() {
        view.backgroundColor = .systemBackground
        statusLabel.text = "正在设备上接收校讯…"
        statusLabel.font = .preferredFont(forTextStyle: .body)
        statusLabel.numberOfLines = 0
        statusLabel.textAlignment = .center
        activity.startAnimating()

        let stack = UIStackView(arrangedSubviews: [activity, statusLabel])
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24)
        ])
    }

    private func collectSharedContent() {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem])?
            .flatMap { $0.attachments ?? [] } ?? []
        guard !providers.isEmpty else {
            finish(message: "没有找到可接收的文字或图片。", texts: [])
            return
        }

        let group = DispatchGroup()
        let lock = NSLock()
        var texts: [String] = []
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                group.enter()
                provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { item, _ in
                    defer { group.leave() }
                    guard let text = item as? String, !text.isEmpty else { return }
                    lock.lock()
                    texts.append(text)
                    lock.unlock()
                }
            } else if provider.canLoadObject(ofClass: UIImage.self) {
                group.enter()
                provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
                    guard let self, let image = object as? UIImage else {
                        group.leave()
                        return
                    }
                    self.recognize(image: image) { text in
                        if let text, !text.isEmpty {
                            lock.lock()
                            texts.append(text)
                            lock.unlock()
                        }
                        group.leave()
                    }
                }
            }
        }
        group.notify(queue: .main) {
            self.finish(
                message: texts.isEmpty ? "没有识别到文字，可在应用内手动输入。" : "已接收到校讯，打开校讯接力继续核对。",
                texts: texts
            )
        }
    }

    private func recognize(image: UIImage, completion: @escaping (String?) -> Void) {
        guard let cgImage = image.cgImage else {
            completion(nil)
            return
        }
        let request = VNRecognizeTextRequest { request, _ in
            let text = (request.results as? [VNRecognizedTextObservation] ?? [])
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n")
            completion(text)
        }
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["zh-Hans", "en-US"]
        DispatchQueue.global(qos: .userInitiated).async {
            try? VNImageRequestHandler(cgImage: cgImage).perform([request])
        }
    }

    private func finish(message: String, texts: [String]) {
        if !texts.isEmpty, let defaults = UserDefaults(suiteName: "group.com.appfactory.schoolrelay") {
            let current = defaults.stringArray(forKey: "pendingNoticeTexts") ?? []
            defaults.set(current + texts, forKey: "pendingNoticeTexts")
        }
        activity.stopAnimating()
        statusLabel.text = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.extensionContext?.completeRequest(returningItems: nil)
        }
    }
}
