import AVFoundation
import Vision
import ImageIO
import QuartzCore
import SwiftUI

final class DrinkCameraController: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var state = DetectionState()
    @Published var authorizationStatus: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)

    let session = AVCaptureSession()

    var startThreshold: Double = 0.65
    var stopThreshold: Double = 0.45

    private let videoQueue = DispatchQueue(label: "drinkdetector.camera.video.queue")
    private let sessionQueue = DispatchQueue(label: "drinkdetector.camera.session.queue")
    private var isConfigured = false
    private var lastAnalysisTime: CFTimeInterval = 0
    private var scoreHistory: [Double] = []
    private var lastStatus: DrinkStatus = .noEvent

    func requestAndStart() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        DispatchQueue.main.async { self.authorizationStatus = status }

        switch status {
        case .authorized:
            start()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    self.authorizationStatus = granted ? .authorized : .denied
                }
                if granted { self.start() }
            }
        default:
            stop()
        }
    }

    func start() {
        sessionQueue.async {
            if !self.isConfigured {
                self.configureSession()
            }
            if self.isConfigured && !self.session.isRunning {
                self.session.startRunning()
            }
        }
    }

    func stop() {
        sessionQueue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .high

        session.inputs.forEach { session.removeInput($0) }
        session.outputs.forEach { session.removeOutput($0) }

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) ?? AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else {
            session.commitConfiguration()
            isConfigured = false
            return
        }
        session.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(self, queue: videoQueue)

        guard session.canAddOutput(output) else {
            session.commitConfiguration()
            isConfigured = false
            return
        }
        session.addOutput(output)

        if let connection = output.connection(with: .video), connection.isVideoMirroringSupported {
            connection.isVideoMirrored = true
        }

        session.commitConfiguration()
        isConfigured = true
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = CACurrentMediaTime()
        guard now - lastAnalysisTime >= 0.12 else { return }
        lastAnalysisTime = now

        let faceRequest = VNDetectFaceLandmarksRequest()
        let handRequest = VNDetectHumanHandPoseRequest()
        handRequest.maximumHandCount = 1

        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: .leftMirrored, options: [:])
        do {
            try handler.perform([faceRequest, handRequest])
        } catch {
            return
        }

        let face = faceRequest.results?.first
        let hand = handRequest.results?.first
        let nextState = buildState(face: face, hand: hand)

        DispatchQueue.main.async {
            self.state = nextState
        }
    }

    private func buildState(face: VNFaceObservation?, hand: VNHumanHandPoseObservation?) -> DetectionState {
        guard let face else {
            push(score: 0)
            return DetectionState(status: .noEvent, faceRect: nil, cupRect: nil, mouthPoint: nil, handPoint: nil, score: 0, confidence: 0, objectLabel: "cup", fps: 24)
        }

        let faceRect = normalizedFaceRect(from: face.boundingBox)
        let mouthPoint = normalizedMouthPoint(from: face)
        let handPoint = hand.flatMap { normalizedHandPoint(from: $0) }
        var score = 0.0
        var cupRect: CGRect?

        if let mouthPoint, let handPoint {
            let dx = mouthPoint.x - handPoint.x
            let dy = mouthPoint.y - handPoint.y
            let distance = sqrt(dx * dx + dy * dy)
            let faceWidth = max(Double(faceRect.width), 0.05)
            let proximity = max(0.0, min(1.0, 1.0 - distance / (faceWidth * 0.85)))
            score = 0.25 + 0.75 * proximity
            cupRect = inferredCupRect(mouth: mouthPoint, hand: handPoint, faceWidth: CGFloat(faceWidth))
        } else if mouthPoint != nil {
            score = 0.12
        }

        let status = push(score: score)
        let confidence = status == .drinking ? max(0.50, min(0.95, score + 0.12)) : 0.0

        return DetectionState(
            status: status,
            faceRect: faceRect,
            cupRect: status == .drinking ? cupRect : nil,
            mouthPoint: mouthPoint,
            handPoint: status == .drinking ? handPoint : nil,
            score: score,
            confidence: confidence,
            objectLabel: "cup",
            fps: 24
        )
    }

    @discardableResult
    private func push(score: Double) -> DrinkStatus {
        scoreHistory.append(score)
        if scoreHistory.count > 12 {
            scoreHistory.removeFirst(scoreHistory.count - 12)
        }

        let positiveCount = scoreHistory.filter { $0 >= startThreshold }.count
        let negativeCount = scoreHistory.filter { $0 < stopThreshold }.count

        switch lastStatus {
        case .noEvent:
            if positiveCount >= 5 {
                lastStatus = .drinking
            } else if score >= startThreshold {
                lastStatus = .candidate
            } else {
                lastStatus = .noEvent
            }
        case .candidate:
            if positiveCount >= 5 {
                lastStatus = .drinking
            } else if negativeCount > 6 {
                lastStatus = .noEvent
            } else {
                lastStatus = .candidate
            }
        case .drinking:
            if negativeCount > 7 {
                lastStatus = .noEvent
            } else {
                lastStatus = .drinking
            }
        }
        return lastStatus
    }

    private func normalizedFaceRect(from boundingBox: CGRect) -> CGRect {
        CGRect(
            x: boundingBox.minX,
            y: 1.0 - boundingBox.maxY,
            width: boundingBox.width,
            height: boundingBox.height
        ).clampedToUnit()
    }

    private func normalizedMouthPoint(from face: VNFaceObservation) -> CGPoint? {
        guard let landmarks = face.landmarks else { return nil }
        let region = landmarks.innerLips ?? landmarks.outerLips
        guard let points = region?.normalizedPoints, !points.isEmpty else { return nil }

        let meanX = points.map(\.x).reduce(0, +) / CGFloat(points.count)
        let meanY = points.map(\.y).reduce(0, +) / CGFloat(points.count)
        let x = face.boundingBox.minX + meanX * face.boundingBox.width
        let y = face.boundingBox.minY + meanY * face.boundingBox.height
        return CGPoint(x: x, y: 1.0 - y).clampedToUnit()
    }

    private func normalizedHandPoint(from hand: VNHumanHandPoseObservation) -> CGPoint? {
        guard let points = try? hand.recognizedPoints(.all) else { return nil }
        let preferredJoints: [VNHumanHandPoseObservation.JointName] = [
            .thumbTip, .indexTip, .middleTip, .ringTip, .littleTip, .wrist
        ]
        let validPoints = preferredJoints.compactMap { points[$0] }.filter { $0.confidence > 0.25 }
        guard !validPoints.isEmpty else { return nil }

        let meanX = validPoints.map { $0.location.x }.reduce(0, +) / CGFloat(validPoints.count)
        let meanY = validPoints.map { $0.location.y }.reduce(0, +) / CGFloat(validPoints.count)
        return CGPoint(x: meanX, y: 1.0 - meanY).clampedToUnit()
    }

    private func inferredCupRect(mouth: CGPoint, hand: CGPoint, faceWidth: CGFloat) -> CGRect {
        let center = CGPoint(x: (mouth.x + hand.x) / 2.0, y: (mouth.y + hand.y) / 2.0)
        let width = max(faceWidth * 0.85, 0.16)
        let height = width * 0.68
        return CGRect(
            x: center.x - width * 0.35,
            y: center.y - height * 0.50,
            width: width,
            height: height
        ).clampedToUnit()
    }
}
