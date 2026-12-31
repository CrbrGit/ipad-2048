# 2048

The sliding number puzzle for iPad (iPadOS 26 or later), in English and French. No ads, no purchases, no tracking. It never connects to the internet.

- Three boards: small, classic and relaxed
- Undo without limit, and going on after the goal
- Results and milestones
- Backup file, the same as that of the web version

| ![The classic board](docs/game.jpg) | ![The three boards](docs/play.jpg) |
|---|---|

> **Status:** new. Only tested by its automated tests: the rules on a Mac, the app in the simulator. Not tried yet: a real iPad, VoiceOver, and the system's windows for backup files.

It does what the [web version](https://github.com/CrbrGit/ipad-2048-web) does. Its sisters: [solitaire](https://github.com/CrbrGit/ipad-solitaire), [mahjong](https://github.com/CrbrGit/ipad-mahjong), [word search](https://github.com/CrbrGit/ipad-wordsearch), [jigsaw](https://github.com/CrbrGit/ipad-jigsaw) and [colouring](https://github.com/CrbrGit/ipad-coloring).

## Layout

| Path | Contents |
|---|---|
| `Packages/GameCore` | Rules and file formats in plain Swift, without screens |
| `App/Game` | The board and the pages of this game |
| `App/Shared` | What the four games have in common |
| `UITests` | Tests in the simulator |
| `shared` | Translations |
| `scripts` | Build and checks |

The formats and rules are those of the web version, described in its [docs/SPEC.md](https://github.com/CrbrGit/ipad-2048-web/blob/main/docs/SPEC.md). The tests compare both with the same examples.

## Building

Needs a Mac with Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

    scripts/build.sh sim     # build, then check privacy and translations
    scripts/build.sh test    # tests in the simulator
    scripts/build.sh ipa     # unsigned ipa in build/ for AltStore or SideStore

The tests of the rules need only the Swift toolchain: `swift test --package-path Packages/GameCore`.

## Licence

[MIT](LICENSE). Pictures and sounds were made for this app.
