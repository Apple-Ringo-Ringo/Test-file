import SafariServices

/// ネイティブメッセージ受け口（v0.1では未使用。受け渡しはURLスキーム）。
/// 将来、拡張側で取得したメタデータを本体と共有する場合に使う。
final class SafariWebExtensionHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {
        let response = NSExtensionItem()
        response.userInfo = [SFExtensionMessageKey: ["ok": true]]
        context.completeRequest(returningItems: [response], completionHandler: nil)
    }
}
