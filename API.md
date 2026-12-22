# MapUtils API

MapUtils exposes a global `MapUtilsAPI` table (`MapUtilsAPI.version == 2`) so other addons can integrate with the **Map Icons** menu, the toggle sidebar widget (including nested hover submenus), and MapUtils' taint-free World Map and Minimap pin renderer.

MapUtils owns the saved toggle state for every registered category (stored under `EXT_<id>` in `MAUTTAB`), so **All map icons** (the eye toggle) and **Reset map icons to defaults** automatically include external categories.

## Integration modes

1. **Toggle-only mode:** Your addon registers a category, asks `MapUtilsAPI.IsPinCategoryShown(id, mapID)` before drawing its own pins, and redraws when `onChange(id)` fires.
2. **Pin-provider mode:** Your addon also supplies `getPins(mapID, isMinimap)` (and optionally `onTooltip`, `onClick`, `getClickHints`). MapUtils draws the pins on the World Map (including One Map and continent/Azeroth projection, clustering, hover highlights, and left-click super-tracked waypoints) and optionally on the Minimap.

## Load order

Add `MapUtils` to `## OptionalDeps:` in your `.toc` so MapUtils loads first when installed:

```text
## OptionalDeps: MapUtils
```

To stay resilient even when MapUtils loads afterwards, register immediately if `_G.MapUtilsAPI` exists and also listen for `ADDON_LOADED` (`arg1 == "MapUtils"`).

## Reference

### `MapUtilsAPI.version`

Integer API version (`2`). Backwards-compatible with version `1`.

### `MapUtilsAPI.RegisterPinCategory(id, def) -> boolean`

Registers or updates a pin category. Calling it again with the same `id` updates the definition in place (for example, after a language change).

- `id` (`string`, required): unique, non-empty identifier (for example `"BagQuests"` or `"TrainerSpellsRecipes"`).
- `def` (`table`, required):

| Field | Type | Default | Description |
| --- | --- | --- | --- |
| `label` | `string` | required | Localized display name shown in the Map Icons menu, notifications, and sidebar tooltip. |
| `icon` | `string \| number` | fallback `?` | Texture path, file ID, or atlas name used for the menu/sidebar icon and as fallback pin icon. |
| `atlas` | `string \| string[]` | `nil` | Explicit atlas name (or fallback list) preferred over `icon` when available on the client. |
| `zoneOnly` | `boolean` | `false` | When `true`, renders a single left-click checkbox for the Zone Map only (no right-click World Map toggle) and hides the category on continent/world views. |
| `defaultZone` | `boolean` | `true` | Default visibility on the Zone Map (and zoomed-in One Map). |
| `defaultWorld` | `boolean` | `false` | Default visibility on Continent/Azeroth maps (and zoomed-out One Map). Ignored when `zoneOnly` is `true`. |
| `minimap` | `boolean` | `false` | Enables Minimap visibility tracking (`IsPinCategoryShownOnMinimap`) and Minimap rendering in pin-provider mode. Automatically enabled when `defaultMinimap` is set. |
| `defaultMinimap` | `boolean` | `true` | Default Minimap state when `minimap` is enabled. |
| `pinSize` | `number` | `100` | Default pin size percentage (`50`–`200`) for pin-provider mode. |
| `parent` | `string` | `nil` | Optional ID of a parent category registered via `MapUtilsAPI`. Child categories appear in the parent's hover flyout submenu (Map Icons widget) and cogwheel submenu instead of adding extra top-level buttons. Supports arbitrary nesting depth; `IsPinCategoryShown` inherits all ancestor states. |
| `children` | `table[]` | `nil` | Optional inline array of child category definitions (each with an `id` field plus any `RegisterPinCategory` fields). Automatically registered with `parent = id`, supporting nested `children` arrays. |
| `available` | `function() -> boolean` | `nil` | Optional predicate. Returning `false` hides the category from the menu, sidebar, and pin rendering. |
| `onChange` | `function(id)` | `nil` | Called whenever any toggle, **All map icons**, or **Reset map icons to defaults** changes state. |
| `getPins` | `function(mapID, isMinimap) -> table[] \| nil` | `nil` | Enables pin-provider mode. Returns an array of pin tables for `mapID`. |
| `onTooltip` | `function(tooltip, entry, mapID)` | `nil` | Populates `GameTooltip` when hovering a provider pin. When omitted, MapUtils renders `entry.name`, `entry.subtitle`, and `entry.lines`. |
| `onClick` | `function(entry, button, pin) -> boolean` | `nil` | Optional custom click handler for provider pins. Return `true` to consume the click; otherwise left-click toggles MapUtils' super-tracked waypoint. |
| `getClickHints` | `function(entry, pin) -> table[]` | `nil` | Optional extra `{keyLabel, actionLabel}` hint pairs appended to the pin tooltip. |

#### Pin table format (returned by `getPins`)

