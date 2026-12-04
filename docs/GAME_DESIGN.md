# Groundblaster Idle --- Game Design Document

**Version:** 0.1\
**Date:** 4 December 2026\
**Status:** Working design --- decisions marked *Open* require
confirmation\
**Engine target:** Godot 4.x\
**Primary platform:** PC\
**Genre:** 2D side-view idle mining RPG

------------------------------------------------------------------------

## 1. High concept

Groundblaster Idle is a 2D side-view idle mining RPG. A lone miner
automatically digs down through an increasingly dangerous underground
world. The player returns at intervals to collect resources, equip loot,
choose talents, improve the workshop and decide when to challenge
bosses.

The central appeal is a satisfying cycle of:

1.  Dig deeper.
2.  Discover new materials and encounters.
3.  Defeat enemies and collect equipment.
4.  Improve the miner and the mining operation.
5.  Overcome a layer boss.
6.  Enter a more dangerous and rewarding layer.

The game combines the incremental progression of idle games with
equipment-driven character builds and loot decisions inspired by action
RPGs.

### Design pillars

1.  **Mining is the identity.** Digging is the central activity, not a
    side activity attached to a conventional RPG.
2.  **Progress is readable.** Depth, damage, resource gains and upgrades
    should be easy to understand.
3.  **Loot creates decisions.** New items should sometimes change a
    build, not only increase every number.
4.  **Idle progress is fair.** Offline simulation must respect the same
    progression rules as active play.
5.  **Short visits are rewarding.** A player should be able to
    understand what happened and make useful decisions in a few minutes.
6.  **Content is data-driven.** New layers, blocks, enemies, items and
    upgrades should mostly be added as data, not bespoke code.

------------------------------------------------------------------------

## 2. Target experience and scope

### Target platform

-   Initial release target: Windows PC.
-   Design UI for a 1920 × 1080 landscape layout, scaling to other
    window sizes.
-   Keep input and UI architecture adaptable to touch, but do not
    optimise for mobile in the first milestone.

### Camera and presentation

-   2D side-view cutaway of a vertical mine shaft.
-   The miner remains visually near the bottom of the visible shaft.
-   The world scrolls or is reconstructed as depth increases.
-   Mining and combat are automatic by default.
-   Panels slide over the main screen; avoid unnecessary scene changes.

### Scope priorities

**MVP:** - One playable miner. - One shaft environment. - Dirt plus two
ore types. - Automatic mining and depth progression. - Gold and basic
resource inventory. - One enemy type and one boss. - Basic saving. -
Placeholder art.

**After MVP:** - Equipment and random loot. - More enemies and layers. -
Talents, passives and workshop upgrades. - Offline progress. - Crafting
and additional item affixes.

**Later / not MVP:** - Hireable dwarf helpers. - Prestige / Collapse the
Mine. - Mobile release. - Complex crafting, set items, seasonal content
or multiplayer.

------------------------------------------------------------------------

## 3. Main gameplay loop

### Short visit loop

1.  Open the game and view the offline summary.
2.  Collect and inspect resources and loot.
3.  Equip, compare or dismantle items.
4.  Spend gold and ore on upgrades.
5.  Allocate talent or passive points.
6.  Decide whether to challenge a ready boss.
7.  Leave the miner running.

### Continuous loop

The miner automatically alternates between mining blocks and fighting
encounters. The player influences the long-term outcome through
equipment, talents, upgrades and boss decisions.

### Important rule

Mining and combat must be separate gameplay systems, but they must
interact through progression. A combat-focused build should still be
able to mine; a mining-focused build should still be able to survive
ordinary encounters, although it may kill them more slowly.

------------------------------------------------------------------------

## 4. Main screen and UI

### Main screen layout

**Centre --- shaft** - Miner sprite and mining animation. - Current
block and block health. - Ore/block visuals and destruction effects. -
Enemy entering the tunnel when an encounter starts. - Damage numbers,
loot drops and discovery effects.

