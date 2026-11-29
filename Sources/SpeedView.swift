import SwiftUI

struct SpeedView: View {
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.dismiss) private var dismiss

    private let speedPresets: [Float] = [0.50, 0.75, 1.00, 1.25, 1.50, 2.00]
    private let pitchPresets: [Float] = [-2, -1, -0.81, -0.5, 0, 0.5, 1, 2]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 26) {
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
                        presetGrid(values: speedPresets) { value in
                            "\(Int(value * 100)) %"
                        } action: { player.setSpeed($0) }
                    }

                    Divider()

                    VStack(spacing: 4) {
                        Text(String(format: "%+.2f пт.", player.pitchSemitones))
                            .font(.system(size: 44, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                        Text("Тональность (полутоны)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    VStack(spacing: 6) {
                        HStack(spacing: 12) {
                            Button { player.setPitch(player.pitchSemitones - 0.01) } label: {
                                Image(systemName: "minus.circle.fill").font(.title2)
                            }
                            .buttonStyle(.borderless)
                            Slider(
                                value: Binding(get: { player.pitchSemitones }, set: { player.setPitch($0) }),
                                in: -12...12,
                                step: 0.01
                            )
                            .accentColor(.musicRed)
                            Button { player.setPitch(player.pitchSemitones + 0.01) } label: {
                                Image(systemName: "plus.circle.fill").font(.title2)
                            }
                            .buttonStyle(.borderless)
                        }
                        HStack {
                            Text("-12").font(.caption2)
                            Spacer()
                            Text("0").font(.caption2)
                            Spacer()
                            Text("+12").font(.caption2)
                        }
                        presetGrid(values: pitchPresets) { value in
                            String(format: "%+.2f", value)
                        } action: { player.setPitch($0) }
                    }

                    Text("95 % скорости ≈ −0.89 полутона. Чтобы проверить раздельный контроль, сравни 95 % при 0.00 пт. и 100 % при −0.81 пт.")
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
        .presentationDetents([.medium, .large])
    }

    private func presetGrid(
        values: [Float],
        label: @escaping (Float) -> String,
        action: @escaping (Float) -> Void
    ) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 10) {
            ForEach(values, id: \.self) { value in
                Button { action(value) } label: {
                    Text(label(value))
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                }
                .buttonStyle(.bordered)
                .tint(.musicRed)
            }
        }
    }
}
