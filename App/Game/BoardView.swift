import GameCore
import SwiftUI

/// The tiles on the screen. Each keeps its identity while it moves.
@Observable
final class BoardState {
    struct Tile: Identifiable { let id: Int; var value: Int, cell: Int, isLeaving = false, isNew = false, pops = 0 }
    fileprivate(set) var tiles: [Tile] = []
    fileprivate var isLost = false
    @ObservationIgnored private var next = 0
    @ObservationIgnored private var settling: Task<Void, Never>?
    @ObservationIgnored private var joined: [(id: Int, value: Int)] = []

    private func tile(_ value: Int, _ cell: Int, isNew: Bool = false) -> Tile {
        next += 1
        return Tile(id: next, value: value, cell: cell, isNew: isNew)
    }
    func show(_ game: Game) {
        settling?.cancel()
        joined = []
        tiles = game.cells.enumerated().compactMap { $1 > 0 ? tile($1, $0) : nil }
        isLost = game.isLost
    }
    func undone(_ session: Session) {
        show(session.game)
        if !isLost { session.store.unrecord(session.game) }
    }

    /// Ends the last move: joined tiles become one.
    private func settle() {
        tiles.removeAll(where: \.isLeaving)
        for (id, value) in joined { if let i = tiles.firstIndex(where: { $0.id == id }) { tiles[i].value = value; tiles[i].pops += 1 } }
        joined = []
    }

    func move(_ direction: Direction, _ session: Session, pause: Double) {
        guard !session.isOver, !isLost else { return }
        settling?.cancel()
        settle()
        guard let step = session.game.move(direction) else { return }
        withAnimation(.easeInOut(duration: pause)) {
            var taken: [Int: Int] = [:]
            for i in tiles.indices {
                guard let path = step.paths.first(where: { $0.from == tiles[i].cell }) else { continue }
                // Both go to the same cell; the one there first makes way.
                if let other = taken[path.to] { tiles[other].isLeaving = true }
                taken[path.to] = i
            }
            for i in tiles.indices { if let path = step.paths.first(where: { $0.from == tiles[i].cell }) { tiles[i].cell = path.to } }
            joined = step.merged.compactMap { cell in taken[cell].map { (tiles[$0].id, step.cells[cell]) } }
        }
        tiles.append(tile(session.game.cells[step.spawned], step.spawned, isNew: true))
        if !step.merged.isEmpty { Sounds.play(.snap) }
        session.changed()
        let isWon = session.game.isWon && !session.game.celebrated
        if isWon {
            session.game.celebrated = true
            session.store.record(session.game)
        }
        settling = Task {
            try? await Task.sleep(for: .seconds(pause))
            if Task.isCancelled { return }
            settle()
            if isWon { win(session) } else if session.game.isLost {
                try? await Task.sleep(for: .seconds(0.4))
                if !Task.isCancelled { lose(session) }
            }
        }
    }
    private func win(_ session: Session) {
        let game = session.game
        session.complete("You made the tile \(game.goal)! You can keep going for more.", figures: [(game.score.formatted(), "Score"), (game.moves.count.formatted(), "Moves")], keepsGame: true)
    }
    /// The result counts, unless the player takes the last move back.
    func lose(_ session: Session) {
        guard session.game.isLost, !session.isOver else { return }
        session.store.record(session.game)
        isLost = true
    }
}

struct BoardButtons: View {
    let session: Session
    var body: some View { EmptyView() }
}

struct BoardView: View {
    let session: Session
    @Environment(Navigator.self) private var navigator
    @Environment(\.accessibilityReduceMotion) private var reducesMotion
    @State private var hasMoved = false
    @FocusState private var hasKeys: Bool

    private func move(_ direction: Direction) { session.board.move(direction, session, pause: reducesMotion ? 0 : 0.11) }

