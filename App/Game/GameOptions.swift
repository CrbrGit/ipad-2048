import GameCore
import SwiftUI

/// What the shared screens have to know about this game.
enum GameOptions {
    static let defaults: [String: Setting] = ["table": .text("linen")]
    static let toggles: [Option] = []
    static let hasUndo = true
    static let goOn: LocalizedStringResource = "Keep Going"

    static func fresh(_ size: Int) -> Game? { try? Game(size: size, seed: .random(in: 0...(.max))) }
    static func again(_ game: Game) -> Game? { fresh(game.size) }
    static func restart(_ game: Game) -> Game? { nil }
}

extension Session {
    var best: Int { max(game.score, store.results.filter { $0.slot == game.slot }.map(\.score).max() ?? 0) }
    var status: [Pill] { [Pill(id: "score", text: "Score \(game.score)"), Pill(id: "best", text: "Best score: \(best)")] }
}