| Field | Type | Required | Description |
| --- | --- | --- | --- |
| `x` | `number` | yes | Normalized horizontal map coordinate (`0` to `1`). |
| `y` | `number` | yes | Normalized vertical map coordinate (`0` to `1`). |
| `id` | `any` | no | Stable per-map identifier used for waypoint matching when toggling the same pin off. |
| `name` | `string` | no | Display name (defaults to category `label`). |
| `icon` | `string \| number` | no | Per-pin texture path, file ID, or atlas (defaults to category `icon`). |
| `subtitle` | `string` | no | Grey line below `name` when using the default tooltip. |
| `lines` | `(string \| table)[]` | no | Additional tooltip lines when using the default tooltip (`"text"` or `{text, r, g, b, wrap}`). |
| `data` | `any` | no | Arbitrary payload forwarded to `onTooltip`, `onClick`, and `getClickHints` on `entry.data`. |

### `MapUtilsAPI.UnregisterPinCategory(id) -> boolean`

Removes a previously registered category from the menu, sidebar, and pin renderer.

### `MapUtilsAPI.IsPinCategoryShown(id, mapID) -> boolean`

Returns `true` if category `id` should currently be shown on `mapID` (defaults to the open `WorldMapFrame` map when `mapID` is `nil`). Respects `available`, the `MAPICONS` module switch, **All map icons**, `zoneOnly`, and the Zone vs. World/One Map scope.

### `MapUtilsAPI.IsPinCategoryShownOnMinimap(id) -> boolean`

Returns `true` if category `id` has `minimap = true` and is currently enabled and not hidden (including all parent categories).

### `MapUtilsAPI.SetPinCategoryShown(id, shown, worldScope) -> boolean`

Programmatically enables or disables category `id` (`worldScope = true` toggles the Continent/Azeroth scope when `zoneOnly` is `false`). Enabling a child automatically enables any disabled parent categories.

### `MapUtilsAPI.GetPinCategoryChildren(id) -> string[]`

Returns the ordered list of direct child category IDs registered under `id`.

### `MapUtilsAPI.RefreshPinCategory(id) -> boolean`

Invalidates cached pins for `id` (or all external categories when `id` is `nil`), refreshes sidebar toggle visibility (re-evaluating `available`), and redraws World Map and Minimap pins.

## Examples

### Toggle-only (addon draws its own pins)

```lua
local function RegisterWithMapUtils()
	local api = _G.MapUtilsAPI
	if type(api) ~= "table" or type(api.RegisterPinCategory) ~= "function" then return end
	api.RegisterPinCategory("MyAddonPins", {
		label = "My addon pins",
		icon = "Interface\\Icons\\INV_Misc_Bag_08",
		defaultZone = true,
		defaultWorld = false,
		onChange = function()
			MyAddon:RedrawPins()
		end,
	})
end

function MyAddon:ShouldDrawOnMap(mapID)
	local api = _G.MapUtilsAPI
	if type(api) == "table" and type(api.IsPinCategoryShown) == "function" then
		return api.IsPinCategoryShown("MyAddonPins", mapID)
	end
	return true
end
```

### Zone-only single left-click toggle

```lua
MapUtilsAPI.RegisterPinCategory("MyZoneOnlyPins", {
	label = "Zone-only markers",
	icon = "Interface\\Icons\\INV_Misc_Map_01",
	zoneOnly = true,
	defaultZone = true,
	onChange = function()
		MyAddon:RedrawPins()
	end,
})
```

### Pin-provider (MapUtils draws World Map and Minimap pins)

```lua
MapUtilsAPI.RegisterPinCategory("MyVendors", {
	label = "Special vendors",
	icon = "Interface\\Icons\\INV_Scroll_03",
	defaultZone = true,
	defaultWorld = true,
	minimap = true,
	getPins = function(mapID)
		if mapID ~= 1453 then return nil end
		return {
			{
				id = "npc:213077",
				x = 0.544,
				y = 0.602,
				name = "Elaine Compton",
				subtitle = "Recipe Vendor",
				lines = { "Elixir of Wisdom" },
			},
		}
	end,
})
```

When your addon's pin data changes (for example after learning a recipe or completing a quest), call:

```lua
MapUtilsAPI.RefreshPinCategory("MyVendors")
```

### Nested submenus (single widget icon with multi-level hover flyout)

```lua
MapUtilsAPI.RegisterPinCategory("MyTownAddon", {
	label = "My Town Pins",
	icon = "Interface\\Icons\\INV_Misc_Coin_02",
	zoneOnly = true,
	defaultZone = true,
	children = {
		{
			id = "MyTownAddon_Vendors",
			label = "Vendors",
			icon = "Interface\\GossipFrame\\VendorGossipIcon",
			children = {
				{
					id = "MyTownAddon_Repair",
					label = "Repair",
					icon = "Interface\\Minimap\\Tracking\\Repair",
					defaultZone = true,
					onChange = function() MyAddon:Redraw() end,
				},
			},
		},
		{
			id = "MyTownAddon_Trainers",
			label = "Trainers",
			icon = "Interface\\Minimap\\Tracking\\Class",
			defaultZone = false,
			onChange = function() MyAddon:Redraw() end,
		},
	},
})
```

You can also attach children dynamically in separate calls by passing `parent = "MyTownAddon_Trainers"`.
