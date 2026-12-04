# Groundblaster Idle --- Asset Guide

**Version:** 0.1\
**Date:** 4 December 2026\
**Purpose:** Find a coherent, legally usable visual foundation for a
dark-fantasy 2D mining idle RPG.

------------------------------------------------------------------------

## 1. Visual direction

### Recommended direction

Detailed pixel art with a darker, earthy fantasy palette.

Target feel: - Soil, roots, stone and underground structures feel
tactile. - Ore and crystals provide bright focal points. - The miner and
enemies have readable silhouettes. - The overall tone is adventurous and
slightly grim, not cute or overly cartoonish. - Animations are clear and
satisfying at small scale.

### Suggested palette

-   Dirt: dark umber, warm brown.
-   Stone: charcoal, slate and muted grey.
-   Copper: orange-brown.
-   Iron: cool grey.
-   Silver: pale blue-grey.
-   Mithril / magic ore: teal or cyan.
-   Crystal: saturated violet, blue or turquoise.
-   Magma: deep red, orange and restrained yellow highlights.
-   UI: dark charcoal panels, warm neutral text and selective gold
    accents.

These are art-direction suggestions, not fixed colour values.

------------------------------------------------------------------------

## 2. Important consistency decision

Before downloading many packs, choose: - Base tile size (for example
16×16, 18×18 or 32×32). - Character height in pixels. - Outline style
(outlined or unoutlined). - Lighting style. - Colour saturation. -
Animation frame conventions.

Do not mix several unrelated asset packs directly into the game. A
consistent visual style is more important than having many assets.

Use one primary pack for the prototype. Use other packs only for missing
categories, and recolour or redraw them to match.

------------------------------------------------------------------------

## 3. Recommended free asset sources

The following are useful starting points. Check the original creator's
page and the licence included with each download before shipping. A free
download does not automatically mean unrestricted commercial use.

### A. Kenney --- Pixel Platformer

**Link:** https://kenney.nl/assets/pixel-platformer

-   2D pixel-art platformer pack.
-   18×18 tile size.
-   More than 200 files.
-   Includes terrain, blocks, props, characters and enemies.
-   Listed as Creative Commons CC0.
-   Strong candidate for a quick playable prototype and testing tile
    scale.

**Fit:** Good for placeholders and basic terrain. It may be too bright
or generic for the final dark-fantasy identity without palette
adjustments.

### B. Kenney --- Platformer Art Pixel

**Link:** https://kenney.nl/assets/platformer-art-pixel

-   Large 2D platformer asset pack.
-   21×21 tile size.
-   Around 900 files.
-   Listed as Creative Commons CC0.

**Fit:** Useful for browsing environment and prop elements. Check
whether the individual visual style matches the selected primary pack
before mixing assets.

### C. Free Pixel Art Stony Tileset --- Art & Assets

**Link:** https://artandassets.itch.io/free-pixel-art-tileset

-   Stone-themed tileset.
-   16×16 pixel-art category.
-   Page describes dungeon, poisonous cave, icy cavern and underground
    lair uses.
-   Page states Creative Commons Zero (CC0).
-   Good thematic fit for stone corridors and underground layers.

**Fit:** Strong candidate for the Stone Depths / dungeon environment.
Verify the download's included licence file as well.

### D. OpenGameArt

**Link:** https://opengameart.org/

-   Community library of 2D sprites, tilesets, monsters, effects and
    audio.
-   Search for: `cave tileset`, `mine tileset`, `dwarf`, `skeleton`,
    `slime`, `golem`, `ore`, `pixel mining`.
-   Licences vary by asset: CC0, CC-BY, CC-BY-SA and others are common.

**Fit:** Useful for filling gaps such as monsters, mining props and
effects. Record the licence and attribution requirements for every
selected asset. Avoid assuming that the whole site has one licence.

### E. itch.io --- game assets

**Link:** https://itch.io/game-assets/free

Search terms: - `pixel art cave tileset` - `dark fantasy pixel art` -
`dwarf sprite` - `mining game assets` - `pixel art monsters` -
`pixel art ore` - `underground tileset`

**Fit:** Probably the broadest place to find specialised dwarf, monster
and cave packs. Many packs are pay-what-you-want or free, but licences
vary. Check each creator's terms.

### F. Poly Haven

**Link:** https://polyhaven.com/\
**Licence:** https://polyhaven.com/license

-   Textures, HDRIs and 3D models.
-   Poly Haven states that its assets are CC0 and may be used
    commercially without required attribution.
-   The existing project already contains Poly Haven material.

**Fit:** Not a direct source of pixel-art sprites. Potentially useful as
reference material for painting or creating custom-looking dirt, rock
and ore textures. Do not simply place realistic PBR photographs into a
pixel-art game; convert and stylise them consistently.

### G. Kenney --- UI and effects collections

**Link:** https://kenney.nl/assets

Browse the 2D UI, particle and platformer categories. Kenney assets are
generally clearly labelled with their own licence on each pack page;
check the selected pack rather than assuming all assets have identical
terms.

**Fit:** Useful for prototype UI icons, buttons and effects. Final UI
may need custom styling to match the game's darker fantasy tone.

------------------------------------------------------------------------

## 4. Initial asset shortlist

