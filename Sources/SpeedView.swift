import SwiftUI

struct SpeedView: View {
    @EnvironmentObject var player: PlayerEngine
    @Environment(\.dismiss) private var dismiss

    private let presets: [Float] = [0.50, 0.75, 1.00, 1.25, 1.50, 2.00]
    private let ticks: [Float] = [0.5, 1.0, 1.5, 2.0]

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                VStack(spacing: 2) {
                    Text(String(format: "%.2f×", player.speed))
                        .font(.system(size: 56, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text("\(Int((player.speed * 100).rounded())) %")
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 6) {
                    HStack(spacing: 12) {
                        Button { player.nudgeSpeed(-0.01) } label: {
                            Image(systemName: "minus.circle.fill").font(.title2)
                        }
                        .buttonStyle(.borderless)

                        Slider(
                            value: Binding(
                                get: { player.speed },
                                set: { player.setSpeed($0) }
                            ),
                            in: 0.5...2.0,
                            step: 0.01
                        )
                        .accentColor(.musicRed)

                        Button { player.nudgeSpeed(0.01) } label: {
                            Image(systemName: "plus.circle.fill").font(.title2)
                        }
                        .buttonStyle(.borderless)
                    }
                    HStack {
                        ForEach(ticks, id: \.self) { value in
                            Text(String(format: "%.1f", value))
                                .font(.caption2)
                                .monospacedDigit()
                            if value != ticks[ticks.count - 1] { Spacer() }
                        }
                    }
                    .padding(.horizontal, 4)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Пресеты").font(.headline)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 84))], spacing: 10) {
                        ForEach(presets, id: \.self) { value in
                            Button {
                                player.setSpeed(value)
                            } label: {
                                Text(String(format: "%.2f×", value))
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.bordered)
                            .tint(abs(player.speed - value) < 0.005 ? .musicRed : .secondary)
                        }
                    }
                }

                Text("Шаг — 1 %. Тон меняется вместе со скоростью, как в магнитофоне.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Spacer()
            }
            .padding()
            .navigationTitle("Скорость воспроизведения")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
