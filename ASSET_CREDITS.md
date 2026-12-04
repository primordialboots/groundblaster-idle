# Asset credits

Every shipped asset is listed here with its source and licence (see docs/ASSET_GUIDE.md, section 6).

## PixelLab test set: Surface (2026-12-04)

| Field | Value |
|---|---|
| Assets | Surface soil base (Loose Soil), Packed Clay (recoloured soil), ore and root overlays (copper, iron, root), HUD icons (Roots, Copper Ore, Iron Ore), miner (idle + 4-frame swing) |
| Creator | Generated with PixelLab AI (https://www.pixellab.ai) on the project owner's PixelLab account, via the PixelLab API v2 |
| Models | Pixen (`create-image-pixen`), Bitforge inpainting (`create-image-bitforge`) for seamless edges, PixMiniMax (`animate-pixminimax`) for the swing |
| Licence | PixelLab Terms of Service (https://www.pixellab.ai/termsofservice, version of 2025-11-23): the user owns the generated output and may use, modify and distribute it, including commercially. Outputs may not be used to train other AI models. |
| Generated | 2026-12-04 |
| Local folders | `assets/sprites/blocks/surface/`, `assets/sprites/blocks/overlays/`, `assets/ui/icons/`, `assets/sprites/miner/` |
| Attribution required? | No |
| Edits by hand | Blocks: offset by half a tile and edges inpainted so they tile seamlessly; a few over-bright moss pixels muted to the palette. Packed Clay is the soil tile with its browns shifted to clay red. The root overlay is cropped from a larger generated root and its cut edge re-outlined. Miner: ground shadow removed; the pickaxe the animation model added was erased (tools are drawn in code), and outline pixels restored. |