**Left --- depth ruler** - Current depth in metres. - Current layer
name. - Progress to next layer. - Marker for next boss. - Optional
milestone markers.

**Top --- resource bar** - Gold. - Currently relevant ores. - Gems /
rare currencies when unlocked. - Miner level and XP bar.

**Right --- event log** - Recent resource gains. - Item discoveries. -
Enemy and boss defeats. - Level-ups and unlocks. - Keep the log concise;
allow expansion for history.

**Bottom --- navigation** - Gear. - Talents. - Upgrades. - Workshop. -
Map / layer overview. - Badges for available upgrades, unspent points
and new items.

### UX principles

-   Important gains should be visible without opening a panel.
-   Do not require constant clicking to maintain normal progress.
-   Use clear tooltips for every stat and modifier.
-   Item comparison should show what changes when equipping an item.
-   Avoid excessive pop-ups; batch common offline rewards into a
    summary.
-   All panels must work at different aspect ratios and window sizes.

------------------------------------------------------------------------

## 5. Mining system

### Basic behaviour

The miner targets the block directly below him and repeatedly applies
mining damage.

Each block has: - Block ID. - Toughness / health. - Layer requirement or
depth range. - Drop table. - Optional special behaviour. - Visual and
audio references.

When block health reaches zero: 1. Play destruction effect. 2. Award
block drops. 3. Increment depth by the block's depth value (normally 1
m). 4. Select or generate the next block. 5. Continue mining.

### Core mining stats

-   **Dig Power:** damage dealt per mining hit.
-   **Dig Speed:** mining hits per second, or seconds per hit. Pick one
    convention and use it consistently.
-   **Critical Dig Chance:** probability of a critical mining hit.
-   **Critical Dig Damage:** critical damage multiplier.
-   **Ore Find:** influences ore discovery chance or quantity, as
    defined by the drop system.
-   **Mining Luck:** optional future stat; do not duplicate Ore Find
    without a clear distinction.

### Block formula --- initial model

A simple starting model:

`time_to_break = block_health / (dig_power * dig_hits_per_second)`

If critical hits are implemented, use expected damage for offline
simulation, but resolve actual critical rolls during active play.

Do not add complex diminishing returns until playtesting demonstrates a
need.

### Block categories

-   **Dirt:** common, low toughness, small gold reward.
-   **Stone:** tougher, common material or no special drop.
-   **Ore vein:** resource-focused block; may contain multiple units.
-   **Gem block:** uncommon, high-value resource.
-   **Treasure block:** rare encounter with a chest/reward table.
-   **Special block:** layer-specific mechanic, introduced only when it
    adds a meaningful decision.

### Ore veins

An ore vein may be represented as: - One block with a larger resource
drop, or - A short connected sequence of ore blocks.

For the MVP, use individual blocks with clear visual variants. Add
multi-block veins later if the system remains easy to simulate offline.

------------------------------------------------------------------------

## 6. Depth, layers and world generation

### Structure

The mine is a continuous depth progression divided into themed layers. A
layer defines: - Start and end depth. - Background and tile palette. -
Available blocks and drop tables. - Available enemies. - Boss. -
Resource types. - Ambient effects and audio.

A first-pass example (depths are provisional):

  ------------------------------------------------------------------------
  Layer                            Depth Theme            Example
                                                          materials
  ---------------- --------------------- ---------------- ----------------
  Surface                        0--99 m Soil and roots   Dirt, Copper

  Stone Depths                100--199 m Dark stone       Stone, Iron
                                         caverns          

  Deep Caverns                200--299 m Old underground  Silver, Mithril
                                         tunnels          

  Crystal Caves               300--399 m Glowing crystal  Crystal, Gems
                                         formations       

  Magma Depths                400--499 m Heat and         Obsidian, rare
                                         volcanic rock    ores

  Ancient Depths                  500 m+ Ruins and        Ancient
                                         forgotten mining materials
                                         works            
  ------------------------------------------------------------------------

