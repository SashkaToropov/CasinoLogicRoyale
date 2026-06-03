import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var profile: ProfileManager
    @EnvironmentObject var stats: StatsManager
    @EnvironmentObject var mistakes: MistakesManager
    @EnvironmentObject var scenarios: PokerScenarioManager
    @EnvironmentObject var settings: SettingsManager

    @State private var localNickname: String = ""
    @State private var showResetAlert = false
    @State private var showSavedToast = false

    private var trimmedNickname: String {
        localNickname.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private var canSave: Bool { !trimmedNickname.isEmpty }

    var body: some View {
        ZStack {
            ScreenBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    header.padding(.top, 60)

                    VStack(spacing: 24) {
                        profileSection
                        audioSection
                        dataSection
                        saveButton
                    }
                    .padding(.horizontal, 24)

                    Spacer(minLength: 110)
                }
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)

            if showSavedToast { savedToast }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil, from: nil, for: nil
                    )
                }
            }
        }
        .alert("Reset Progress?", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset Everything", role: .destructive) { performReset() }
        } message: {
            Text("This permanently wipes your profile, rank, XP, all statistics, recorded mistakes and saved poker scenarios. This cannot be undone.")
        }
        .onAppear { localNickname = profile.nickname }
    }

    // MARK: Header
    private var header: some View {
        Text("System Settings")
            .font(.clr(20, .bold))
            .tracking(2)
            .textCase(.uppercase)
            .foregroundColor(Theme.blueLight)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
    }

    // MARK: Profile section
    private var profileSection: some View {
        CardContainer(padding: 24) {
            VStack(alignment: .leading, spacing: 32) {
                HStack(spacing: 24) {
                    // Avatar image with blue ring
                    ZStack {
                        Circle().fill(Theme.chip)
                        Image("icon_avatar")
                            .resizable().scaledToFit()
                            .frame(width: 44, height: 48)
                    }
                    .frame(width: 80, height: 80)
                    .overlay(Circle().stroke(Theme.blue, lineWidth: 4))

                    VStack(alignment: .leading, spacing: 4) {
                        SectionLabel(text: "Display Name", color: Theme.textDim)
                        TextField("", text: $localNickname)
                            .font(.clr(16, .bold))
                            .foregroundColor(Theme.textPrimary)
                            .tint(Theme.blue)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled(true)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 16)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.chip))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.strokeLight, lineWidth: 1))
                    }
                }

                // Current rank + Save Profile
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Current Rank")
                            .font(.clr(14, .bold))
                            .foregroundColor(Theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(profile.currentRank.name.uppercased())
                            .font(.clr(12, .black))
                            .tracking(1)
                            .foregroundColor(Theme.blueLight)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    Button {
                        saveChanges()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Save Profile")
                                .font(.clr(14, .medium))
                                .fixedSize(horizontal: true, vertical: true)
                        }
                        .foregroundColor(canSave ? Theme.textSoft : Theme.textDim)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 13)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.strokeLight, lineWidth: 1))
                    }
                    .disabled(!canSave)
                }
                .overlay(alignment: .top) {
                    Rectangle().fill(Theme.stroke).frame(height: 1).offset(y: -16)
                }
            }
        }
    }

    // MARK: Audio section
    private var audioSection: some View {
        CardContainer(padding: 16, fill: Theme.card.opacity(0.8)) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(Color(hex: "AD46FF").opacity(0.2))
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color(hex: "AD46FF"))
                }
                .frame(width: 32, height: 32)

                Text("Sound Effects")
                    .font(.clr(16, .medium))
                    .foregroundColor(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer()

                Toggle("", isOn: $settings.soundEnabled)
                    .labelsHidden()
                    .tint(Theme.blue)
            }
        }
        .onChange(of: settings.soundEnabled) { _ in
            SoundsManager.shared.playSoundWithHaptic(.toggle)
        }
    }

    // MARK: Data section
    private var dataSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Data Control", color: Theme.textDim)

            Button {
                showResetAlert = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "trash")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Color(hex: "FF6467"))
                    Text("Reset progress")
                        .font(.clr(16, .bold))
                        .foregroundColor(Color(hex: "FF6467"))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color(hex: "FF6467"))
                }
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color(hex: "FF6467").opacity(0.05)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(hex: "FF6467").opacity(0.1), lineWidth: 1))
            }
        }
    }

    // MARK: Save
    private var saveButton: some View {
        PrimaryButton(title: "Save Changes", enabled: canSave) { saveChanges() }
    }

    private var savedToast: some View {
        VStack {
            Spacer()
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                Text("Saved")
                    .font(.clr(15, .semibold))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Capsule().fill(Theme.green))
            .padding(.bottom, 130)
        }
        .transition(.opacity)
        .allowsHitTesting(false)
    }

    // MARK: Actions
    private func saveChanges() {
        guard canSave else { return }
        profile.nickname = trimmedNickname
        localNickname = trimmedNickname
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                        to: nil, from: nil, for: nil)
        SoundsManager.shared.playSoundWithHaptic(.save)
        withAnimation { showSavedToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation { showSavedToast = false }
        }
    }

    private func performReset() {
        profile.resetAll()
        stats.reset()
        mistakes.clearAll()
        scenarios.clearAll()
        localNickname = profile.nickname
        SoundsManager.shared.playNotificationHaptic(.warning)
    }
}
