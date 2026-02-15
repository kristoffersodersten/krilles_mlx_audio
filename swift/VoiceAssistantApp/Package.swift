// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "VoiceAssistantApp",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "VoiceAssistantApp", targets: ["VoiceAssistantApp"])
    ],
    targets: [
        .executableTarget(
            name: "VoiceAssistantApp",
            path: "Sources/VoiceAssistantApp"
        )
    ]
)
