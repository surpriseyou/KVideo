import SwiftUI
import WebKit

@main
struct KVideoMobileApp: App {
    var body: some Scene {
        WindowGroup { ServerScreen() }
    }
}

private struct ServerScreen: View {
    @AppStorage("serverAddress") private var storedServer = ""
    @State private var editing = false
    @State private var draft = ""
    @State private var inputError = false
    @State private var loadError = false
    @State private var reloadID = UUID()

    var body: some View {
        NavigationStack {
            Group {
                if let server = ServerAddress.normalize(storedServer) {
                    MobileWebView(origin: server, failed: $loadError)
                        .id(reloadID)
                        .overlay {
                            if loadError {
                                ContentUnavailableView {
                                    Label("无法打开 KVideo", systemImage: "wifi.exclamationmark")
                                } description: {
                                    Text("请检查服务器地址、手机网络与端口。")
                                } actions: {
                                    Button("重试", action: reload)
                                        .buttonStyle(.borderedProminent)
                                }
                                .background(Color(uiColor: .systemBackground))
                            }
                        }
                } else {
                    ContentUnavailableView {
                        Label("连接 KVideo", systemImage: "play.rectangle")
                    } description: {
                        Text("输入你的 KVideo 地址。同一 Wi-Fi 调试可使用电脑的局域网 HTTP 地址。")
                    } actions: {
                        Button("输入服务器地址", action: openSettings)
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("KVideo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("服务器", action: openSettings)
                }
            }
        }
        .sheet(isPresented: $editing) {
            NavigationStack {
                Form {
                    Section {
                        TextField("http://192.168.1.23:3000", text: $draft)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .accessibilityLabel("服务器地址")
                            .onChange(of: draft) { _, _ in inputError = false }
                            .onSubmit(save)
                        if inputError {
                            Text("请输入有效的 HTTPS 地址，或局域网私有 IPv4 的 HTTP 地址。")
                                .foregroundStyle(.red)
                        }
                    } footer: {
                        Text("仅在可信局域网用 HTTP。请勿在地址中填写账号、密码、查询参数或片段。")
                    }
                }
                .navigationTitle("KVideo 服务器")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("取消") { editing = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("连接", action: save)
                    }
                }
            }
        }
    }

    private func openSettings() {
        draft = storedServer
        inputError = false
        editing = true
    }

    private func save() {
        guard let url = ServerAddress.normalize(draft) else {
            inputError = true
            return
        }
        storedServer = url.absoluteString
        reload()
        editing = false
    }

    private func reload() {
        loadError = false
        reloadID = UUID()
    }
}

private struct MobileWebView: UIViewRepresentable {
    let origin: URL
    @Binding var failed: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(origin: origin, failed: $failed)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true
        web.load(URLRequest(url: origin))
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        let origin: URL
        @Binding var failed: Bool

        init(origin: URL, failed: Binding<Bool>) {
            self.origin = origin
            self._failed = failed
        }

        func webView(_ web: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard action.targetFrame?.isMainFrame != false else { decisionHandler(.allow); return }
            guard let url = action.request.url, ServerAddress.sameOrigin(origin, url) else {
                decisionHandler(.cancel)
                return
            }
            if action.targetFrame == nil {
                decisionHandler(.cancel)
                web.load(action.request)
            } else {
                decisionHandler(.allow)
            }
        }

        func webView(_ web: WKWebView, decidePolicyFor response: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            guard response.isForMainFrame else { decisionHandler(.allow); return }
            guard let url = response.response.url, ServerAddress.sameOrigin(origin, url) else {
                decisionHandler(.cancel)
                failed = true
                return
            }
            decisionHandler(.allow)
        }

        func webView(_ web: WKWebView, didFinish navigation: WKNavigation!) {
            failed = false
        }

        func webView(_ web: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            showError(error)
        }

        func webView(_ web: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            showError(error)
        }

        func webViewWebContentProcessDidTerminate(_ web: WKWebView) {
            failed = true
        }

        private func showError(_ error: Error) {
            let error = error as NSError
            if error.domain != NSURLErrorDomain || error.code != NSURLErrorCancelled { failed = true }
        }
    }
}
