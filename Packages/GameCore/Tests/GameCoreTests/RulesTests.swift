import Foundation
import Testing
@testable import GameCore

struct Example: Decodable { let size: Int, seed: UInt32, moves: String, cells: [Int], score: Int, lost: Bool }

@Test func sameBoardsAsTheWebApp() throws {
    for example in try decoded("games", as: [Example].self) {
        let game = try Game(size: example.size, seed: example.seed, moves: example.moves)
        #expect(game.cells == example.cells && game.score == example.score && game.isLost == example.lost)
    }
}

@Test func undoGivesTheSameLuck() throws {
    let example = try decoded("games", as: [Example].self)[3]
    var game = try Game(size: example.size, seed: example.seed, moves: example.moves)
    let cells = game.cells, last = Direction(rawValue: game.moves.last!)!
    game.undo()
    #expect(game.cells != cells)
    _ = game.move(last)
    #expect(game.cells == cells && game.undos == 1)
    #expect(throws: Failure.self) { try Game(size: 4, seed: 1, moves: "LLLLLLLLX") }
    #expect(throws: Failure.self) { try Game(size: 7, seed: 1) }
}