For the first prototype, keep the asset list small:

  -----------------------------------------------------------------------
  Need                    First choice            Reason
  ----------------------- ----------------------- -----------------------
  Basic terrain           Kenney Pixel Platformer CC0, consistent tile
                                                  set

  Stone cave              Art & Assets Stony      Thematic underground
                          Tileset                 stone

  Miner                   Placeholder             Avoid choosing a
                          capsule/silhouette      mismatched character
                          first                   too early

  Monsters                Placeholder shapes      Combat timing matters
                          first                   before final art

  Ore blocks              Custom recolours /      Copper and iron must be
                          simple icons            instantly readable

  UI                      Godot Control nodes +   Avoid over-investing in
                          simple icons            UI art before layout
                                                  stabilises

  Particles               Simple custom particles Mining feedback is
                          / existing Kenney       important
                          effects                 

  Audio                   Temporary generated or  Confirm sound licence
                          licensed sound effects  separately
  -----------------------------------------------------------------------

### Recommended prototype approach

Use: - One terrain pack. - One placeholder miner. - One placeholder
enemy. - Simple ore colour variants. - Minimal UI icons.

Do not spend days collecting assets before the first mining loop works.

------------------------------------------------------------------------

## 5. Asset categories to collect later

### Miner

Required animations: - Idle. - Mining / pickaxe swing. - Hit reaction. -
Attack. - Victory. - Defeat (optional). - Boss interaction (optional).

The pickaxe is a separate sprite layered on the miner (hand anchor per
animation frame), so every pickaxe type is visible without redrawing the
miner. Plan several pickaxe tiers with distinct silhouettes; rarity can
use a glow or tint.

### Enemies

Start with a small set: - Slime. - Cave crawler or bat. - Skeleton
miner. - Stone golem. - Layer boss.

Each enemy should have a clear silhouette and readable attack animation.
Do not collect dozens of enemies before the encounter system is working.

### Environment

-   Dirt tile and edge variations.
-   Stone tile and edge variations.
-   Ore overlays or dedicated ore blocks.
-   Roots, bones, crystals and cave props.
-   Background rock layers.
-   Layer transition effects.
-   Several ground types per layer with clearly increasing toughness
    (for example Loose Soil, Dirt, Packed Clay, Rootbound Earth).
-   A palette, wall tiles and background per biome (for example
    Rootsoil, Clay Pits, Flooded Galleries, Glowcap Grotto).
-   Junction openings, diagonal tunnel pieces and route signs.
-   Trait icons (Calm Passage, Rich Vein, Monster Den, Treasure Trail,
    Unstable Tunnel) and Side Tunnel markers for the Map panel.

### Items and UI

-   Pickaxe icons.
-   Helmet, chest, boots and ring icons.
-   Rarity frames.
-   Resource icons.
-   Talent and upgrade icons.
-   Boss health bar and encounter indicators.

### Effects

-   Pickaxe impact.
-   Dirt fragments.
-   Stone fragments.
-   Ore sparkle.
-   Treasure reveal.
-   Critical hit.
-   Enemy hit and defeat.
-   Boss attack warning.

------------------------------------------------------------------------

## 6. Licence tracking

Create an `ASSET_CREDITS.md` file in the project when assets are
imported.

For each asset, record:

  Field                   Example
  ----------------------- --------------------------------------------
  Asset name              Pixel Platformer
  Creator                 Kenney
  Source URL              https://kenney.nl/assets/pixel-platformer
  Licence                 CC0 1.0
  Download date           YYYY-MM-DD
  Local folder            `assets/tilesets/kenney_pixel_platformer/`
  Attribution required?   No, if CC0 is confirmed
  Notes                   Keep original licence file

Rules: - Keep licence/readme files with downloaded assets. - Check the
licence of each individual pack. - CC-BY requires appropriate
attribution. - CC-BY-SA can impose share-alike obligations on
adaptations; review before use. - Avoid non-commercial licences if the
game may ever be sold. - Do not use ripped assets from commercial
games. - Do not assume a search result or asset aggregator is the
definitive licence source; use the creator's page and included licence.

------------------------------------------------------------------------

## 7. Godot import recommendations for pixel art

-   Set texture filtering to nearest for pixel-art textures.
-   Avoid lossy compression for small pixel sprites where it causes
    visible artefacts.
-   Use `Sprite2D` or `AnimatedSprite2D` for individual sprites.
-   Use `TileSet` and `TileMapLayer` for tile-based environments where
    appropriate.
-   Keep sprite origins and animation frame dimensions consistent.
-   Avoid fractional scaling and sub-pixel movement where it makes
    sprites shimmer.
-   Test the game at its intended window sizes, not only in the editor
    viewport.
-   Keep source sprite sheets in the project; do not overwrite original
    downloaded files.

------------------------------------------------------------------------

## 8. Asset selection checklist

Before committing to a pack, verify:

-   [ ] The creator's page clearly states the licence.
-   [ ] Commercial use is allowed if commercial release remains
    possible.
-   [ ] Attribution requirements are understood.
-   [ ] The pixel scale matches the chosen project scale.
-   [ ] Character proportions match the intended miner.
-   [ ] Terrain tiles connect cleanly.
-   [ ] Ore and enemy silhouettes remain readable at game scale.
-   [ ] Animation frames are available for the actions needed.
-   [ ] The pack's palette can be harmonised with the rest of the game.
-   [ ] The licence file and source URL are recorded.

------------------------------------------------------------------------

## 9. Recommended next action

Do not ask Claude to download random asset packs or import a large
collection automatically.

First: 1. Download the Kenney Pixel Platformer pack. 2. Download the
Stony Tileset pack. 3. Put the original archives in a clearly named
reference/download folder outside the active game assets. 4. Inspect the
sprite sheets and licences. 5. Choose the base tile size and visual
scale. 6. Ask Claude to import only the assets needed for the first
shaft prototype.

Claude should not invent asset paths or claim an asset has been imported
unless the files are actually present in the project.
