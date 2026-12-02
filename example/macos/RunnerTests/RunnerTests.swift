import Cocoa
import FlutterMacOS
import XCTest

class RunnerTests: XCTestCase {

  func testPluginClassIsAvailableToFlutterRegistrant() {
    let pluginClass: AnyClass? = NSClassFromString("flutter_html_to_pdf_plus.FlutterHtmlToPdfPlusPlugin")
    XCTAssertTrue(pluginClass is FlutterPlugin.Type)
  }

}
