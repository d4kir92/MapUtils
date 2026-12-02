# MapUtils

MapUtils extends the World of Warcraft world map, zone map, and minimap with dungeon and raid maps, travel and quest icons, group and guild positions, zone information, and map window options.

## Features

### World map

- **One Map:** one seamless map with stepless zoom from the whole world down into every zone; neighbouring zones can be highlighted on hover and transitions animated.
- **Map styles:** Blizzard's painted zone maps, the game's minimap terrain (trees, rocks, buildings) when zoomed in, or terrain only; separately for zones and cities. Cave and building interiors fade in when zoomed in closely.
- **Map presets:** a first-start picker (Classic-like, Retail-like, One Map) that can be changed anytime in the settings.
- **Map window:** move the world map by dragging its border, resize and scale it with the grip in the bottom-right corner, zoom with the mouse wheel, and optionally use a compact title bar instead of the map border. Moving and scaling is left to MoveAny and similar addons when they handle the map.
- **Map view when opening:** the player's zone, the player's zone with the last zoom, or exactly the last viewed location.
- **Map widgets:** zone info, player and party (click to center, right-click to keep a character centered), map icon toggles, floors, coordinates, and map settings; each can be moved freely, collapsed, or docked as a sidebar.
- **Fade while moving** with an adjustable visibility; the map becomes fully visible again on mouseover.
- **Unexplored areas** on the world map and zone map with a selectable tint (blue, gray, darkened, faded, gold, green, red, purple, or original colors).
- **Map labels:** zone level ranges, recommended starting level, minimum fishing skill, player and cursor coordinates, and WoW Forever Legacy progress.

### Dungeons and raids

- Dungeon and raid maps on the world map, with a floor selector for multi-level instances and only the current wing's floors.
- Boss, quest, quest item, entrance, and floor transition pins on dungeon maps, with optional gold and silver dragon frames for elite and rare bosses.
- Your own position and the positions of group members inside dungeons and raids, shared with group members who also use MapUtils, AzerothCompendium, or GuildHelper.
- A group list on the dungeon map with a follow mode, and a minimap view inside the dungeon map.

### Map icons

Each category can be toggled separately for the zone map, the world map, and the minimap, with its own minimap icon size. Visited icons are recorded per character, so unexplored ones can be hidden.

- Piers, zeppelins, airships, and the tram, with a tooltip that names the destination.
- Moving boats, zeppelins, and trams on the world map and minimap, with arrival and departure times. Timetables are learned while riding and shared between MapUtils users.
- Dungeon and raid entrances; right-click an entrance to open its dungeon map.
- Flight points with their discovery status, meeting stones, zone crossings, towns, villages, and capital cities.
- Herb and ore icons on the minimap, where the client allows it.
- WoW Forever: spirit healers, ley lines and elemental convergences, and library books.

### Quests

- Available quests ("!") on the world map, filtered by level, faction, race, class, and prerequisite quests, with filters for normal, dungeon, raid, event, daily, repeatable, PvP, and cloth donation quests. Hidden while Questie is loaded.
- Quest turn-ins ("?") on zone, continent, and Azeroth maps.
- Quest item tooltips that show which quest an item belongs to and whether it is still active.
- Quest count menu: track all quests or only the current or viewed zone, auto-track categories, and abandon all grey quests.

### Players and markers

- Party members as class-colored portrait markers with race, flight, death, ghost, and leader indicators.
- Guild members and friends outside your group as class-colored dots. Your own position is shared only with your guild or with friends who use MapUtils, never inside instances. Positions shared by several other guild and friend map addons are read as well.
- Custom markers: middle-click the world map to place a marker with a name and icon.

### Navigation

- Click a map icon to set it as your waypoint.
- The waypoint marker can stay visible at all times, fade when you are close, and show the icon of the tracked pin instead of Blizzard's 3D diamond. Distance in meters or yards.

### Zone map (Shift+M)

- Scale the zone map with the grip in the bottom-right corner (50% - 300%) while it is unlocked.
- Fade the zone map while moving, with an adjustable visibility.

## Supported clients

- WoW Forever
- Classic Era
- The Burning Crusade Classic
- Wrath of the Lich King Classic
- Cataclysm Classic
- Mists of Pandaria Classic

Some features depend on data that is only available for some clients (for example One Map terrain, unexplored areas, moving boats, and the WoW Forever icons). Their settings only appear where they work.

## Installation

1. Copy the `MapUtils` folder into your World of Warcraft `Interface/AddOns` directory.
2. Enable **MapUtils** in the character-selection add-on list.
3. Log in or reload the user interface.

## Configuration

Enter `/maputils` in chat or click the minimap button to open the settings window. Shift+right-click the minimap button to hide it; it can be shown again in the **General** category. The settings can also be opened from the minimap addon menu and from AzerothCompendium.

The settings are grouped into collapsible categories:

- **General:** map preset, minimap button, minimap addon menu, what's new, and data sharing with other MapUtils users.
- **World map:** party, guild, and friend positions, custom markers, quests, map window, navigation, fade while moving, dungeon and raid maps, map labels, and unexplored areas.
- **Zone map (Shift+M):** map window (scale) and fade while moving.
- **Map icons:** one subcategory per icon type with world map and minimap toggles and minimap icon size.

A search box at the top filters the settings. New settings are marked with a **[NEW]** badge for 14 days. Where the client supports it, settings can be exported and imported as a text string.

Chat commands:

- `/maputils` opens the settings.
- `/maputils map` shows or hides the dungeon map of the instance you are in.

Settings are saved account-wide.

## Compatibility

MapUtils steps aside where other addons already handle a feature: MoveAny and similar addons move and scale the map, Leatrix Maps reveals unexplored areas, and Questie shows quest givers. AzerothCompendium and GuildHelper share dungeon map settings and group positions with MapUtils.

## Localization

MapUtils includes translations for all World of Warcraft client locales:

`deDE`, `enUS`, `esES`, `esMX`, `frFR`, `itIT`, `koKR`, `ptBR`, `ruRU`, `zhCN`, and `zhTW`.

## Credits

- Combat pin handling (`CombatPins` in `mapframe.lua`) adapted from [OpenMap](https://github.com/openmap-world/openmap) (MIT, © 2026 OpenMap contributors). See `THIRD_PARTY_LICENSES.md`.
- Quest giver and quest turn-in data derived from [QuestieDB](https://github.com/Questie/QuestieDB) and [Questie](https://github.com/Questie/Questie) (GPLv3). See `THIRD_PARTY_LICENSES.md`.
- WoW Forever dungeon maps (City of Dalaran, Excavation Site: Wetlands, Ruins of Lordaeron, Hall of the Thanes, The Drowned City, Krol'dok Stronghold, Alcaz Prison, Shaper's Terrace) by [Santiago Reyes - Atlas de Azeroth: Forever](https://asguevara433.wixsite.com/srmaps/post/proyecto-atlas-de-azeroth-forever), used with the author's general permission for addons. Watermarks and credits are kept in the art.

## License

MapUtils is licensed under the GNU General Public License v3, see `LICENSE`.

## Author

D4KiR
