import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AssistModel

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if model.cameraState == .running {
                CameraPreview(session: model.camera.session)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
            VStack(spacing: 14) {
                OutputCard(text: model.output, mode: model.mode, lightLevel: model.lightLevel)
                Spacer()
                ControlRow()
                ModePicker()
            }
            .padding()
        }
        .preferredColorScheme(.dark)
    }
}

/// The last thing Lumen said, in large high-contrast text for low-vision users.
private struct OutputCard: View {
    let text: String
    let mode: AssistMode
    let lightLevel: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(mode.title, systemImage: mode.systemImage)
                .font(.headline)
                .foregroundStyle(.yellow)
            if mode == .light {
                ProgressView(value: lightLevel)
                    .tint(.yellow)
                    .accessibilityLabel("Light level")
                    .accessibilityValue("\(Int(lightLevel * 100)) percent")
            }
            ScrollView {
                Text(text)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
            .frame(maxHeight: 220)
        }
        .padding(18)
        .background(.black.opacity(0.78), in: RoundedRectangle(cornerRadius: 22))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }
}

private struct ControlRow: View {
    @EnvironmentObject private var model: AssistModel

    var body: some View {
        HStack(spacing: 12) {
            ControlButton(title: "Repeat", systemImage: "arrow.counterclockwise", action: model.repeatLast)
            if model.mode == .text {
                ControlButton(title: "Read all", systemImage: "doc.text.viewfinder", action: model.readEverything)
            }
            ControlButton(
                title: model.isPaused ? "Resume" : "Pause",
                systemImage: model.isPaused ? "play.fill" : "pause.fill",
                action: model.togglePause
            )
            ControlButton(
                title: model.torchOn ? "Light off" : "Light on",
                systemImage: model.torchOn ? "flashlight.on.fill" : "flashlight.off.fill",
                action: model.toggleTorch
            )
        }
    }
}

private struct ControlButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage).font(.title2)
                Text(title).font(.caption.weight(.semibold))
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .foregroundStyle(.white)
            .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 16))
        }
        .accessibilityLabel(title)
    }
}

/// Four large targets (at least 80 pt tall), easy to find by touch and with VoiceOver.
private struct ModePicker: View {
    @EnvironmentObject private var model: AssistModel

    var body: some View {
        HStack(spacing: 10) {
            ForEach(AssistMode.allCases) { mode in
                let selected = model.mode == mode
                Button {
                    model.select(mode)
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: mode.systemImage).font(.title)
                        Text(mode.title).font(.headline)
                    }
                    .frame(maxWidth: .infinity, minHeight: 84)
                    .foregroundStyle(selected ? Color.black : Color.white)
                    .background(selected ? Color.yellow : Color.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 18))
                }
                .accessibilityLabel("\(mode.title) mode")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}
