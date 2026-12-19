import SwiftUI

/// Réglages de base (le module Paramètres complet viendra dans une étape suivante).
struct SettingsView: View {
    @AppStorage(SettingsKey.appearance) private var appearance: AppearanceMode = .system
    @AppStorage(SettingsKey.accent) private var accent: AccentChoice = .gesalt
    @AppStorage(SettingsKey.haptics) private var haptics = true
    @AppStorage(SettingsKey.voiceReplies) private var voiceReplies = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Apparence") {
                    Picker("Mode", selection: $appearance) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Couleur d'accent")
                        HStack(spacing: 12) {
                            ForEach(AccentChoice.allCases) { choice in
                                Button {
                                    Haptics.tap()
                                    accent = choice
                                } label: {
                                    Circle()
                                        .fill(choice.color.gradient)
                                        .frame(width: 30, height: 30)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(Color.primary.opacity(accent == choice ? 0.9 : 0), lineWidth: 2)
                                                .padding(-4)
                                        )
                                }
                                .buttonStyle(GXPressStyle(scale: 0.85))
                                .accessibilityLabel(choice.label)
                                .accessibilityAddTraits(accent == choice ? .isSelected : [])
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .animation(GX.Motion.snappy, value: accent)
                }

                Section("Retours") {
                    Toggle("Retour haptique", isOn: $haptics)
                    Toggle("Réponses vocales de GESALT S", isOn: $voiceReplies)
                }

                Section {
                    Button("Réinitialiser les réglages", role: .destructive) {
                        appearance = .system
                        accent = .gesalt
                        haptics = true
                        voiceReplies = true
                    }
                }

                Section("À propos") {
                    LabeledContent("Version", value: "0.2 · GESALT S")
                }
            }
            .navigationTitle("Réglages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
        }
    }
}