These names, depths and resource assignments are examples, not final
balance.

### Layer transition

-   A layer boss guards the transition to the next major layer.
-   Defeating the boss unlocks the next layer.
-   The player can continue farming in the current layer.
-   The game should clearly show why the next layer is locked and what
    is required.

### Endless depth

The long-term structure may extend beyond the initial authored layers.
Do not generate arbitrary infinite content in the MVP. First create a
finite, hand-authored progression and later introduce scaling variants
or additional layer tiers.

### Optional discoveries

Potential later additions: - Treasure blocks. - Hidden chambers. -
Ancient relics. - Cursed deposits with risk/reward. - Rare resource
clusters.

Only add these after the base mining loop is satisfying.

------------------------------------------------------------------------

## 7. Resources and economy

### Resource categories

-   **Gold:** common currency for basic upgrades and services.
-   **Ores:** layer-specific materials for workshop upgrades and
    crafting.
-   **Gems:** rarer materials for special upgrades or recipes.
-   **Boss materials:** guaranteed or semi-guaranteed progression
    resources.
-   **Relics:** rare permanent unlocks or collection items (later).

### Economy rules

-   Every resource should have at least one clear use.
-   Avoid introducing currencies that differ only by name.
-   Do not make early resources completely obsolete; consider recipes or
    exchange systems later.
-   Resource sinks must scale with progression but should not make early
    upgrades feel pointless.
-   No direct equipment shop in the initial design: equipment comes from
    enemies, bosses and treasure. A workshop may sell upgrades and
    recipes, not random gear.

------------------------------------------------------------------------

## 8. Combat system

### Automatic combat

Every configured distance or encounter trigger, an enemy blocks
progress. The miner stops mining and fights automatically.

A combat encounter: 1. Spawns the enemy. 2. Enters combat state. 3.
Miner and enemy attack according to their attack timers. 4. Damage,
armor and life are resolved by combat logic. 5. On victory, award XP and
roll loot. 6. Resume mining.

### Combat stats

-   Damage.
-   Attack Speed.
-   Critical Chance.
-   Critical Damage.
-   Max Life.
-   Armor.
-   Life Regeneration.
-   Optional Life Steal.

### Enemy design

Each enemy definition should include: - Name and ID. - Layer
availability. - Base health, damage and armor. - Attack interval. - XP
reward. - Loot table. - Visual scene / animation references. - Optional
special ability.

### Enemy encounters

-   Regular enemies should interrupt mining often enough to make combat
    stats useful.
-   Encounter frequency should be data-driven.
-   Do not make ordinary enemies hard progression walls.
-   If an enemy cannot be defeated, the game must communicate why and
    offer a recovery or progression path.

### Combat presentation

Combat is automatic, but should feel active: - Short attack and hit
animations. - Clear hit reactions. - Readable damage numbers. - Distinct
enemy telegraphs for special attacks. - Clear victory feedback.

Combat visuals must not determine combat timing. The simulation owns the
result; animations present it.

------------------------------------------------------------------------

## 9. Bosses

### Role

A boss is a layer milestone and a deliberate player decision, not just a
larger regular enemy.

### Initial rules

-   One major boss at the end of each main layer (initial target:
    approximately every 100 m).
-   Boss is available when the player reaches the layer gate.
-   Player chooses when to challenge it.
-   Victory unlocks the next layer and grants a meaningful reward.
-   Defeat does not delete inventory or resources.

### Defeat handling

The original concept suggests sending the miner a few metres back. Treat
this as an open design choice. A less frustrating default is: - Return
to the layer's safe mining area. - Keep all earned resources and
equipment. - Apply a short recovery delay or temporary debuff only if
testing shows it is needed. - Never create an item-loss penalty in the
MVP.

### Boss mechanics

