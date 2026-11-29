import SwiftUI

struct SpeedView: View {
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.dismiss) private var dismiss

    private let speedPresets: [Float] = [0.50, 0.75, 1.00, 1.25, 1.50, 2.00]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    VStack(spacing: 4) {
                        Text("\(Int((player.speed * 100).rounded())) %")
                            .font(.system(size: 58, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                        Text("Скорость воспроизведения")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 6) {
                        HStack(spacing: 12) {
                            Button { player.setSpeed(player.speed - 0.01) } label: {
                                Image(systemName: "minus.circle.fill").font(.title2)
                            }
                            .buttonStyle(.borderless)
                            Slider(
                                value: Binding(get: { player.speed }, set: { player.setSpeed($0) }),
                                in: 0.5...2.0,
                                step: 0.01
                            )
                            .accentColor(.musicRed)
                            Button { player.setSpeed(player.speed + 0.01) } label: {
                                Image(systemName: "plus.circle.fill").font(.title2)
                            }
                            .buttonStyle(.borderless)
                        }
                        HStack {
                            ForEach([50, 100, 150, 200], id: \.self) { value in
                                Text("\(value) %").font(.caption2).monospacedDigit()
                                if value != 200 { Spacer() }
                            }
                        }
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 10) {
                            ForEach(speedPresets, id: \.self) { value in
                                Button { player.setSpeed(value) } label: {
                                    Text("\(Int(value * 100)) %")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                }
                                .buttonStyle(.bordered)
                                .tint(.musicRed)
                            }
                        }
                    }

                    Divider()

                    VStack(spacing: 8) {
                        Text("Тема карточки воспроизведения").font(.headline)
                        Picker("Тема", selection: Binding(
                            get: { player.cardTheme },
                            set: { player.cardTheme = $0 }
                        )) {
                            ForEach(CardTheme.allCases, id: \.self) { theme in
                                Text(theme.rawValue).tag(theme)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    Divider()

                    VStack(spacing: 8) {
                        Text("Повтор").font(.headline)
                        Picker("Повтор", selection: Binding(
                            get: { player.repeatMode },
                            set: { player.repeatMode = $0 }
                        )) {
                            Text("Выкл").tag(RepeatMode.off)
                            Text("Все").tag(RepeatMode.all)
                            Text("Один").tag(RepeatMode.one)
                        }
                        .pickerStyle(.segmented)
                    }

                    Divider()

                    VStack(spacing: 8) {
                        Text("Повтор A/B").font(.headline)
                        HStack(spacing: 10) {
                            Button("Метка A") { player.setLoopA() }
                            Button("Метка B") { player.setLoopB() }
                            Button("Сбросить") { player.clearLoops() }
                        }
                        .buttonStyle(.bordered)
                        Text("A: \(player.loopA.map { formatTime($0) } ?? "—")   B: \(player.loopB.map { formatTime($0) } ?? "—")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Divider()

                    VStack(spacing: 8) {
                        Text("M4A → MP3").font(.headline)
                        Picker("Битрейт", selection: Binding(
                            get: { player.m4aBitrate },
                            set: { player.m4aBitrate = $0 }
                        )) {
                            ForEach(PlayerEngine.m4aBitrates, id: \.self) { rate in
                                Text("\(rate) кБит/с").tag(rate)
                            }
                        }
                        .pickerStyle(.menu)
                        Text("44.1 кГц, ID3 и обложка сохраняются. Для кодирования MP3 нужен LAME (framework/static lib).")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    Text("Тон меняется вместе со скоростью автоматически — отдельный слайдер тональности убран.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
            .navigationTitle("Настройки воспроизведения")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
