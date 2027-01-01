# Developing Tabard Maker

`docs/`, `tests/` and `tools/` are for development: they never go into the players' zip (see `.pkgmeta`).

## Ground rules

WoW: Forever runs the modern client API (Midnight era) on Lua 5.1. Five rules shape the addon:

- **Blizzard's art stays in the game.** Show it by file number or path, never copy it into the repository, not even in an image of `docs/`, screenshots aside.
- **Nothing from other addons.** Most have no license, which means all rights reserved. Reading one to understand the game is fine; taking its code, texts or images is not.
- **Never buy.** At the vendor the addon prepares the game's own window. Only the player presses Accept.
- **Secret values.** Chat lines and names can be secret: test them with `ns.IsSecret` before using them.
- **Codes are frozen.** They are in the players' saved data and in everyone's chat logs: the five numbers, their order and the words `[Tabard Maker: ...]` never change.

## The files

Everything below lives in `TabardMaker/`, the addon folder.

| File | Role |
|---|---|
| `Locales/*.lua` | The texts, one language per file. `enUS.lua` is the fallback for every other one |
| `Data.lua` | The game's tabard textures and colors. Made by `tools/data.py`, never edited by hand |
| `Themes.lua` | The emblems sorted by theme |
| `Core.lua` | Saved variables and migrations, small helpers, `/tabardmaker` commands, startup |
| `Design.lua` | What a tabard is: its code, its textures, random, the guild's own |
| `Looks.lua` | The three tabards being worked on, and their undo lists |
| `Mannequin.lua` | The player's character in 3D, wearing a design |
| `Widgets.lua` | Buttons, tabs, flat tabards, scrolling grids, questions |
| `Share.lua` | Proposing a tabard in the chat, links, the proposals of other players |
| `Stage.lua` | The left of the window: the characters, the mouse, the three cards |
| `Pickers.lua` | The Create tab |
| `Wardrobe.lua` | The My tabards and Received tabs |
| `Vendor.lua` | The button for the tabard vendor |
| `Window.lua` | The window, its tabs and its bottom buttons |
| `Options.lua` | Options panel, add-ons menu button, key binding |
| `Minimap.lua` | The minimap button |
| `CHANGELOG.md` | What changes, version by version, for players |

The text of the CurseForge and Wago page is in `docs/description.md`, English first, then French.

## Designs

A design is a table of five numbers counted from 0, in the order of the game's own window: emblem, emblem color, border, border color, background. A code is the same five numbers counted from 1, with dots. Everything saved is a code.

`ns.SetDesign` is the only way to change the tabard being worked on: it fills the undo list, saves, and draws everything again.

## The character

`CreateFrame("TabardModel")` gives the same model as the game's vendor window. It has no function to set a design: `CycleVariation(part, steps)` moves one part, and the file numbers it returns tell where it stands. `ns.PutOn` reads, jumps by the difference, and reads again; if the client ignores jumps, it walks step by step.

The character takes a moment to load, and an unloaded model tells nothing. `Try` in `Mannequin.lua` asks again for three seconds, then gives up: `state` is `"refused"` and `Stage.lua` shows the tabard flat. `/tabardmaker debug` prints that state and the files, which is what to ask for in a bug report.

The game's borders 7 to 10 are blank textures. They are not offered, but a guild may have one: the model is then moved until it shows one of ours.

## After a game update

Write the data again with the build number shown on the login screen: `python3 tools/data.py 1.60.1.71619`. If there are new emblems, put each one in a theme of `Themes.lua`: `python3 tools/check.py` lists the ones without.

## Saved data

Everything is in `TabardMakerDB`, for the account, with a `schema` number. To change its format, raise `SCHEMA` in `Core.lua` and add a numbered migration to `MIGRATIONS`. Never edit a migration that has been published: add a new one.

A new option is declared in `DEFAULTS` (`Core.lua`) and in the `OPTIONS` list (`Options.lua`), with its texts in each language.

## Translating

Each file of `Locales/` starts with a test of `GetLocale()`. `esES.lua` serves both `esES` and `esMX`. `python3 tools/check.py` finds missing texts and wrong placeholders. Where the game has a word for something, such as the parts of a tabard, use the one of its own client in that language.

## Tests

`lua5.1 tests/run.lua` plays every scenario in all 10 client languages; `lua5.1 tests/run.lua frFR` plays one, with the full log.

`tests/harness.lua` is a fake client. It is strict on purpose: a widget method it does not know, a chat message during a lockdown or with an escape code all fail. It also knows where every widget stands, and `03_window.lua` checks that nothing overlaps. Its model can work, ignore jumps or refuse (`S.model`).

What it cannot tell is how the character looks. Before a release, in game: open the window far from a vendor, turn the character, compare three tabards, share one with a friend who has the addon, and try the button at a tabard vendor.

## Releasing

1. Rename the first section of `TabardMaker/CHANGELOG.md` to the new version: `## 0.2.0-beta (2027-02-15)`.
2. Update `docs/description.md` if needed, and the page on each site by hand.
3. Commit, then push a tag of the same name: `git tag 0.2.0-beta && git push origin main 0.2.0-beta`.

The release workflow runs the lint and the tests, checks that the changelog names the tag, then publishes to GitHub Releases. It also publishes to CurseForge and Wago once these are in place:

- in `TabardMaker.toc`, the two project numbers: `## X-Curse-Project-ID:` and `## X-Wago-ID:`;
- in the repository's secrets, `CF_API_TOKEN` and `WAGO_API_TOKEN`.

If only Wago missed a release, run the "Publish on Wago only" workflow with its tag. Running the release again would send CurseForge a second copy.
