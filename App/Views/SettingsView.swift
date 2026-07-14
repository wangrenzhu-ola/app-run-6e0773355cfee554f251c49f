import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var caregiverOne = ""
    @State private var caregiverTwo = ""
    @State private var kimiKey = ""
    @State private var showDeleteAlert = false
    @State private var keySaved = false

    private let keychain = KeychainStore()

    var body: some View {
        Form {
            Section(header: Text("家庭接力")) {
                TextField("主要照护者", text: $caregiverOne)
                TextField("另一位照护者", text: $caregiverTwo)
                Button("保存责任人") {
                    store.updateCaregivers([caregiverOne, caregiverTwo])
                }
            }

            Section(
                header: Text("Kimi（可选）"),
                footer: Text("密钥仅保存在此设备的 Keychain。每次发送识别文字前仍会征求同意；不配置也可完整使用本地 OCR 与手动建卡。")
            ) {
                SecureField("API Key", text: $kimiKey)
                    .textContentType(.password)
                Button(keySaved ? "已保存" : "保存到 Keychain") {
                    keychain.write(kimiKey, account: "kimi-api-key")
                    keySaved = true
                }
                Button("移除 Kimi 密钥") {
                    keychain.delete("kimi-api-key")
                    kimiKey = ""
                    keySaved = false
                }
                .foregroundColor(.red)
            }

            Section(header: Text("隐私与权限")) {
                NavigationLink("隐私边界", destination: PrivacyView())
                PermissionSummaryRow(icon: "photo", title: "截图", detail: "通过系统选择器导入，不读取整个相册")
                PermissionSummaryRow(icon: "text.viewfinder", title: "文字识别", detail: "Apple Vision 在设备上处理")
                PermissionSummaryRow(icon: "calendar", title: "日历与提醒", detail: "只在行动卡确认后逐项请求")
            }

            Section(
                header: Text("本地数据"),
                footer: Text("删除后无法恢复；Kimi 密钥需单独移除。")
            ) {
                Button("删除全部本地校讯与行动卡") {
                    showDeleteAlert = true
                }
                .foregroundColor(.red)
            }
        }
        .navigationTitle("设置")
        .onAppear(perform: loadSettings)
        .alert(isPresented: $showDeleteAlert) {
            Alert(
                title: Text("删除全部本地数据？"),
                message: Text("将删除来源片段、行动卡、修订关系和责任状态。"),
                primaryButton: .destructive(Text("删除"), action: store.deleteAllLocalData),
                secondaryButton: .cancel()
            )
        }
    }

    private func loadSettings() {
        caregiverOne = store.snapshot.caregivers.first ?? "我"
        caregiverTwo = store.snapshot.caregivers.dropFirst().first ?? "另一位照护者"
        kimiKey = keychain.read("kimi-api-key")
        keySaved = !kimiKey.isEmpty
    }
}

private struct PermissionSummaryRow: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(RelayTheme.leaf)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                Text(detail)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

private struct PrivacyView: View {
    var body: some View {
        List {
            PrivacyItem(
                title: "您主动选择，应用才处理",
                detail: "应用不连接学校、班级或微信账号，不后台读取群聊。截图和粘贴文字都由您主动导入。"
            )
            PrivacyItem(
                title: "图片留在设备",
                detail: "截图先由 Apple Vision 本地识别。Kimi 路径只会在逐次同意后发送您核对过的最小化文字，不发送整张图片。"
            )
            PrivacyItem(
                title: "AI 不能替您确认",
                detail: "AI 只生成可编辑提议。未确认内容不会进入接力清单，也不能写入系统日历或提醒事项。"
            )
            PrivacyItem(
                title: "责任状态不伪造",
                detail: "已指派、已查看与已完成均由家庭成员手动记录；应用不声称对方已读或学校认可。"
            )
            PrivacyItem(
                title: "您可以本地删除",
                detail: "设置中可删除来源、行动卡与修订轨迹；Kimi 密钥存于 Keychain，可单独移除。"
            )
        }
        .navigationTitle("隐私边界")
    }
}

private struct PrivacyItem: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.headline)
            Text(detail)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 6)
    }
}

