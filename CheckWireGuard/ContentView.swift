import SwiftUI
import WebKit
import CoreLocation

struct ContentView: View {
    @StateObject private var loc = LocationBroker()

    var body: some View {
        VStack(spacing: 0) {
            WebContainer(loc: loc)
            HStack(spacing: 8) {
                Button("Import no location") {
                    NotificationCenter.default.post(name: .importPlain, object: nil)
                }
                .buttonStyle(.borderedProminent)
                Button("Import with location") {
                    NotificationCenter.default.post(name: .importGeo, object: nil)
                }
                .buttonStyle(.bordered)
            }
            .padding(8)
            .background(Color(red: 0.05, green: 0.13, blue: 0.15))
            .foregroundStyle(.white)
        }
        .ignoresSafeArea(edges: .bottom)
        .onAppear { loc.start() }
    }
}

extension Notification.Name {
    static let importPlain = Notification.Name("eu.graphai.checkwireguard.importPlain")
    static let importGeo = Notification.Name("eu.graphai.checkwireguard.importGeo")
}

final class LocationBroker: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let mgr = CLLocationManager()
    override init() {
        super.init()
        mgr.delegate = self
        mgr.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    }
    func start() {
        mgr.requestWhenInUseAuthorization()
        mgr.startUpdatingLocation()
    }
}

struct WebContainer: UIViewRepresentable {
    let loc: LocationBroker

    func makeCoordinator() -> Coord { Coord() }

    func makeUIView(context: Context) -> WKWebView {
        let conf = WKWebViewConfiguration()
        conf.defaultWebpagePreferences.allowsContentJavaScript = true
        conf.websiteDataStore = .default()
        conf.userContentController.add(context.coordinator, name: "CheckWgIos")
        let web = WKWebView(frame: .zero, configuration: conf)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true
        context.coordinator.web = web
        context.coordinator.listen()
        if let url = URL(string: "https://check-wireguard.graphai.eu/") {
            web.load(URLRequest(url: url))
        }
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coord: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        weak var web: WKWebView?
        private let data = "https://wireguard-data.graphai.eu/sign-in.html?next=/import.html?kind=plain"
        private let map = "https://wireguard-map.graphai.eu/sign-in.html?next=/import.html?kind=geo"
        private var pending: String?

        func listen() {
            NotificationCenter.default.addObserver(forName: .importPlain, object: nil, queue: .main) { [weak self] _ in
                self?.open(self?.data)
            }
            NotificationCenter.default.addObserver(forName: .importGeo, object: nil, queue: .main) { [weak self] _ in
                self?.open(self?.map)
            }
        }

        func open(_ s: String?) {
            guard let s, let url = URL(string: s) else { return }
            web?.load(URLRequest(url: url))
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any] else { return }
            let type = body["type"] as? String
            let json = body["json"] as? String
            if type == "importToAnalysis" || type == "saveRun" {
                pending = json
                UserDefaults.standard.set(json, forKey: "pending_import")
            }
            if type == "importToAnalysis" {
                DispatchQueue.main.async { self.open(self.data) }
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            let js = """
            window.CheckWgIos = {
              importToAnalysis: function(json) {
                window.webkit.messageHandlers.CheckWgIos.postMessage({type:'importToAnalysis', json: String(json)});
              },
              saveRun: function(json) {
                window.webkit.messageHandlers.CheckWgIos.postMessage({type:'saveRun', json: String(json)});
              }
            };
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
            if let u = webView.url?.absoluteString, u.contains("wireguard-data.graphai.eu"),
               let raw = pending ?? UserDefaults.standard.string(forKey: "pending_import") {
                let escaped = raw.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "'", with: "\\'")
                webView.evaluateJavaScript("try{localStorage.setItem('wg-import-pending','\(escaped)')}catch(e){}", completionHandler: nil)
            }
        }
    }
}
