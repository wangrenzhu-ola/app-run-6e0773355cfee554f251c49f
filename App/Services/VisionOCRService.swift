import UIKit
import Vision

final class VisionOCRService {
    enum OCRError: LocalizedError {
        case invalidImage
        case noText

        var errorDescription: String? {
            switch self {
            case .invalidImage: return "无法读取所选图片。"
            case .noText: return "图片中没有识别到文字，您仍可粘贴或手动输入。"
            }
        }
    }

    func recognize(images: [UIImage], completion: @escaping (Result<[String], Error>) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            var results: [String] = []
            for image in images {
                guard let cgImage = image.cgImage else {
                    DispatchQueue.main.async { completion(.failure(OCRError.invalidImage)) }
                    return
                }
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.recognitionLanguages = ["zh-Hans", "en-US"]
                request.usesLanguageCorrection = true
                do {
                    try VNImageRequestHandler(cgImage: cgImage).perform([request])
                    let text = (request.results ?? [])
                        .compactMap { $0.topCandidates(1).first?.string }
                        .joined(separator: "\n")
                    if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        results.append(text)
                    }
                } catch {
                    DispatchQueue.main.async { completion(.failure(error)) }
                    return
                }
            }
            DispatchQueue.main.async {
                results.isEmpty ? completion(.failure(OCRError.noText)) : completion(.success(results))
            }
        }
    }
}

