import GameCore
import SwiftUI

struct PlayPage: View {
    @Environment(Store.self) private var store
    @Environment(Navigator.self) private var navigator
    /// What the cards of boards never played show.
    private static let samples = [3: [2, 0, 0, 4, 8, 2, 64, 32, 16], 4: [0, 2, 0, 0, 4, 0, 2, 0, 16, 8, 32, 4, 256, 512, 1024, 128], 5: [0, 0, 0, 2, 0, 2, 0, 0, 0, 4, 4, 8, 0, 2, 16, 32, 64, 8, 32, 4, 128, 512, 1024, 256, 64]]

    private func name(_ size: Int) -> LocalizedStringResource {
        switch size {
        case 3: "Small"
        case 4: "Classic"
        default: "Relaxed"
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Swipe to move all tiles. Two equal ones that meet become one.").foregroundStyle(.secondary)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 235), spacing: 20)], spacing: 20) { ForEach([4, 5, 3], id: \.self) { card($0) } }
            }
            .padding(20)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle(Text(verbatim: "2048"))
    }

    private func card(_ size: Int) -> some View {
        let game = store.games[String(size)], best = max(game?.score ?? 0, store.results.filter { $0.slot == String(size) }.map(\.score).max() ?? 0)
        return Button {
            if let game { navigator.open(game) } else { navigator.begin(GameOptions.fresh(size)) }
        } label: {
            VStack(spacing: 8) {
                Miniature(size: size, cells: game?.cells ?? Self.samples[size] ?? [])
                Text("\(Text(name(size))) · \(size) × \(size)").font(.title3.bold())
                Text("Reach \(Game.goals[size] ?? 2048)").font(.subheadline).foregroundStyle(.secondary)
                Text("Best score: \(best)").font(.subheadline).foregroundStyle(.secondary).opacity(best > 0 ? 1 : 0)
                (game == nil ? Text("New Game") : Text("Continue")).fontWeight(.semibold).foregroundStyle(.white).padding(.horizontal, 26).padding(.vertical, 11).background(.tint, in: .capsule)
            }
            .panelCard()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("size-\(size)")
    }
}

private extension View {
    func panelCard() -> some View { padding(22).frame(maxWidth: .infinity).background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 26)).contentShape(.rect) }
}

/// A small board as a picture.
private struct Miniature: View {
    let size: Int, cells: [Int]

    var body: some View {
        let side = 214 / Double(size) - 5
        Grid(horizontalSpacing: 5, verticalSpacing: 5) {
            ForEach(0..<size, id: \.self) { row in
                GridRow {
                    ForEach(cells[row * size..<(row + 1) * size].indices, id: \.self) { i in
                        if cells[i] > 0 { TileFace(value: cells[i], side: side, radius: 6) } else { RoundedRectangle(cornerRadius: 6).fill(.white.opacity(0.2)).frame(width: side, height: side) }
                    }
                }
            }
        }
        .padding(8)
        .background(Color(hex: 0x8D7B6B), in: .rect(cornerRadius: 14))
        .accessibilityHidden(true)
    }
}

struct ResultsPage: View {
    @Environment(Store.self) private var store

    var body: some View {
        let results = store.results
        func made(_ tile: Int, _ test: (Outcome) -> Bool = { _ in true }) -> Bool { results.contains { $0.best >= tile && test($0) } }
        return ResultsLayout(
            figures: [Figure(value: results.count.formatted(), label: "Games played"), Figure(value: (results.map(\.score).max() ?? 0).formatted(), label: "Best score"),
                      Figure(value: String(results.map(\.best).max() ?? 0), label: "Best tile"), Figure(value: TimeText.spent(results.reduce(0) { $0 + $1.seconds }), label: "Time spent")],
            milestones: [Milestone(title: "First 512", isReached: made(512)), Milestone(title: "First 1024", isReached: made(1024)), Milestone(title: "First 2048", isReached: made(2048)),
                         Milestone(title: "2048 without undoing", isReached: made(2048) { $0.undos == 0 }), Milestone(title: "4096 on one board", isReached: made(4096)), Milestone(title: "10 games", isReached: results.count >= 10)],
            head: ["Board", "Best tile", "Moves", "Score"],
            rows: results.map { .init(id: $0.id, date: $0.finishedAt, cells: [Text(verbatim: "\($0.slot) × \($0.slot)"), Text(verbatim: String($0.best)), Text($0.moves, format: .number), Text($0.score, format: .number)]) })
    }
}
