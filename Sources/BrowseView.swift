import SwiftUI

struct BrowseView: View {
    private let genres: [(String, String, Color)] = [
        ("Классика", "music.note", .musicRed),
        ("Подкасты", "mic.fill", .orange),
        ("Хип-хоп", "waveform.path.ecg", .purple),
        ("Джаз", "pianokeys", .blue),
        ("Рок", "guitars", .green),
        ("Электроника", "speaker.wave.2.fill", .pink)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Обзор")
                        .font(.largeTitle.bold())
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(genres, id: \.0) { name, icon, color in
                            ZStack(alignment: .bottomLeading) {
                                LinearGradient(colors: [color.opacity(0.85), color.opacity(0.35)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
                                Image(systemName: icon)
                                    .font(.system(size: 54))
                                    .foregroundStyle(.white.opacity(0.75))
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                Text(name)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .padding(12)
                            }
                            .frame(height: 130)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    Text("Подборки появятся здесь, когда в библиотеке будет больше треков.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("Обзор")
        }
    }
}