Each boss should have: - A readable attack pattern. - A small number of
distinct attacks. - A clear phase or health threshold if appropriate. -
A guaranteed layer-specific reward. - A repeatable encounter option only
if repeat rewards are balanced.

### Difficulty preview

Show a rough estimate such as Easy / Challenging / Dangerous. This is
guidance, not a promise of victory.

------------------------------------------------------------------------

## 10. Items, equipment and loot

### Equipment slots

Initial proposed slots: - Pickaxe / Weapon. - Helmet. - Chest Armour. -
Boots. - Ring 1. - Ring 2.

The pickaxe is the signature item. It can affect both mining and combat,
but its primary identity should remain clear.

### Rarity

Initial tiers: - Normal. - Magic. - Rare.

Potential later tiers: - Epic / Legendary / Unique, only if they create
meaningful new item behaviours.

### Item properties

An item definition should distinguish: - Base item type. - Base stats. -
Rarity. - Affixes. - Required level, if used. - Item level / drop
tier. - Icon and presentation data. - Unique behaviour, if any.

### Affixes

Examples: - Powerful: +Dig Power. - Swift: +Dig Speed. - Lucky: +Ore
Find. - Wealthy: +Gold Find. - Vampiric: Life Steal. - Explosive: chance
to damage nearby blocks or add bonus block damage. - Treasure Hunter:
improved treasure block chance. - Brutal: +Combat Damage.

Affixes must have slot restrictions and valid stat ranges. Do not allow
every affix on every item.

### Loot sources

-   Regular monsters: common equipment and materials.
-   Bosses: guaranteed boss material and improved loot chance.
-   Treasure blocks: resource bundles, gems or equipment.
-   Rare encounters: special rewards.

### Loot design rules

-   A drop should be exciting but not constant.
-   Avoid a flood of low-value items.
-   Item comparison should make upgrades easy to spot.
-   Do not make rarity the only source of item quality.
-   A lower-rarity item may be useful if its affixes fit the player's
    build.

### Salvage

Potential post-MVP system: - Dismantle unwanted equipment. - Receive
materials based on item tier and rarity. - Use materials for crafting or
item improvements.

No equipment vendor is required for the initial design.

------------------------------------------------------------------------

## 11. Character progression

### XP and levels

-   Enemies grant XP.
-   Bosses grant meaningful XP.
-   Level-ups award talent points or another clearly defined progression
    currency.
-   XP curve is data-driven and can be balanced without code changes.

### Talent tree

Keep the existing concept of Grandpa's Digging Journal, subject to lore
review against the existing 3D game's story.

Suggested branches: - Mining: Dig Power, Dig Speed, critical mining. -
Combat: damage, attack speed, criticals. - Survival: life, armour,
regeneration. - Fortune: gold, ore and treasure discovery.

Avoid a tree where every player eventually buys everything. Build
identity should come from trade-offs, at least until a respec system is
deliberately designed.

### Passive tree

A larger passive system can support more specialised builds: - Deep
Miner. - Ore Prospector. - Treasure Hunter. - Berserker. - Durable
Delver.

Do not build a huge passive tree for the MVP. Start with a small,
testable set of meaningful nodes.

### Respec

Open design decision: - Allow a limited respec for gold/materials, or -
Allow free respec early and charge later.

Do not lock this decision into code. Keep the respec rule configurable.

------------------------------------------------------------------------

## 12. Workshop, upgrades and crafting

### Workshop upgrades

Permanent upgrades purchased with gold and/or ores: - Improved pickaxe
head: Dig Power. - Sharpening station: Dig Speed. - Mine cart: resource
collection or transport bonus (avoid inventing a second transport
simulation unless needed). - Lantern: improved discovery / visibility or
ore detection. - Storage: resource capacity only if capacity is a
meaningful mechanic. - Offline efficiency: increased offline cap or
efficiency, within balance limits.

### Crafting --- post-MVP

