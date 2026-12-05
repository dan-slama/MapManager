# MapManager

A World of Warcraft addon that decides which addon's pins are drawn on top on the world map, and shows or
hides pins per addon and per category on the world map and the minimap.

Several map addons installed together tend to cover each other: gathering nodes sit on quest icons, notes
hide waypoints. MapManager puts every addon's pins into its own layer and lets you order the layers and
switch them off without opening each addon's own settings.

## Features

- **Layer order.** Each addon gets one layer on the world map. The addon at the top of the list is drawn
  over the others.
- **Show or hide an addon.** Separately for the world map and for the minimap.
- **Show or hide a category.** Each addon's pins are split into categories that can be toggled on their own.
- **No setup.** Addons and categories are added to the list the first time one of their pins is shown.
- Settings are stored account-wide in the `MapManagerDB` saved variable.

## Supported addons

| Addon | Categories | World map | Minimap |
| --- | --- | --- | --- |
| Questie | Questie's icon type | yes | yes |
| HandyNotes | HandyNotes plugin | yes | yes |
| GatherMate2 | Node type | yes | yes |
| Routes | none | yes | no |

Other addons that place their pins through the shared `HereBeDragons-Pins-2.0` library are listed under the
name they registered with the library, without categories.

All of these are optional. MapManager manages the pins of whichever of them are installed.

## Usage

Open the panel with `/mapmanager` or `/mmgr`, with the button on the world map, or with the minimap button.

- The **Map** and **Minimap** checkboxes show or hide an addon's pins on that surface.
- The **Layer** arrows move an addon up or down in the world map draw order.
- The plus button next to an addon lists its categories, each with its own pair of checkboxes.

The minimap button needs `LibDataBroker-1.1` and `LibDBIcon-1.0`, which MapManager does not bundle. It
appears when another installed addon provides them. When `Krowi_WorldMapButtons` is present, the world map
button joins its button row.

## Installation

Copy or clone the addon into `Interface/AddOns` in a folder named `MapManager`, so that the folder name
matches `MapManager.toc`, then restart the game or reload the interface.

## Limitations

- The layer order applies to the world map only.
- Routes draws its minimap lines straight onto the minimap rather than as separate icons, so its minimap
  checkbox has nothing to hide.
- A category shows up in the list only after the owning addon has displayed a pin of that kind.
- Pins are recognised by the template names, frame names and library registries of the supported addons.
  When one of those addons renames them, its pins stop being managed until MapManager is updated.

## How it works

| File | Role |
| --- | --- |
| `Core.lua` | Works out which addon and category a pin belongs to, holds the saved settings, starts the addon |
| `WorldMap.lua` | Applies the layer order and visibility to world map pins |
| `Minimap.lua` | Applies visibility to minimap icons |
| `Options.lua` | The settings panel and the buttons that open it |
| `Templates.xml` | The world map button template |

MapManager never changes another addon's settings. It hooks the moments a pin is shown or re-levelled and
adjusts that pin's frame level and visibility.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
