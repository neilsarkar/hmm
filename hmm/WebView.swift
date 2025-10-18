//
//  WebView.swift
//  hmm
//
//  Created by Neil Sarkar on 10/16/25.
//

import SwiftUI
import WebKit

struct WebView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let controller = WKUserContentController()
        config.userContentController = controller
        
        // If you want to post messages from JS: window.webkit.messageHandlers.native.postMessage(...)
        controller.add(context.coordinator, name: "native")
        
        let handler = AppBundleSchemeHandler()
        // Optional: custom scheme to serve local bundled assets (see handler below)
        config.setURLSchemeHandler(handler, forURLScheme: "app")
        context.coordinator.schemeHandler = handler;
        
        // Optional perf bits
        config.allowsAirPlayForMediaPlayback = false
        config.suppressesIncrementalRendering = false
        if #available(iOS 16.4, *) {
            config.defaultWebpagePreferences.allowsContentJavaScript = true
        } else {
            config.preferences.javaScriptEnabled = true
        }
        
        let webView = WKWebView(frame: .zero, configuration: config)
        if #available(iOS 16.4, *) {
            webView.isInspectable = true
        }
        
        webView.isOpaque = true
        webView.backgroundColor = .black
        webView.scrollView.bounces = false
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        
        //    webView.load(URLRequest(url: URL(string: "https://example.com")!))
        //    webView.load(URLRequest(url: URL(string: "https://html-classic.itch.zone/html/14819349-1371302/index.html")!))
        // Load your entry point. If you’re using the custom scheme, keep relative URLs working.
        if let url = URL(string: "app://bundle/dist/index.html") {
//            webView.load(URLRequest(url: URL(string: "https://example.com")!))
//            webView.load(URLRequest(url: URL(string: "https://toodle.gg")!))
//            webView.load(URLRequest(url: URL(string: "https://webgpu.github.io/webgpu-samples/?sample=helloTriangle")!))
            webView.load(URLRequest(url: url))
        } else {
            // Or load a remote URL:
            //       webView.load(URLRequest(url: URL(string: "https://html-classic.itch.zone/html/14819349-1371302/index.html")!))
            fatalError("couldn't make a url out of index.html");
        }
        
        return webView
    }
    
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    
    func makeCoordinator() -> Coordinator { Coordinator() }
    
    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
        var schemeHandler: AppBundleSchemeHandler?

        func userContentController(_ userContentController: WKUserContentController,
                                   didReceive message: WKScriptMessage) {
            if message.name == "native" {
                // Handle messages from JS here
                // print(message.body)
            }
        }
        
        
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            print("WKNav: didStartProvisionalNavigation url=\(webView.url?.absoluteString ?? "nil")")
        }
        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
            print("WKNav: didCommit url=\(webView.url?.absoluteString ?? "nil")")
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            print("WKNav: didFinish url=\(webView.url?.absoluteString ?? "nil")")
        }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            print("WKNav: didFailProvisionalNavigation error=\(error.localizedDescription)")
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            print("WKNav: didFail error=\(error.localizedDescription)")
        }
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            print("WKNav: decidePolicyFor action=\(navigationAction.request.url?.absoluteString ?? "nil")")
            decisionHandler(.allow)
        }
        func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            if let resp = navigationResponse.response as? HTTPURLResponse {
                print("WKNav: response status=\(resp.statusCode) url=\(resp.url?.absoluteString ?? "nil")")
            } else {
                print("WKNav: response url=\(navigationResponse.response.url?.absoluteString ?? "nil")")
            }
            decisionHandler(.allow)
        }
    }
}
