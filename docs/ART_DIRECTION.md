# Groundblaster Idle 2D --- Art Direction and Biome Resources

**Version:** 1.0\
**Date:** 4 December 2026\
**Source:** Tim's art and resource brief, adapted to the decisions taken
the same day (biomes are the levels; Flooded Galleries and Fungal Hollow
are biome levels 3 and 4, built after Milestone 4).\
**Status:** Decided direction. Numbers are first tuning values.

------------------------------------------------------------------------

## 1. Visual direction

Detailed, atmospheric fantasy pixel art: dark environments, luminous
accents and rich environmental detail. A mysterious and beautiful
underground world, not a generic grey/brown mine.

-   Dark, cool environments: deep indigo, navy, blue-grey and violet.
-   Strong luminous accents: cyan, turquoise, electric blue, lavender,
    magenta and occasional amber/orange.
-   Environmental detail: crystals, mushrooms, roots, unusual plants,
    glowing particles and irregular rock formations.
-   Clear contrast between dark terrain and bright resource deposits.

### Reference images

Two mood references from Tim are kept in the project files
(`art-direction/references/`), **not** in this repository: their
licences are unknown and they must never ship.

-   **Reference 1 (fungal underground, top-down):** inspiration for
    Fungal Hollow. Mushrooms with varied silhouettes, bioluminescent
    plants, dense organic decoration, violet/blue base with teal, mint,
    pink, magenta and orange details, small glowing particles.
-   **Reference 2 (crystal cavern, illustration):** inspiration for
    Flooded Galleries and crystal deposits. Faceted cyan, turquoise and
    violet crystals, dark blue-purple stone, luminous water and
    reflections, roots.

Translate shapes, colours and atmosphere into the game's **side view**:
modular terrain blocks, decorations and background layers. Never use a
full illustration as a single background.

### Palette guidance

  -----------------------------------------------------------------------
  Element               Colour direction
  --------------------- -------------------------------------------------
  Deep background       Near-black navy, deep indigo

  Main cave stone       Blue-grey, muted violet-grey

  Shadows / outlines    Deep purple-black

  Magical light         Cyan, turquoise, electric blue

  Rare crystals         Violet, lavender, bright cyan

  Fungal life           Teal, muted mint, pink, magenta

  Warm contrast         Amber, orange, muted gold

  Surface soil          Dark earthy brown, muted moss green
  -----------------------------------------------------------------------

Keep most terrain dark and readable. Use bright colours selectively for
resources, hazards and interactive objects. Not every tile equally
saturated or luminous.

### Pixel-art consistency

-   One pixel scale, outline treatment and detail density across all
    biomes.
-   Irregular silhouettes and clustered decoration over obvious
    repetition.
-   Gameplay blocks readable at normal zoom; resource blocks
    recognisable without tiny details.
-   Glow is an accent, never a full-screen effect.
-   Placeholder art follows the intended palette too.

------------------------------------------------------------------------

## 2. Biomes and resources

  -----------------------------------------------------------------------
  Level  Biome                 Terrain identity      Resources
  ------ --------------------- --------------------- --------------------
  1      Surface --- Rootsoil  Soil, clay, roots     Roots, Copper Ore,
                                                     Iron Ore

  2      Stone Depths --- Grey Blue-grey stone, hard Stone, Silver Ore
         Stone                 rock, mineral veins   

  3      Flooded Galleries     Wet dark stone,       Aquamarine
                               pools, luminous blue  
                               deposits              

  4      Fungal Hollow         Violet cave earth,    Fungal Matter, Glow
                               mycelium, glowing     Spores
                               fungi                 
  -----------------------------------------------------------------------

Milestone 4 builds levels 1 and 2. Levels 3 and 4 follow in a later
milestone with their own boss and enemies. Keep all definitions
data-driven.

### Level 1 --- Surface (Rootsoil)

