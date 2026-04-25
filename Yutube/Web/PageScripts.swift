import Foundation
import WebKit

enum PageScripts {
    // Set Yutube_NO_SCRIPTS=1 in launch env to disable all DOM-modifying scripts (debug only).
    private static var disabled: Bool {
        ProcessInfo.processInfo.environment["Yutube_NO_SCRIPTS"] == "1"
    }

    static var all: [WKUserScript] {
        if disabled { return [] }
        return [
            loadScript(named: "playsinline", injectionTime: .atDocumentStart, mainFrame: true),
            loadScript(named: "hide-shorts", injectionTime: .atDocumentEnd, mainFrame: true),
            loadScript(named: "skip-ad", injectionTime: .atDocumentEnd, mainFrame: true),
            loadScript(named: "disable-autoplay", injectionTime: .atDocumentEnd, mainFrame: true),
            loadScript(named: "detect-watch", injectionTime: .atDocumentEnd, mainFrame: true)
        ].compactMap { $0 }
    }

    private static func loadScript(named name: String, injectionTime: WKUserScriptInjectionTime, mainFrame: Bool) -> WKUserScript? {
        let url = Bundle.main.url(forResource: name, withExtension: "js", subdirectory: "PageScripts")
            ?? Bundle.main.url(forResource: name, withExtension: "js")
        guard let url, let source = try? String(contentsOf: url, encoding: .utf8) else {
            print("Yutube: missing JS resource \(name).js")
            return nil
        }
        return WKUserScript(source: source, injectionTime: injectionTime, forMainFrameOnly: mainFrame)
    }
}
