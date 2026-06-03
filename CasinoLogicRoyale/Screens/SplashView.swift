import SwiftUI

struct SplashView: View {
    var onFinish: () -> Void

    @State private var progress: CGFloat = 0
    @State private var didFinish = false
    private let duration: Double = 2.6
    private let tick: Double = 0.02

    var body: some View {
        ZStack {
            ScreenBackground(showScatter: true)

            VStack(spacing: 0) {
                Spacer().frame(height: 40)

                // Logo
                Image("app_logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 320, height: 270)
                    .frame(maxWidth: .infinity)

                Spacer().frame(height: 24)

                // Title + subtitle
                VStack(spacing: 10) {
                    Text("Casino Logic Royale")
                        .font(.clr(28, .black))
                        .foregroundColor(Theme.textPrimary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Train Your Probability Instinct")
                        .font(.clr(14, .black))
                        .tracking(1.5)
                        .textCase(.uppercase)
                        .foregroundColor(Theme.gold)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 24)

                Spacer()

                // Progress bar (replaces Enter Lobby button)
                VStack(spacing: 12) {
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Theme.chip)
                            .frame(height: 10)
                        GeometryReader { geo in
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Theme.blueBright, Theme.blueLight],
                                        startPoint: .leading, endPoint: .trailing
                                    )
                                )
                                .frame(width: geo.size.width * progress, height: 10)
                        }
                        .frame(height: 10)
                    }
                    .overlay(Capsule().stroke(Theme.strokeLight, lineWidth: 1))

                    Text(progress < 1 ? "Loading Lobby…" : "Ready")
                        .font(.clr(13, .semibold))
                        .foregroundColor(Theme.textMuted)
                }
                .padding(.horizontal, 24)

                Spacer().frame(height: 28)

                Text("No real gambling. Educational probability simulator.")
                    .font(.clr(12, .regular))
                    .foregroundColor(Theme.textDim)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 32)

                Spacer().frame(height: 40)
            }
        }
        .onAppear {
            SoundsManager.shared.playSound(.launch)
            startProgress()
        }
    }

    private func startProgress() {
        Timer.scheduledTimer(withTimeInterval: tick, repeats: true) { timer in
            progress += CGFloat(tick / duration)
            if progress >= 1 {
                progress = 1
                timer.invalidate()
                guard !didFinish else { return }
                didFinish = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    onFinish()
                }
            }
        }
    }
}