Earthy soil, compacted clay, thick roots and scattered mineral deposits.
More natural than deeper biomes, but the same dark fantasy world.
Palette: dark warm browns, clay-red and ochre, muted olive and moss
green, copper-orange ore, dark cool iron.

  -----------------------------------------------------------------------
  Block             Look                                Role
  ----------------- ----------------------------------- -----------------
  Loose Soil        Soft brown earth, small stones      Fast starter

  Packed Clay       Dense reddish-brown clay, subtle    Tougher soil
                    cracks                              

  Rootbound Earth   Soil crossed by thick roots         Tougher, better
                                                        mineral chance

  Copper Deposit    Earth/clay with orange-copper seams Copper source

  Iron Deposit      Dark earth/stone, charcoal-grey     Iron source
                    metallic flecks                     
  -----------------------------------------------------------------------

-   **Roots** (common): from Loose Soil and Rootbound Earth. Early
    Workshop and basic utility upgrades. Icon: twisted brown root bundle
    with a muted green tip; organic, not metallic.
-   **Copper Ore** (common): Copper Deposit, low chance from Packed Clay
    and Rootbound Earth. Early pickaxe-head upgrades, basic equipment,
    some combat upgrades. Icon: rough orange chunk with bright facets.
-   **Iron Ore** (uncommon): Iron Deposit, low chance from Rootbound
    Earth. Stronger pickaxe parts, armour, combat upgrades. Icon: dark
    grey ore with cool silver-grey highlights.

Copper and Iron drop **only** in Surface, so Surface stays worth
revisiting. Do not make them obsolete once Stone Depths unlocks.

### Level 2 --- Stone Depths (Grey Stone)

Deeper, colder, more enclosed. Less soil and vegetation; solid rock,
cracks, mineral seams, occasional blue-violet reflected light. Palette:
blue-grey and violet-grey stone, deep navy shadows, slate highlights,
silver-white glints. Strong cyan/violet glow is reserved for later
biomes.

  -----------------------------------------------------------------------
  Block            Look                                 Role
  ---------------- ------------------------------------ -----------------
  Soft Stone       Mid grey-blue rock, rounded          Standard stone
                   fractures                            

  Hard Rock        Dark dense rock, sharp cracks        High resistance,
                                                        more Stone

  Veined Stone     Rock with pale metallic seams        Chance of Silver

  Silver Deposit   Dark rock with bright silver veins   Silver source
  -----------------------------------------------------------------------

-   **Stone** (common): Soft Stone and Hard Rock. Workshop construction
    and general upgrades. Icon: plain blue-grey chunk, less striking
    than ore.
-   **Silver Ore** (uncommon): Veined Stone and Silver Deposit. Advanced
    pickaxe upgrades, some armour/combat upgrades, possibly Lantern.
    Icon: dark rock with bright silver-white veins. Silver drops only in
    Stone Depths and unlocks a new upgrade tier.

Stone Depths must feel like a real increase in mining difficulty.

### Level 3 --- Flooded Galleries (after Milestone 4)

Partly flooded caves: dark wet stone, shallow pools, luminous blue
reflections. Mood reference 2. Brighter than Stone Depths in places,
never everywhere. Palette: dark blue and indigo stone, cyan and
turquoise water highlights, blue-white and pale lavender crystal facets,
deep purple shadows, restrained warm accents.

Blocks and features: Damp Soil (softer; yields the biome's common
material, no extra resource), Waterlogged Stone, Deep Water (hazard),
Aquamarine Vein, Crystal Cluster (decoration).

-   **Aquamarine** (uncommon): Aquamarine Vein. Lantern and exploration
    upgrades, so the player sees further ahead on the Tunnel Map. Icon:
    faceted cyan/turquoise crystal with a bright highlight.
-   **Soaked:** passing Deep Water gives -20% Dig Speed for 5 s, shown
    in the HUD or event log. A later upgrade may reduce it. It must not
    make the biome strictly worse.

### Level 4 --- Fungal Hollow (after Milestone 4)

Giant mushrooms, glowing spores, mycelium, roots and strange plants;
the most organic and colourful biome. Mood reference 1. Palette: dark
violet and indigo floor, purple-grey rock, teal and blue-green foliage,
pink and magenta caps, amber dots, pale cyan and mint spores.

Blocks and features: Soft Mycelium, Dense Mycelium, Root Network,
Glowing Growth, Mushroom Cluster (decoration).

-   **Fungal Matter** (common): utility and Workshop upgrades. Icon:
    dark purple organic clump with teal flecks; harvested, not ore.
