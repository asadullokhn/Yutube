import SwiftUI
import OSLog
@preconcurrency import WebKit

private let log = Logger(subsystem: "com.asadullokhn.yutube", category: "WebView")

struct YouTubeWebView: UIViewRepresentable {
    let url: URL
    var onPageChanged: ((URL) -> Void)? = nil
    var onWatchPage: ((String, String?) -> Void)? = nil
    var bind: ((WKWebView) -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(onPageChanged: onPageChanged, onWatchPage: onWatchPage)
    }

    func makeUIView(context: Context) -> WKWebView {
        log.notice("makeUIView for \(url.absoluteString, privacy: .public)")

        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.defaultWebpagePreferences.preferredContentMode = .mobile

        let userContentController = WKUserContentController()
        let scripts = PageScripts.all
        log.notice("PageScripts loaded: \(scripts.count, privacy: .public)")
        for script in scripts { userContentController.addUserScript(script) }
        userContentController.addUserScript(consoleBridgeScript())
        userContentController.add(context.coordinator, name: "yutube")

        if let list = ContentBlocker.shared.compiledRuleList {
            userContentController.add(list)
            log.notice("Rule list applied synchronously")
        } else {
            log.notice("Rule list NOT yet compiled at WebView creation")
        }
        config.userContentController = userContentController

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.scrollView.contentInsetAdjustmentBehavior = .always
        webView.customUserAgent = WebUserAgent.iPhoneSafari
        log.notice("UA pinned: \(WebUserAgent.iPhoneSafari, privacy: .public)")

        if ContentBlocker.shared.compiledRuleList == nil {
            Task { @MainActor [weak webView] in
                await ContentBlocker.shared.installIfNeeded()
                if let list = ContentBlocker.shared.compiledRuleList, let webView {
                    webView.configuration.userContentController.add(list)
                    log.notice("Rule list applied async; reloading")
                    webView.reload()
                }
            }
        }

        bind?(webView)
        context.coordinator.loadedURL = url
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // Compare against the URL we LAST requested, not webView.url — YouTube redirects
        // www.youtube.com → m.youtube.com so webView.url is never equal to the prop, which
        // would otherwise cause an infinite reload loop on every SwiftUI re-render.
        if context.coordinator.loadedURL != url {
            log.notice("updateUIView reload \(url.absoluteString, privacy: .public)")
            context.coordinator.loadedURL = url
            webView.load(URLRequest(url: url))
        }
    }

    private func consoleBridgeScript() -> WKUserScript {
        let src = """
        (function () {
          ['log','warn','error'].forEach(function(level){
            const orig = console[level];
            console[level] = function(){
              try { window.webkit.messageHandlers.yutube.postMessage({kind:'console', level:level, message:Array.from(arguments).map(a => { try { return typeof a === 'object' ? JSON.stringify(a) : String(a); } catch(e){ return String(a); } }).join(' ')}); } catch(e) {}
              orig && orig.apply(console, arguments);
            };
          });
          window.addEventListener('error', function(e){
            try { window.webkit.messageHandlers.yutube.postMessage({kind:'jsError', message: (e && e.message) || 'unknown', source:(e && e.filename) || '', line:(e && e.lineno) || 0}); } catch(_){}
          });
        })();
        """
        return WKUserScript(source: src, injectionTime: .atDocumentStart, forMainFrameOnly: false)
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        let onPageChanged: ((URL) -> Void)?
        let onWatchPage: ((String, String?) -> Void)?
        var loadedURL: URL?

        init(onPageChanged: ((URL) -> Void)?, onWatchPage: ((String, String?) -> Void)?) {
            self.onPageChanged = onPageChanged
            self.onWatchPage = onWatchPage
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            log.notice("didStart \(webView.url?.absoluteString ?? "?", privacy: .public)")
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            log.notice("didFinish \(webView.url?.absoluteString ?? "?", privacy: .public)")
            if let url = webView.url { onPageChanged?(url) }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            log.error("didFail \(error.localizedDescription, privacy: .public)")
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            log.error("didFailProvisional \(error.localizedDescription, privacy: .public)")
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            log.fault("WebContent process TERMINATED — reloading")
            webView.reload()
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard let url = navigationAction.request.url else { return .allow }
            if url.path.hasPrefix("/shorts/") {
                let id = String(url.path.dropFirst("/shorts/".count)).split(separator: "/").first.map(String.init) ?? ""
                if !id.isEmpty {
                    let rewritten = YouTubeURL.watchURL(videoId: id)
                    webView.load(URLRequest(url: rewritten))
                    return .cancel
                }
            }
            return .allow
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "yutube",
                  let body = message.body as? [String: Any],
                  let kind = body["kind"] as? String else { return }
            switch kind {
            case "watch":
                if let id = body["videoId"] as? String {
                    onWatchPage?(id, body["title"] as? String)
                }
            case "console":
                let level = (body["level"] as? String) ?? "log"
                let msg = (body["message"] as? String) ?? ""
                log.notice("JS \(level, privacy: .public): \(msg, privacy: .public)")
            case "jsError":
                let msg = (body["message"] as? String) ?? ""
                let src = (body["source"] as? String) ?? ""
                let line = (body["line"] as? Int) ?? 0
                log.error("JS error: \(msg, privacy: .public) at \(src, privacy: .public):\(line)")
            default:
                break
            }
        }
    }
}

enum WebUserAgent {
    static let iPhoneSafari = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_2 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.2 Mobile/15E148 Safari/604.1"
}

enum WebPiP {
    static let triggerScript = #"""
    (function () {
      const videos = Array.from(document.querySelectorAll('video'));
      if (!videos.length) return JSON.stringify({ok:false, reason:'no-video'});

      // Pick the candidate with the largest playing video frame.
      const ready = videos.filter(v => v.readyState >= 2);
      const pool = ready.length ? ready : videos;
      const v = pool.slice().sort((a,b) => (b.videoWidth*b.videoHeight) - (a.videoWidth*a.videoHeight))[0];

      try { v.setAttribute('playsinline','true'); v.setAttribute('webkit-playsinline','true'); v.playsInline = true; } catch(e) {}

      const supportsWebkit = typeof v.webkitSupportsPresentationMode === 'function';
      const webkitOK = supportsWebkit && v.webkitSupportsPresentationMode('picture-in-picture');

      // PiP can fail silently if the video hasn't actually played yet; nudge it.
      if (v.paused) { try { v.play(); } catch(e) {} }

      if (webkitOK) {
        try {
          v.webkitSetPresentationMode('picture-in-picture');
          return JSON.stringify({ok:true, method:'webkit', paused:v.paused, w:v.videoWidth, h:v.videoHeight, src:!!v.currentSrc});
        } catch (e) {
          return JSON.stringify({ok:false, reason:'webkit-throw', error:String(e)});
        }
      }

      if (typeof v.requestPictureInPicture === 'function') {
        v.requestPictureInPicture().catch(e => {
          try { window.webkit.messageHandlers.yutube.postMessage({kind:'console', level:'error', message:'pip rejected: ' + (e && e.message)}); } catch(_) {}
        });
        return JSON.stringify({ok:true, method:'standard'});
      }

      return JSON.stringify({ok:false, reason:'unsupported', supportsWebkit:supportsWebkit, webkitOK:webkitOK, paused:v.paused, ready:v.readyState, src:!!v.currentSrc});
    })();
    """#
}