    var body: some View {
        GeometryReader { space in
            let side = min(space.size.width - 28, space.size.height - 16, 1000), measure = Measure(side: side, count: session.game.size)
            ZStack {
                RoundedRectangle(cornerRadius: measure.gap * 1.5).fill(Color(hex: 0x8D7B6B)).shadow(color: .black.opacity(0.25), radius: 14, y: 8)
                ForEach(session.game.cells.indices, id: \.self) { RoundedRectangle(cornerRadius: measure.gap * 0.9).fill(.white.opacity(0.2)).frame(width: measure.cell, height: measure.cell).position(measure.center($0)) }
                ForEach(session.board.tiles) { tile in
                    TileView(tile: tile, side: measure.cell, radius: measure.gap * 0.9).position(measure.center(tile.cell)).zIndex(tile.isLeaving ? 0 : 1)
                }
            }
            .frame(width: side, height: side)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Board"))
            .accessibilityValue(Text(verbatim: session.game.cells.map(String.init).joined(separator: " ")))
            .accessibilityIdentifier("board")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .contentShape(.rect)
        // One move per swipe, as soon as its direction is clear.
        .gesture(DragGesture(minimumDistance: 18).onChanged { drag in
            guard !hasMoved else { return }
            hasMoved = true
            let (x, y) = (drag.translation.width, drag.translation.height)
            move(abs(x) > abs(y) ? (x > 0 ? .right : .left) : (y > 0 ? .down : .up))
        }.onEnded { _ in hasMoved = false })
        .focusable()
        .focusEffectDisabled()
        .focused($hasKeys)
        .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow]) { press in
            move(press.key == .leftArrow ? .left : press.key == .rightArrow ? .right : press.key == .upArrow ? .up : .down)
            return .handled
        }
        .onAppear {
            session.board.show(session.game)
            hasKeys = true
        }
        .alert("No more moves", isPresented: Binding { session.board.isLost } set: { _ in }) {
            Button("Undo") { session.undo() }
            Button("New Game") { navigator.begin(GameOptions.again(session.game)) }
        } message: { Text("Score \(session.game.score), best tile \(session.game.best)") }
    }

    private struct Measure {
        let gap: Double, cell: Double, count: Int
        init(side: Double, count: Int) {
            self.count = count
            gap = side * 0.1 / Double(count)
            cell = (side - gap * Double(count + 1)) / Double(count)
        }
        func center(_ index: Int) -> CGPoint { CGPoint(x: gap + cell / 2 + Double(index % count) * (cell + gap), y: gap + cell / 2 + Double(index / count) * (cell + gap)) }
    }
}

struct TileView: View {
    let tile: BoardState.Tile
    let side: Double, radius: Double
    @State private var arrived = false

    var body: some View {
        TileFace(value: tile.value, side: side, radius: radius)
            .scaleEffect(tile.isNew && !arrived ? 0.01 : 1)
            .phaseAnimator([1, 1.13, 1], trigger: tile.pops) { $0.scaleEffect($1) } animation: { _ in .easeInOut(duration: 0.08) }
            .onAppear { withAnimation(.easeOut(duration: 0.15).delay(0.1)) { arrived = true } }
    }
}

struct TileFace: View {
    let value: Int
    let side: Double, radius: Double

    private var colors: [Color] {
        switch value {
        case ..<4: [Color(hex: 0xF7F1E6)]
        case 4: [Color(hex: 0xF3DFB9)]
        case 8: [Color(hex: 0xF5B041)]
        case 16: [Color(hex: 0xEE8434)]
        case 32: [Color(hex: 0xE4572E)]
        case 64: [Color(hex: 0xC22F3D)]
        case 128: [Color(hex: 0x9B3F8F)]
        case 256: [Color(hex: 0x6A4BB3)]
        case 512: [Color(hex: 0x2F6FC4)]
        case 1024: [Color(hex: 0x128277)]
        case 2048: [Color(hex: 0xFFD84D), Color(hex: 0xF0A500)]
        case 4096: [Color(hex: 0x3B4252), Color(hex: 0x12161F)]
        default: [Color(hex: 0x7A1FA2), Color(hex: 0x12161F)]
        }
    }
    private var ink: Color { value == 4096 ? Color(hex: 0xFFD84D) : value > 8 && value != 2048 ? .white : Color(hex: 0x4A4038) }

    var body: some View {
        Text(verbatim: String(value))
            .font(.system(size: side * [0.46, 0.46, 0.4, 0.32, 0.26, 0.22][min(String(value).count, 6) - 1], weight: .heavy, design: .rounded))
            .foregroundStyle(ink)
            .frame(width: side, height: side)
            .background(LinearGradient(colors: colors.count > 1 ? colors : colors + colors, startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: radius))
    }
}