-   **Glow Spores** (uncommon): Glowing Growth. Special passives such as
    resource yield or special-find chance. Icon: luminous pink/teal
    spore cluster.

This biome rewards utility and resource efficiency, not raw power.

------------------------------------------------------------------------

## 3. Resource economy

  -----------------------------------------------------------------------
  Resource        Primary role                  Secondary role
  --------------- ----------------------------- -------------------------
  Roots           Early Workshop, basic utility Early progression costs

  Copper Ore      Early pickaxe improvements    Basic combat upgrades

  Iron Ore        Stronger equipment            Armour/combat

  Stone           Workshop, construction        General upgrade costs

  Silver Ore      Advanced pickaxe/equipment    Lantern improvements

  Aquamarine      Lantern and map visibility    Exploration utility

  Fungal Matter   Utility and Workshop          Biome-specific upgrades

  Glow Spores     Special passives              Resource efficiency
  -----------------------------------------------------------------------

1.  Every resource has at least one clear use.
2.  Not every upgrade needs every resource.
3.  Surface resources stay relevant later.
4.  Silver is the Stone Depths progression material.
5.  Aquamarine supports the Lantern/map loop; Glow Spores a different
    direction.
6.  No full crafting system in Milestone 4 just to consume resources.

------------------------------------------------------------------------

## 4. First-pass drops

Playtest values, kept in data (`.tres` loot tables, following the
existing drop-table conventions), never in mining code.

  -----------------------------------------------------------------------
  Block               Guaranteed            Secondary
  ------------------- --------------------- -----------------------------
  Loose Soil          1--2 Roots            ---

  Packed Clay         ---                   5% Copper Ore

  Rootbound Earth     1--2 Roots            10% Copper Ore, 3% Iron Ore

  Copper Deposit      1--2 Copper Ore       ---

  Iron Deposit        1 Iron Ore            10% Copper Ore

  Soft Stone          1--2 Stone            ---

  Hard Rock           2--3 Stone            ---

  Veined Stone        1 Stone               15% Silver Ore

  Silver Deposit      1--2 Silver Ore       ---

  Waterlogged Stone   1--2 Stone            5% Aquamarine

  Aquamarine Vein     1--2 Aquamarine       ---

  Soft Mycelium       1--2 Fungal Matter    ---

  Dense Mycelium      2--3 Fungal Matter    ---

  Root Network        1--2 Fungal Matter    5% Glow Spores

  Glowing Growth      1--2 Glow Spores      ---
  -----------------------------------------------------------------------

------------------------------------------------------------------------

## 5. Asset checklist

-   **Shared:** side-view blocks at one tile size, edge/corner variants,
    background rock silhouettes and cave layers, ore-bearing variants,
    mining-impact particles, HUD resource icons, readable route and
    Trait icons.
-   **Surface:** Loose Soil, Packed Clay, Rootbound Earth, Copper and
    Iron Deposits, small roots, stones and moss.
-   **Stone Depths:** Soft Stone, Hard Rock, Veined Stone, Silver
    Deposit, cracks, fragments, mineral flecks.
-   **Flooded Galleries:** Damp Soil, Waterlogged Stone, Deep Water
    overlay, Aquamarine Vein, crystal clusters, shimmer and drip
    particles.
-   **Fungal Hollow:** Soft and Dense Mycelium, Root Network, Glowing
    Growth, mushroom clusters, spore particles, teal/pink/amber plants.

------------------------------------------------------------------------

## 6. Implementation rules

-   Extend the existing `BlockData`, `ResourceTypeData`,
    `LootTableData`, `LayerData` and save structures; never build a
    parallel system.
-   Simulation never depends on texture paths or node names; rewards
    come from data, not UI code.
-   Block selection keeps respecting the biome mix, Route Trait and
    depth scaling.
-   Record every asset's source and licence in an asset credits file.
    Do not integrate assets with unclear licences.
-   This is a clean 2D project: reuse concepts only, never code from
    the old 3D project.
-   Milestone 4 scope stays intact: no Side Tunnels, Treasure Trail or
    offline progress.

### To tune in playtests

Drop chances and yields; block durability and the Soaked penalty;
Flooded Galleries' common yield; what Glow Spores improve; whether
Silver is needed for the Lantern; brightness and readability at normal
zoom.
