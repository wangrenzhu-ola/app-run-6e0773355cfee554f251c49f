import Foundation

final class KimiActionService {
    enum KimiError: LocalizedError {
        case missingKey
        case invalidResponse
        case serviceMessage(String)

        var errorDescription: String? {
            switch self {
            case .missingKey: return "尚未配置 Kimi 密钥，请使用手动建卡或在设置中配置。"
            case .invalidResponse: return "Kimi 返回内容无法核对，请保留识别文本并手动建卡。"
            case .serviceMessage(let message): return "Kimi 暂不可用：\(message)"
            }
        }
    }

    private struct RequestBody: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }
        let model = "moonshot-v1-8k"
        let messages: [Message]
        let temperature = 0.1
        let response_format = ["type": "json_object"]
    }

    private struct APIResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String }
            let message: Message
        }
        let choices: [Choice]
    }

    private struct ParsedResponse: Decodable {
        struct Item: Decodable {
            let title: String
            let dueDate: String?
            let items: [String]?
            let confidence: Double?
        }
        let actions: [Item]
    }

    func propose(
        minimalText: String,
        childName: String,
        assignee: String,
        sourceID: UUID,
        apiKey: String,
        completion: @escaping (Result<[ActionCard], Error>) -> Void
    ) {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            completion(.failure(KimiError.missingKey))
            return
        }
        let instruction = """
        你是校讯行动提取器。只根据用户提供的校讯文字输出 JSON，不补造学校、孩子或日期。
        输出格式：{"actions":[{"title":"事项","dueDate":"ISO8601 或 null","items":["物品"],"confidence":0.0}]}
        识别延期、取消、否定词时保留在 title 中，供用户裁决。校讯文字：
        \(minimalText)
        """
        let body = RequestBody(messages: [
            .init(role: "system", content: "输出可编辑提议，不执行写入，不声称已确认。"),
            .init(role: "user", content: instruction)
        ])
        guard let url = URL(string: "https://api.moonshot.cn/v1/chat/completions") else {
            completion(.failure(KimiError.invalidResponse))
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30
        request.httpBody = try? JSONEncoder().encode(body)

        URLSession.shared.dataTask(with: request) { data, response, error in
            let result: Result<[ActionCard], Error>
            if let error {
                result = .failure(KimiError.serviceMessage(error.localizedDescription))
            } else if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                result = .failure(KimiError.serviceMessage("HTTP \(http.statusCode)"))
            } else if
                let data,
                let api = try? JSONDecoder().decode(APIResponse.self, from: data),
                let content = api.choices.first?.message.content,
                let contentData = content.data(using: .utf8),
                let parsed = try? JSONDecoder().decode(ParsedResponse.self, from: contentData)
            {
                let formatter = ISO8601DateFormatter()
                let cards = parsed.actions.map {
                    ActionCard(
                        childName: childName,
                        title: $0.title,
                        dueDate: $0.dueDate.flatMap { formatter.date(from: $0) },
                        items: $0.items ?? [],
                        assignee: assignee,
                        sourceIDs: [sourceID],
                        confidence: $0.confidence
                    )
                }
                result = cards.isEmpty ? .failure(KimiError.invalidResponse) : .success(cards)
            } else {
                result = .failure(KimiError.invalidResponse)
            }
            DispatchQueue.main.async { completion(result) }
        }.resume()
    }
}
