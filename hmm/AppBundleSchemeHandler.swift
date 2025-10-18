//
//  AppBundleSchemeHandler.swift
//  hmm
//
//  Created by Neil Sarkar on 10/16/25.
//

import Foundation
import WebKit
import MobileCoreServices
import UniformTypeIdentifiers

final class AppBundleSchemeHandler: NSObject, WKURLSchemeHandler {
    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url else { return }
        
        // Map app://bundle/... → file in app bundle (e.g., index.html, scripts, textures)
        guard url.scheme == "app" else {return}
        guard url.host() == "bundle" else {return}
        
        func dumpBundle(_ path: String?) {
          let fm = FileManager.default
          let base = path.map { Bundle.main.bundleURL.appendingPathComponent($0) } ?? Bundle.main.bundleURL
          print("BUNDLE LIST at", base.path)
          if let items = try? fm.contentsOfDirectory(atPath: base.path) {
            for i in items { print(" -", i) }
          } else {
            print(" (no access or not a directory)")
          }
        }

        // Quick peeks:
        dumpBundle(nil)          // root of bundle
        dumpBundle("dist")       // is there a 'dist' directory at bundle root?
        dumpBundle("Web")        // did Xcode nest inside 'Web'?
        dumpBundle("Web/dist")   // …is dist actually under Web?
        
        let relative = url.path;
        let parts = relative.split(separator: "/")
        let filename = parts.last.map(String.init) ?? "index.html"
        let subdir = parts.dropLast().joined(separator: "/")
        
        guard let resourceURL = Bundle.main.url(forResource: filename, withExtension: nil, subdirectory: subdir) else {
            send(status: 404, mime: "text/plain", data: Data("Not Found: \(relative) \(subdir) \(filename)".utf8), to: urlSchemeTask)
            return
        }
        
        do {
            let data = try Data(contentsOf: resourceURL)
            let mime = mimeType(for: resourceURL)
            send(status: 200, mime: mime, data: data, to: urlSchemeTask)
        } catch {
            send(status: 500, mime: "text/plain", data: Data("IO error".utf8), to: urlSchemeTask)
        }
    }
    
    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}
    
    private func send(status: Int, mime: String, data: Data, to task: WKURLSchemeTask) {
        let headers = ["Content-Type": mime]
        let response = HTTPURLResponse(url: task.request.url!, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
        task.didReceive(response)
        task.didReceive(data)
        task.didFinish()
    }
    
    private func mimeType(for url: URL) -> String {
        if #available(iOS 14.0, *) {
            if let ut = UTType(filenameExtension: url.pathExtension), let mime = ut.preferredMIMEType {
                return mime
            }
        }
        // Fallbacks
        switch url.pathExtension.lowercased() {
        case "html": return "text/html"
        case "js":   return "text/javascript"
        case "mjs":  return "text/javascript"
        case "css":  return "text/css"
        case "json": return "application/json"
        case "wasm": return "application/wasm"
        case "png":  return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "webp": return "image/webp"
        default:     return "application/octet-stream"
        }
    }
}
