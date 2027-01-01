# Developing Tabard Maker

`docs/`, `tests/` and `tools/` are for development: they never go into the players' zip (see `.pkgmeta`).

## Ground rules

WoW: Forever runs the modern client API (Midnight era) on Lua 5.1. Five rules shape the addon:

- **Blizzard's art stays in the game.** Show it by file number or path, never copy it into the repository, not even in an image of `docs/`, screenshots aside.
- **Nothing from other addons.** Most have no license, which means all rights reserved. Reading one to understand the game is fine; taking its code, texts or images is not.
- **Never buy by surprise.** `ns.Buy` shows the price, asks, then presses the game's own Accept button, and only if the game took the whole design.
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
| `Mannequin.lua` | The tailor's dummy, wearing a design |
| `Widgets.lua` | Buttons, tabs, flat tabards, scrolling grids, questions |
| `Share.lua` | Proposing a tabard in the chat, links, the proposals of other players |
| `Stage.lua` | The left of the window: the dummies or the character, the mouse, the three cards |
| `Pickers.lua` | The Create tab |
| `Wardrobe.lua` | The My tabards and Received tabs |
| `Vendor.lua` | The tabard vendor: our window in place of the game's, the character, buying |
| `Window.lua` | The window, its tabs and its bottom buttons |
| `Options.lua` | Options panel, add-ons menu button, key binding |
| `Minimap.lua` | The minimap button |
| `CHANGELOG.md` | What changes, version by version, for players |

The text of the CurseForge and Wago page is in `docs/description.md`, English first, then French.

## Designs

A design is a table of five numbers counted from 0, in the order of the game's own window: emblem, emblem color, border, border color, background. A code is the same five numbers counted from 1, with dots. Everything saved is a code.

`ns.SetDesign` is the only way to change the tabard being worked on: it fills the undo list, saves, and draws everything again.

## The dummy

Away from the tabard vendor, the game does not put a chosen design on a character: a `TabardModel` created there only paints the chest. So `Mannequin.lua` has its own dummy, 256 wide and 512 high, in four layers: the stand, the game's textures cut by a mask, the belt and folds, the buckle.

Each texture of the game goes around the body. Its left half is the front, from the middle of the chest to the side; its right half is the back, from the side to the spine. Each half of the dummy shows the same piece, mirrored. `FRONT` and `BACK` say which part of a texture goes where.

The drawings are in `tools/dummy/`. To change one, edit the SVG and export it to `TabardMaker/Media/dummy-<name>.tga`, 32-bit with an alpha channel: 512x1024 for `back` and `front`, 256x512 for `mask`, 64x64 for `buckle`. The client only finds new files after a restart.

## At the vendor

When the game opens `TabardFrame`, `Vendor.lua` makes it invisible and lends its `TabardModel` to our window. Hiding it would end the visit. `StepAside` puts everything back, when the visit ends or when the player asks for the game's window. Nothing is replaced if the option is off, if Tabard Studio is loaded, or if another addon already took the model.

The model has no function to set a design: `CycleVariation(part, steps)` moves one part, and the file numbers it returns tell where it stands. `PutOn` reads, jumps by the difference, and reads again; if the client ignores jumps, it walks step by step. The character is painted when it loads, hence the `SetUnit` at the end.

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

`tests/harness.lua` is a fake client. It is strict on purpose: a widget method it does not know, a chat message during a lockdown or with an escape code all fail. It also knows where every widget stands, and `03_window.lua` checks that nothing overlaps. The vendor's model can work or ignore jumps (`S.model`).

What it cannot tell is how things look. Before a release, in game: open the window far from a vendor, look at the front and the back, compare three tabards, and share one with a friend who has the addon. Then, at a tabard vendor: see the character wear the design and turn it, bring the game's window back, and close everything with Escape.

## Releasing

1. Rename the first section of `TabardMaker/CHANGELOG.md` to the new version: `## 0.2.0-beta (2027-02-15)`.
2. Update `docs/description.md` if needed, and the page on each site by hand.
3. Commit, then push a tag of the same name: `git tag 0.2.0-beta && git push origin main 0.2.0-beta`.

The release workflow runs the lint and the tests, checks that the changelog names the tag, then publishes to GitHub Releases. It also publishes to CurseForge and Wago once these are in place:

- in `TabardMaker.toc`, the two project numbers: `## X-Curse-Project-ID:` and `## X-Wago-ID:`;
- in the repository's secrets, `CF_API_TOKEN` and `WAGO_API_TOKEN`.

If only Wago missed a release, run the "Publish on Wago only" workflow with its tag. Running the release again would send CurseForge a second copy.
