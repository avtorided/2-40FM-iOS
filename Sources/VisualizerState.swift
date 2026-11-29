import Foundation
import Combine

/// Отдельный observable-объект: обновление уровней не перерисовывает весь плеер.
final class VisualizerState: ObservableObject {
    @Published var levels: [Float] = Array(repeating: 0.05, count: 6)
}
