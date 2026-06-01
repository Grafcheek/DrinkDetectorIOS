import Foundation
import CoreGraphics
import SwiftUI

enum DrinkStatus: Equatable {
    case noEvent
    case candidate
    case drinking

    var isDrinking: Bool { self == .drinking }
}

struct DetectionState: Equatable {
    var status: DrinkStatus = .noEvent
    var faceRect: CGRect?
    var cupRect: CGRect?
    var mouthPoint: CGPoint?
    var handPoint: CGPoint?
    var score: Double = 0.0
    var confidence: Double = 0.0
    var objectLabel: String = "cup"
    var fps: Int = 24

    static let waitingDemo = DetectionState(
        status: .noEvent,
        faceRect: nil,
        cupRect: nil,
        mouthPoint: nil,
        handPoint: nil,
        score: 0.08,
        confidence: 0.0,
        objectLabel: "cup",
        fps: 24
    )

    static let drinkingDemo = DetectionState(
        status: .drinking,
        faceRect: CGRect(x: 0.24, y: 0.18, width: 0.38, height: 0.36),
        cupRect: CGRect(x: 0.42, y: 0.31, width: 0.38, height: 0.27),
        mouthPoint: CGPoint(x: 0.45, y: 0.48),
        handPoint: CGPoint(x: 0.66, y: 0.46),
        score: 0.82,
        confidence: 0.88,
        objectLabel: "cup",
        fps: 24
    )
}

struct DrinkEvent: Identifiable, Equatable {
    let id = UUID()
    let time: String
    let objectLabel: String
    let confidence: Double
    let duration: Double
}

final class DrinkDetectorModel: ObservableObject {
    @Published var startThreshold: Double = 0.65
    @Published var objectThreshold: Double = 0.50
    @Published var windowLength: Double = 0.70
    @Published var hysteresis: Double = 0.45

    @Published var events: [DrinkEvent] = [
        DrinkEvent(time: "00:12.4", objectLabel: "cup", confidence: 0.88, duration: 1.4),
        DrinkEvent(time: "00:31.8", objectLabel: "cup", confidence: 0.79, duration: 1.1),
        DrinkEvent(time: "01:04.3", objectLabel: "cup", confidence: 0.84, duration: 1.6)
    ]

    private let appStartDate = Date()
    private var lastLoggedDate = Date.distantPast

    func addCameraEvent(from state: DetectionState) {
        guard state.status == .drinking else { return }
        guard Date().timeIntervalSince(lastLoggedDate) > 2.0 else { return }
        lastLoggedDate = Date()

        let elapsed = Date().timeIntervalSince(appStartDate)
        let minutes = Int(elapsed / 60.0)
        let seconds = elapsed - Double(minutes * 60)
        let timestamp = String(format: "%02d:%04.1f", minutes, seconds)
        let event = DrinkEvent(
            time: timestamp,
            objectLabel: state.objectLabel,
            confidence: state.confidence,
            duration: 1.4
        )
        events.insert(event, at: 0)
    }
}

extension Color {
    static let appGreen = Color(red: 0.20, green: 0.54, blue: 0.33)
    static let appGreenLight = Color(red: 0.88, green: 0.94, blue: 0.90)
    static let appBackground = Color(red: 0.975, green: 0.982, blue: 0.978)
    static let appText = Color(red: 0.07, green: 0.10, blue: 0.12)
    static let appSecondary = Color(red: 0.35, green: 0.39, blue: 0.42)
}

extension CGRect {
    func scaled(to size: CGSize) -> CGRect {
        CGRect(
            x: origin.x * size.width,
            y: origin.y * size.height,
            width: width * size.width,
            height: height * size.height
        )
    }

    func clampedToUnit() -> CGRect {
        let minX = Swift.max(0, Swift.min(1, self.minX))
        let minY = Swift.max(0, Swift.min(1, self.minY))
        let maxX = Swift.max(0, Swift.min(1, self.maxX))
        let maxY = Swift.max(0, Swift.min(1, self.maxY))
        return CGRect(x: minX, y: minY, width: Swift.max(0, maxX - minX), height: Swift.max(0, maxY - minY))
    }
}

extension CGPoint {
    func scaled(to size: CGSize) -> CGPoint {
        CGPoint(x: x * size.width, y: y * size.height)
    }

    func clampedToUnit() -> CGPoint {
        CGPoint(x: Swift.max(0, Swift.min(1, x)), y: Swift.max(0, Swift.min(1, y)))
    }
}
