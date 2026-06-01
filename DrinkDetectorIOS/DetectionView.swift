import SwiftUI
import AVFoundation

enum PreviewMode: String, CaseIterable, Identifiable {
    case waiting = "Ожидание"
    case drinking = "Пьет"
    case camera = "Камера"

    var id: String { rawValue }
}

struct DetectionView: View {
    @EnvironmentObject private var model: DrinkDetectorModel
    @StateObject private var camera = DrinkCameraController()
    @State private var mode: PreviewMode = .drinking

    private var currentState: DetectionState {
        switch mode {
        case .waiting:
            return .waitingDemo
        case .drinking:
            return .drinkingDemo
        case .camera:
            return camera.state
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                AppHeaderView()

                Picker("Режим", selection: $mode) {
                    ForEach(PreviewMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                DetectionPreview(
                    mode: mode,
                    state: currentState,
                    camera: camera
                )

                StatusCard(state: currentState)
                MetricsCard(state: currentState, threshold: model.startThreshold)

                if mode == .camera && camera.authorizationStatus != .authorized {
                    CameraHintCard(status: camera.authorizationStatus)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 28)
        }
        .background(Color.appBackground.ignoresSafeArea())
        .onAppear { activateCameraIfNeeded() }
        .onDisappear { camera.stop() }
        .onChange(of: mode) { _ in
            activateCameraIfNeeded()
        }
        .onChange(of: camera.state) { state in
            model.addCameraEvent(from: state)
        }
    }

    private func activateCameraIfNeeded() {
        if mode == .camera {
            camera.startThreshold = model.startThreshold
            camera.stopThreshold = model.hysteresis
            camera.requestAndStart()
        } else {
            camera.stop()
        }
    }
}

struct DetectionPreview: View {
    let mode: PreviewMode
    let state: DetectionState
    @ObservedObject var camera: DrinkCameraController

    private var demoImageName: String {
        mode == .drinking ? "DemoDrink" : "DemoIdle"
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                Group {
                    if mode == .camera {
                        CameraPreview(session: camera.session)
                    } else {
                        Image(demoImageName)
                            .resizable()
                            .scaledToFill()
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()

                DetectionOverlay(state: state)

                HStack {
                    PreviewBadge(icon: "camera.fill", text: "Live камера", active: false)
                    Spacer()
                    PreviewBadge(icon: "circle.fill", text: "Анализ активен", active: true)
                }
                .padding(14)

                if mode == .camera && camera.authorizationStatus == .denied {
                    VStack(spacing: 8) {
                        Image(systemName: "camera.fill")
                            .font(.title)
                        Text("Нет доступа к камере")
                            .font(.headline)
                        Text("Разрешение можно выдать в настройках iOS")
                            .font(.caption)
                    }
                    .padding(18)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.black.opacity(0.06), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.12), radius: 18, x: 0, y: 8)
        }
        .aspectRatio(0.78, contentMode: .fit)
    }
}

struct PreviewBadge: View {
    let icon: String
    let text: String
    let active: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: active ? 9 : 15, weight: .bold))
                .foregroundColor(active ? .appGreen : .appText)
            Text(text)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.appText)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    }
}

struct DetectionOverlay: View {
    let state: DetectionState

    var body: some View {
        GeometryReader { geo in
            let size = geo.size

            if let faceRect = state.faceRect {
                Path { path in
                    path.addRoundedRect(in: faceRect.scaled(to: size), cornerSize: CGSize(width: 14, height: 14))
                }
                .stroke(Color.appGreen, lineWidth: 2.5)
            }

            if let cupRect = state.cupRect {
                Path { path in
                    path.addRoundedRect(in: cupRect.scaled(to: size), cornerSize: CGSize(width: 18, height: 18))
                }
                .stroke(Color.appGreen, lineWidth: 2.5)
            }

            if let mouthPoint = state.mouthPoint {
                let point = mouthPoint.scaled(to: size)
                Circle()
                    .fill(Color.appGreen)
                    .frame(width: 14, height: 14)
                    .position(point)
            }

            if let mouth = state.mouthPoint, let hand = state.handPoint {
                Path { path in
                    path.move(to: mouth.scaled(to: size))
                    path.addLine(to: hand.scaled(to: size))
                }
                .stroke(Color.appGreen, lineWidth: 2.5)
            }
        }
    }
}

struct StatusCard: View {
    let state: DetectionState

    var body: some View {
        RoundedCard {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(state.status.isDrinking ? Color.appGreen : Color.appGreenLight)
                        .frame(width: 58, height: 58)
                    Image(systemName: state.status.isDrinking ? "checkmark" : "face.smiling")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(state.status.isDrinking ? .white : .appGreen)
                }

                VStack(alignment: .leading, spacing: 7) {
                    if state.status.isDrinking {
                        HStack(spacing: 0) {
                            Text("Событие: ")
                                .foregroundColor(.appText)
                            Text("ЧЕЛОВЕК ПЬЕТ")
                                .foregroundColor(.appGreen)
                        }
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        Text("Объект: \(state.objectLabel)    confidence: \(state.confidence, specifier: "%.2f")")
                            .font(.callout)
                            .foregroundColor(.appSecondary)
                        Text("score = \(state.score, specifier: "%.2f"), длительность = 1.4 с")
                            .font(.callout)
                            .foregroundColor(.appSecondary)
                    } else {
                        Text("Статус: ожидание события")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.appText)
                        Text("Лицо найдено, объект у рта не обнаружен")
                            .font(.callout)
                            .foregroundColor(.appSecondary)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }
}

struct MetricsCard: View {
    let state: DetectionState
    let threshold: Double

    var body: some View {
        RoundedCard {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.appGreenLight)
                        .frame(width: 58, height: 58)
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundColor(.appGreen)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("FPS: \(state.fps)   |   Порог: \(threshold, specifier: "%.2f")   |   Окно: 1 сек.")
                        .font(.headline)
                        .foregroundColor(.appText)
                    HStack(spacing: 7) {
                        Image(systemName: "checkmark.shield.fill")
                            .foregroundColor(.appGreen)
                        Text("Кадры анализируются локально")
                            .font(.subheadline)
                            .foregroundColor(.appSecondary)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }
}

struct CameraHintCard: View {
    let status: AVAuthorizationStatus

    var body: some View {
        RoundedCard {
            HStack(spacing: 14) {
                Image(systemName: "info.circle.fill")
                    .font(.title2)
                    .foregroundColor(.appGreen)
                Text(status == .denied ? "Для live-режима включите доступ к камере в настройках iOS." : "При первом запуске iOS запросит разрешение на камеру.")
                    .font(.subheadline)
                    .foregroundColor(.appSecondary)
                Spacer()
            }
        }
    }
}
