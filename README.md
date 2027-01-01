<p align="center">
  <img src="docs/images/banner.png" alt="Tabard Maker: try your guild's tabard before you buy it" width="900">
</p>

<p align="center">
  <a href="https://github.com/sys-harmony/wow-tabard-maker/actions/workflows/tests.yml"><img src="https://github.com/sys-harmony/wow-tabard-maker/actions/workflows/tests.yml/badge.svg" alt="Tests"></a>
  <a href="https://github.com/sys-harmony/wow-tabard-maker/releases"><img src="https://img.shields.io/github/v/release/sys-harmony/wow-tabard-maker?include_prereleases&sort=semver" alt="Latest release"></a>
  <a href="https://www.curseforge.com/wow/addons/tabard-maker"><img src="https://img.shields.io/curseforge/dt/1926976?label=CurseForge" alt="CurseForge downloads"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/sys-harmony/wow-tabard-maker" alt="MIT license"></a>
</p>

**Tabard Maker** designs guild tabards for **World of Warcraft: Forever**, anywhere in the world, on a tailor's dummy. Every emblem, border and color is in sight, three ideas can stand side by side, and a click proposes one to the guild. At the tabard vendor, your own character wears it. Nothing else, and in 9 languages.

Get it on [CurseForge](https://www.curseforge.com/wow/addons/tabard-maker), [Wago](https://addons.wago.io/addons/aNDDy2No) or from the [Releases](../../releases) page. Public beta: versions are `0.x.y-beta`.

<p align="center">
  <img src="docs/images/1-window.png" alt="The window: a tailor's dummy wearing the tabard, and every emblem, border and color beside it" width="720">
</p>

## Highlights

- **A whole tabard, anywhere.** Away from the vendor, the game does not put a chosen design on a character. So a dummy of our own wears it: the game's textures, cut out by a mask and lit by a drawing, front and back ([`Mannequin.lua`](TabardMaker/Mannequin.lua)).
- **The player's own character, at the vendor.** The window stands in for the game's, borrows its model, and steers it to any design by reading back the textures it wears ([`Vendor.lua`](TabardMaker/Vendor.lua)).
- **The client's own art.** No picture of an emblem is shipped: the addon only holds the numbers of the game's textures, in a dozen regular stretches instead of 7,000 entries. [`data.py`](tools/data.py) writes them from the game's tables and stops if a new build breaks the rule ([`Data.lua`](TabardMaker/Data.lua)).
- **Proposals anyone can read.** A shared tabard is a plain chat line, `[Tabard Maker: 43.6.4.13.28 Dragon]`. It turns into a link for players who have the addon, whatever their language, and stays a usable code for the others ([`Share.lua`](TabardMaker/Share.lua)).
- **Random that looks like something.** Locked parts stay, and the emblem must stand out on the cloth ([`Design.lua`](TabardMaker/Design.lua)).
- **No purchase by surprise.** The Buy button shows the price, asks first, and works only when the game's own Accept button does. One button brings the game's window back.
- **Forever's rules.** Chat lines and names the game keeps secret are never read, and chat lockdowns are announced rather than hit.
- **Tested in every client language.** A fake WoW client loads the addon from its TOC on Lua 5.1 and plays 9 scenarios in one game, in all 10 client languages. It also measures the window: nothing may overlap or stick out, in German or in Korean.

## Repository layout

| Path | Content |
|---|---|
| [`TabardMaker/`](TabardMaker) | The addon, exactly as players get it |
| [`tests/`](tests) | Tests on Lua 5.1: a fake WoW client (`harness.lua`), the scenarios it plays (`scenarios/`) and their runner (`run.lua`) |
| [`tools/`](tools) | `check.py`: validation of the emblems and translations; `data.py`: the game's textures and colors, from its tables; `dummy/`: the drawings of the dummy |
| [`docs/`](docs) | [Development guide](docs/development.md) (updating the data, translating, releasing), the CurseForge and Wago page text, images |
| [`.github/workflows/`](.github/workflows) | Lint and tests on every push; release on every tag |
| `.luacheckrc`, `.pkgmeta` | Lint rules, and packaging rules for the BigWigs packager |

## Development

```sh
luacheck .                # lint
python3 tools/check.py    # emblems and translations
lua5.1 tests/run.lua      # the test scenarios, in every client language
```

**Releases** are cut by pushing a tag. The release workflow runs the lint and the tests on the tagged commit, then the [BigWigs packager](https://github.com/BigWigsMods/packager) publishes the zip. The version number comes from the tag; what changed is in [`TabardMaker/CHANGELOG.md`](TabardMaker/CHANGELOG.md).

## Bugs and ideas

Open an [issue](../../issues/new/choose): a bug form, and one for ideas.

## License

[MIT](LICENSE) © sys-harmony, for the code, the logo and the dummy.

The emblems, borders and colors belong to Blizzard Entertainment. The addon displays them from the player's own game: none of them is in this repository or in the zip, only their numbers. World of Warcraft is a trademark of Blizzard Entertainment; this fan project is not affiliated with or endorsed by Blizzard. No code, text or image comes from another addon. The symbols in the illustrations of `docs/images/` come from [Noto Emoji](https://github.com/googlefonts/noto-emoji) (SIL Open Font License).
