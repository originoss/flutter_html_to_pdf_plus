import Flutter
import UIKit
import XCTest

class RunnerTests: XCTestCase {

  func testPluginClassIsAvailableToFlutterRegistrant() {
    XCTAssertTrue(NSClassFromString("FlutterHtmlToPdfPlugin") is FlutterPlugin.Type)
  }

}