Potential features: - Craft basic equipment. - Upgrade an item with
materials. - Add or reroll a limited affix. - Convert duplicate
resources. - Craft layer-specific tools.

Keep crafting smaller than the loot system. It should give unwanted
materials a purpose without making random drops irrelevant.

### Upgrade design

Every upgrade should have: - Stable ID. - Display name and
description. - Cost formula or configured cost levels. - Effect
definition. - Maximum level, if applicable. - Unlock condition. - UI
icon.

Avoid embedding upgrade costs in UI scripts.

------------------------------------------------------------------------

## 13. Offline progress

### Requirements

When the game closes, store a trustworthy timestamp and the state
required to simulate progress. On return: 1. Calculate elapsed time. 2.
Apply offline cap. 3. Simulate mining and encounters. 4. Award
resources, XP and eligible loot. 5. Stop at hard progression gates, such
as a boss the player has not defeated. 6. Show a concise summary.

Initial proposed cap: 8 hours. This is a tunable design value.

### Simulation rules

-   Offline simulation must use the same core formulas as active play.
-   It must not depend on playing animations or rendering scenes.
-   Use deterministic or seeded random rolls where practical, so tests
    can reproduce outcomes.
-   The simulation must process block and encounter progression in a
    bounded way.
-   If a boss gate is reached, stop at the gate unless the player has
    explicitly enabled a suitable auto-boss feature in a later version.
-   If an enemy is too strong to defeat, do not allow the miner to pass
    it.
-   Cap the amount of work performed in one load to prevent performance
    spikes.

### Summary

Show: - Time away. - Depth gained. - Gold and ores collected. - Monsters
defeated. - Bosses defeated (if any). - XP gained and levels gained. -
Items found, with rare items highlighted. - Reason progress stopped, if
applicable.

### Fairness

Offline efficiency may be lower than active efficiency if needed for
balance, but do not add arbitrary penalties before testing. Make the
efficiency and cap explicit, visible and configurable.

------------------------------------------------------------------------

## 14. Helpers and prestige --- later systems

### Helpers

Hireable miners may add passive mining power or resource bonuses. They
should add strategic choices rather than require constant management.

Potential helper roles: - Digger: additional Dig Power. - Prospector:
improved ore discovery. - Guard: combat support. - Hauler: additional
resource yield or capacity.

### Prestige: Collapse the Mine

Prestige resets some short-term progression in exchange for a permanent
meta-progression currency or bonus.

Requirements: - Unlock only after meaningful depth has been reached. -
Explain exactly what resets and what is retained. - Reward should open
new strategies or systems, not only add a generic percentage. - Prestige
must be optional and never required to make the base game playable.

------------------------------------------------------------------------

## 15. Art direction and audio

### Visual target

-   Detailed pixel art.
-   Dark, earthy fantasy palette.
-   Strong silhouettes and readable materials.
-   Muted soil and stone, with brighter ore and magical highlights.
-   Avoid overly cute or toy-like character proportions.
-   Clear distinction between miner, enemies, blocks and loot.

### Visual priorities

1.  Miner idle and mining animations.
2.  Block hit and break effects.
3.  Ore discovery and loot effects.
4.  Enemy idle, attack, hit and death animations.
5.  Boss silhouette and attacks.
6.  Layer backgrounds and tiles.
7.  UI icons and item icons.

### Pixel-art consistency

Choose a consistent base tile size and pixel density before importing
many assets. Do not mix packs with very different pixel scales unless
they are deliberately rescaled and visually harmonised.

For crisp pixel art: - Use nearest-neighbour texture filtering. - Avoid
fractional sprite scaling where possible. - Keep camera movement and
sprite positioning pixel-consistent. - Test UI separately; pixel art
does not require pixelated UI text.

### Audio

Use short, distinct sounds for: - Pickaxe hit. - Block break. - Ore
discovery. - Item drop. - Enemy hit and defeat. - Boss warning and
victory. - UI actions.

