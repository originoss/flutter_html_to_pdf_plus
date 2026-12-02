// swift-tools-version: 5.9
// Created by Hamza Ali on 2026-12-03.

import PackageDescription

let package = Package(
    name: "flutter_html_to_pdf_plus",
    platforms: [.macOS(.v10_15)],
    products: [
        .library(name: "flutter-html-to-pdf-plus", targets: ["flutter_html_to_pdf_plus"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "flutter_html_to_pdf_plus",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ]
        )
    ]
)
