// Created by Hamza Ali on 2026-10-20.

import Flutter
import UIKit
import WebKit

#if SWIFT_PACKAGE
// Match the class name used by Flutter's Objective-C plugin registrant.
@objc(FlutterHtmlToPdfPlugin)
#endif
public class SwiftFlutterHtmlToPdfPlugin: NSObject, FlutterPlugin, WKNavigationDelegate {
    private var webView: WKWebView?
    private var pendingResult: FlutterResult?
    private var timeout: DispatchWorkItem?
    private var pageSize = CGSize.zero
    private var pageMargins: [Int] = []

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "flutter_html_to_pdf_plus", binaryMessenger: registrar.messenger())
        registrar.addMethodCallDelegate(SwiftFlutterHtmlToPdfPlugin(), channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        guard call.method == "convertHtmlToPdf" else {
            result(FlutterMethodNotImplemented)
            return
        }
        guard pendingResult == nil else {
            result(FlutterError(code: "conversion_busy", message: "Another PDF is being generated. Please try again.", details: nil))
            return
        }
        guard let arguments = call.arguments as? [String: Any],
              let htmlPath = arguments["htmlFilePath"] as? String,
              let width = arguments["width"] as? Int,
              let height = arguments["height"] as? Int,
              let margins = arguments["margins"] as? [Int],
              margins.count == 4,
              width > 0, height > 0,
              margins.allSatisfy({ $0 >= 0 }),
              Double(margins[0]) + Double(margins[2]) < Double(width),
              Double(margins[1]) + Double(margins[3]) < Double(height) else {
            result(FlutterError(code: "invalid_arguments", message: "Invalid PDF page dimensions or margins.", details: nil))
            return
        }
        guard let hostWindow = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .filter({ $0.activationState == .foregroundActive })
            .flatMap({ $0.windows })
            .first(where: { $0.isKeyWindow }) else {
            result(FlutterError(code: "window_unavailable", message: "Open the app before generating a PDF.", details: nil))
            return
        }
        let htmlContent: String
        do {
            htmlContent = try String(contentsOfFile: htmlPath, encoding: .utf8)
        } catch {
            result(FlutterError(code: "html_read_failed", message: "Could not read the invoice HTML.", details: error.localizedDescription))
            return
        }

        pageSize = CGSize(width: CGFloat(width), height: CGFloat(height))
        pageMargins = margins
        pendingResult = result
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        if #available(iOS 14.0, *) {
            configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        } else {
            configuration.preferences.javaScriptEnabled = false
        }
        let converter = WKWebView(frame: CGRect(origin: .zero, size: pageSize), configuration: configuration)
        converter.isHidden = true
        converter.navigationDelegate = self
        hostWindow.addSubview(converter)
        webView = converter
        let deadline = DispatchWorkItem { [weak self] in
            self?.fail(code: "conversion_timeout", message: "Invoice rendering timed out.")
        }
        timeout = deadline
        DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: deadline)
        converter.loadHTMLString(htmlContent, baseURL: Bundle.main.bundleURL)
    }

    public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard self.webView === webView, pendingResult != nil else { return }
        do {
            let output = try PDFCreator.create(
                printFormatter: webView.viewPrintFormatter(),
                size: pageSize,
                margins: pageMargins
            )
            finish(output.path)
        } catch let error as PDFCreationError {
            fail(code: error.code, message: error.localizedDescription)
        } catch {
            fail(code: "pdf_write_failed", message: "Could not save the invoice PDF.", details: error.localizedDescription)
        }
    }

    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        guard self.webView === webView else { return }
        fail(code: "html_load_failed", message: "Invoice HTML could not be loaded.", details: error.localizedDescription)
    }

    public func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard self.webView === webView else { return }
        fail(code: "html_load_failed", message: "Invoice HTML could not be loaded.", details: error.localizedDescription)
    }

    public func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        guard self.webView === webView else { return }
        fail(code: "web_content_terminated", message: "iOS stopped the invoice renderer. Please try again.")
    }

    private func fail(code: String, message: String, details: String? = nil) {
        NSLog("HTML-to-PDF [%@]: %@ %@", code, message, details ?? "")
        finish(FlutterError(code: code, message: message, details: details))
    }

    private func finish(_ value: Any) {
        guard let result = pendingResult else { return }
        pendingResult = nil
        timeout?.cancel()
        timeout = nil
        webView?.navigationDelegate = nil
        webView?.stopLoading()
        webView?.removeFromSuperview()
        webView = nil
        result(value)
    }
}