Keep repeated mining sounds from becoming irritating. Provide volume
controls.

------------------------------------------------------------------------

## 16. Lore continuity --- decision required

The new pitch describes a dwarf miner, Grandpa's Digging Journal, Aunt
Pier and the Deepmine. Earlier Groundblaster 3D material used a mole
protagonist, Grandpa Wroet, cursed miners, the Glowing Heart and the
Mole Burrow hub.

Do not silently discard or merge established lore. Before writing final
narrative content, confirm: - Is the protagonist now a dwarf, replacing
the mole? - Is the 2D game a reboot, a spin-off or the same world? -
Which names and story elements remain canon? - Is the camp/hub retained,
simplified or removed?

Use neutral placeholder names in code until this is decided. Gameplay
implementation should not depend on lore names.

------------------------------------------------------------------------

## 17. First playable milestones

### Milestone 1 --- Shaft prototype

-   2D shaft scene.
-   Miner placeholder with mining animation.
-   Automatic block damage and block destruction.
-   Depth counter.
-   Dirt and two ore types.
-   Gold/resource counters.
-   Basic data-driven block definitions.

**Acceptance criteria:** the miner can run unattended, break blocks,
gain resources and increase depth without errors.

### Milestone 2 --- Mining progression

-   Dig Power and Dig Speed.
-   Block toughness differences.
-   Basic upgrade panel.
-   Resource costs and upgrade feedback.

**Acceptance criteria:** upgrades measurably change mining rate and
costs are configurable.

### Milestone 3 --- Combat

-   One regular enemy.
-   Automatic combat state.
-   Health, damage and attack timers.
-   XP and level-up.
-   One boss and a layer gate.

**Acceptance criteria:** combat pauses mining, resolves independently of
animation and resumes correctly after victory.

### Milestone 4 --- Loot and gear

-   Item definitions.
-   Rarity rolls.
-   Affixes.
-   Inventory and equipment slots.
-   Item comparison.

**Acceptance criteria:** enemies can drop equipment, the player can
equip it and derived stats update correctly.

### Milestone 5 --- Character progression

-   XP curve.
-   Talent points.
-   Small talent tree.
-   Passive bonuses.
-   Save/load.

**Acceptance criteria:** progression persists after restart and talents
correctly affect the relevant systems.

### Milestone 6 --- Offline progress

-   Timestamp saving.
-   Offline simulation.
-   Offline cap.
-   Welcome-back summary.
-   Tests for boss and enemy blockers.

**Acceptance criteria:** offline rewards match the simulation rules and
cannot bypass a locked boss gate.

### Milestone 7 --- Content and polish

-   Additional layers, enemies, bosses and items.
-   Art and sound pass.
-   Balance testing.
-   Accessibility and UI scaling.

### Later

-   Crafting expansion.
-   Helpers.
-   Prestige.
-   Mobile adaptation.

------------------------------------------------------------------------

## 18. Open design decisions

Do not make these decisions silently: 1. Pixel art scale and final asset
style. 2. Dwarf protagonist versus existing mole protagonist. 3. Boss
spacing: fixed 100 m or layer-specific. 4. Whether a defeated boss can
be repeated and how rewards work. 5. Whether the player can actively
click to mine faster. 6. Whether respec is free, limited or paid. 7.
Whether offline efficiency equals active efficiency. 8. Whether
resources have capacity limits. 9. Whether crafting is included in the
first public build. 10. Whether the mine is truly endless or has
authored endgame tiers.

------------------------------------------------------------------------

## 19. Success criteria

The core concept is working when: - The player understands what is
happening at a glance. - Returning after time away produces a satisfying
but understandable summary. - Mining feels rewarding even without
constant input. - Equipment choices create recognisable build
differences. - Bosses create clear milestones. - New layers feel
visually and mechanically distinct. - The player regularly has a
meaningful upgrade or equipment decision.
