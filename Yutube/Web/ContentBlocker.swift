import Foundation
import OSLog
import WebKit

private let log = Logger(subsystem: "com.asadullokhn.yutube", category: "ContentBlocker")

@MainActor
final class ContentBlocker {
    static let shared = ContentBlocker()
    private(set) var compiledRuleList: WKContentRuleList?

    private let identifier = "yutube.blocker.rules.v2"
    private var installInFlight: Task<Void, Never>?

    func installIfNeeded() async {
        if compiledRuleList != nil { return }
        if let inFlight = installInFlight {
            await inFlight.value
            return
        }
        let task = Task<Void, Never> { [weak self] in
            await self?.compile()
        }
        installInFlight = task
        await task.value
        installInFlight = nil
    }

    private func compile() async {
        guard let url = Bundle.main.url(forResource: "blockerList", withExtension: "json") else {
            log.error("blockerList.json missing from bundle")
            return
        }
        guard let json = try? String(contentsOf: url, encoding: .utf8) else {
            log.error("blockerList.json unreadable")
            return
        }
        log.notice("compiling \(json.count, privacy: .public) bytes")

        do {
            let list = try await WKContentRuleListStore.default().compileContentRuleList(
                forIdentifier: identifier,
                encodedContentRuleList: json
            )
            self.compiledRuleList = list
            log.notice("compiled OK")
        } catch {
            log.error("compile failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
