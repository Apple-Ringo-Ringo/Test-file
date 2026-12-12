import Foundation

struct SavedItem: Identifiable, Codable {
    enum Status: String, Codable {
        case queued
        case resolving
        case downloading
        case muxing
        case done
        case failed

        var label: String {
            switch self {
            case .queued: return "待機中"
            case .resolving: return "URL解決中"
            case .downloading: return "ダウンロード中"
            case .muxing: return "結合中"
            case .done: return "完了"
            case .failed: return "失敗"
            }
        }
    }

    var id = UUID()
    var sourceURL: String
    var title: String?
    var status: Status = .queued
    var message: String?
    var fileName: String?
    var createdAt = Date()
}

@MainActor
final class DownloadQueue: ObservableObject {
    @Published private(set) var items: [SavedItem] = []

    private let extractor: Extractor = PythonExtractor()
    private var processing = false

    private var storeURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("queue.json")
    }

    init() {
        load()
    }

    /// Safari拡張からの受け渡し: offlinesaver://add?url=<encoded>&title=<encoded>
    func handleIncoming(url: URL) {
        guard url.scheme == "offlinesaver", url.host == "add" else { return }
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let query = Dictionary(uniqueKeysWithValues: (components?.queryItems ?? []).compactMap { item in
            item.value.map { (item.name, $0) }
        })
        guard let source = query["url"], !source.isEmpty else { return }
        add(sourceURL: source, title: query["title"])
    }

    /// カスタムURLスキームは他アプリからも呼べるため、対象ドメインを限定する。
    static func isSupportedSource(_ string: String) -> Bool {
        guard let url = URL(string: string),
              url.scheme == "https",
              let host = url.host?.lowercased() else { return false }
        let allowed = ["youtube.com", "www.youtube.com", "m.youtube.com",
                       "music.youtube.com", "youtu.be", "www.youtube-nocookie.com"]
        return allowed.contains(host)
    }

    func add(sourceURL: String, title: String?) {
        guard Self.isSupportedSource(sourceURL) else { return }
        items.insert(SavedItem(sourceURL: sourceURL, title: title), at: 0)
        save()
        processNext()
    }

    func remove(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
        save()
    }

    private func processNext() {
        guard !processing else { return }
        guard let index = items.lastIndex(where: { $0.status == .queued }) else { return }
        processing = true
        let item = items[index]
        Task {
            await process(itemID: item.id)
            processing = false
            processNext()
        }
    }

    private func process(itemID: UUID) async {
        guard let index = items.firstIndex(where: { $0.id == itemID }) else { return }
        let sourceURL = items[index].sourceURL
        update(itemID, status: .resolving, message: nil)
        do {
            let media = try await extractor.resolve(sourceURL: sourceURL, maxHeight: 1080)
            update(itemID, status: .downloading, message: nil, title: media.title)
            let output = try await StreamDownloader.downloadAndMux(media: media)
            update(itemID, status: .done, message: nil, fileName: output.lastPathComponent)
        } catch {
            update(itemID, status: .failed, message: error.localizedDescription)
        }
    }

    private func update(_ id: UUID, status: SavedItem.Status, message: String?,
                        title: String? = nil, fileName: String? = nil) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].status = status
        items[index].message = message
        if let title { items[index].title = title }
        if let fileName { items[index].fileName = fileName }
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: storeURL),
              let decoded = try? JSONDecoder().decode([SavedItem].self, from: data) else { return }
        items = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: storeURL, options: .atomic)
    }
}
