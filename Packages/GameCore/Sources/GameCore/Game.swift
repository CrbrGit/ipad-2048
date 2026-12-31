import Foundation

public enum Direction: Character, CaseIterable, Sendable { case left = "L", right = "R", up = "U", down = "D" }

/// The rules of 2048. Stored are only the seed and the moves; the board follows from playing them again.
public struct Game: Sendable, Codable, Identifiable {
    public static let app = "2048"
    /// The tile to reach on each size of board.
    public static let goals = [3: 256, 4: 2048, 5: 2048]

    public struct Step: Sendable {
        public var cells: [Int], points = 0
        /// Where each tile goes, and the cells where two became one.
        public var paths: [(from: Int, to: Int)] = [], merged: [Int] = [], changed = false, spawned = 0
    }

    public var facts: Facts
    public let size: Int, seed: UInt32
    public private(set) var moves = "", cells: [Int], score = 0
    public var undos = 0, celebrated = false
    private var past: [(cells: [Int], score: Int)] = []

    public init(facts: Facts? = nil, size: Int, seed: UInt32, moves: String = "", undos: Int = 0, celebrated: Bool = false) throws {
        guard Self.goals[size] != nil, undos >= 0 else { throw Failure.notAGame }
        self.facts = try facts ?? Facts()
        (self.size, self.seed, self.undos, self.celebrated) = (size, seed, undos, celebrated)
        cells = Array(repeating: 0, count: size * size)
        _ = spawn(0)
        _ = spawn(1)
        for letter in moves { guard let direction = Direction(rawValue: letter), move(direction) != nil else { throw Failure.notAGame } }
    }

    public var id: String { facts.id }
    public var slot: String { String(size) }
    public var goal: Int { Self.goals[size] ?? 2048 }
    public var best: Int { cells.max() ?? 0 }
    public var isWon: Bool { best >= goal }
    public var isLost: Bool { !Direction.allCases.contains { slide($0).changed } }
    public var started: Bool { !moves.isEmpty }
    public var canUndo: Bool { !past.isEmpty }

    /// Tile number `turn` of the game. It depends only on the seed, the turn and the board, so undoing cannot change luck.
    private mutating func spawn(_ turn: Int) -> Int {
        var random = SeededRandom(seed: mixed(seed, turn))
        let empty = cells.indices.filter { cells[$0] == 0 }, cell = empty[random.below(empty.count)]
        cells[cell] = random.below(10) == 0 ? 4 : 2
        return cell
    }

    /// What a move would do.
    public func slide(_ direction: Direction) -> Step {
        let n = size
        var step = Step(cells: Array(repeating: 0, count: n * n))
        for line in 0..<n {
            func at(_ i: Int) -> Int {
                switch direction {
                case .left: line * n + i
                case .right: line * n + n - 1 - i
                case .up: i * n + line
                case .down: (n - 1 - i) * n + line
                }
            }
            var next = 0, open = false
            for i in 0..<n {
                let from = at(i), value = cells[from]
                if value == 0 { continue }
                // A tile made in this move does not join again.
                if open, step.cells[at(next - 1)] == value {
                    let to = at(next - 1)
                    step.cells[to] = value * 2
                    step.points += value * 2
                    step.merged.append(to)
                    step.paths.append((from, to))
                    (open, step.changed) = (false, true)
                } else {
                    let to = at(next)
                    next += 1
                    step.cells[to] = value
                    step.paths.append((from, to))
                    open = true
                    if to != from { step.changed = true }
                }
            }
        }
        return step
    }

    /// Plays a move. Returns what happened, for the animation, or nil when nothing can move that way.
    public mutating func move(_ direction: Direction) -> Step? {
        var step = slide(direction)
        guard step.changed else { return nil }
        past.append((cells, score))
        cells = step.cells
        score += step.points
        moves.append(direction.rawValue)
        step.spawned = spawn(past.count + 1)
        return step
    }

    @discardableResult public mutating func undo() -> Bool {
        guard let last = past.popLast() else { return false }
        (cells, score) = last
        moves.removeLast()
        undos += 1
        return true
    }

    public func outcome(finishedAt: Double = Facts.now()) -> Outcome {
        Outcome(id: id, slot: slot, won: isWon, score: score, best: best, moves: moves.count, undos: undos, seconds: facts.seconds, finishedAt: finishedAt)
    }

    // MARK: Storing

    private enum Key: String, CodingKey { case id, size, seed, moves, undos, seconds, celebrated, updatedAt }
    public init(from decoder: any Decoder) throws {
        let r = try decoder.container(keyedBy: Key.self)
        let facts = try Facts(id: r.decode(String.self, forKey: .id), seconds: r.decode(Double.self, forKey: .seconds), updatedAt: r.decode(Double.self, forKey: .updatedAt))
        try self.init(facts: facts, size: r.decode(Int.self, forKey: .size), seed: r.decode(UInt32.self, forKey: .seed), moves: r.decode(String.self, forKey: .moves),
                      undos: r.decode(Int.self, forKey: .undos), celebrated: (try? r.decode(Bool.self, forKey: .celebrated)) ?? false)
    }
    public func encode(to encoder: any Encoder) throws {
        var r = encoder.container(keyedBy: Key.self)
        try r.encode(id, forKey: .id)
        try r.encode(size, forKey: .size)
        try r.encode(seed, forKey: .seed)
        try r.encode(moves, forKey: .moves)
        try r.encode(undos, forKey: .undos)
        try r.encode(facts.seconds, forKey: .seconds)
        try r.encode(celebrated, forKey: .celebrated)
        try r.encode(facts.updatedAt, forKey: .updatedAt)
    }
}

/// How a game ended.
public struct Outcome: Codable, Identifiable, Equatable, Sendable {
    public var id: String, slot: String, won: Bool, score: Int, best: Int, moves: Int, undos: Int, seconds: Double, finishedAt: Double
    var isUsable: Bool { Int(slot).flatMap { Game.goals[$0] } != nil && [score, best, moves, undos].allSatisfy { $0 >= 0 } }
}
