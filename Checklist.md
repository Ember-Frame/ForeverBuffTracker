# Forever Buff Tracker • WoW Forever

Use the minimap menu or enter /fbt edit outside combat to choose tracked items. Drag the icon to save its position for your character.

## Bags and bank

Open your bank to refresh the blue Bank column for your current list. A question mark means there is no recorded count for that item. Stock targets count carried items only.

Automatic bag updates are grouped together in rest areas and at the bank. Elsewhere, using a tracked consumable updates that item. After looting or trading outside a rest area, use /fbt stock with the tracker open and expanded outside combat to refresh the counts.

Mages who track class buffs will see an Intellect reminder in the minimized header when both Arcane Intellect and Arcane Brilliance are missing.

## Missing group buffs

While grouped, missing buffs from other classes appear above the bottom controls. Hover over a buff or the tracker title for possible providers. The minimized +N grp indicator counts missing group buffs. The list checks your buffs, the group's classes and levels, and skips offline or dead players. Single and group ranks count equally. It cannot confirm learned spells or range. Only one blessing is suggested per available paladin. The list includes Fortitude, Mark of the Wild, Intellect, Spirit, Shadow Protection, tank Thorns and class-appropriate blessings.

Use /fbt group to toggle this section per character. In a raid, left-click a missing buff to ask for it in English in raid chat. Repeat requests for the same buff are suppressed for three seconds. No automatic messages are sent. It updates automatically after buffs, group changes and resurrection. Buff checks, reminders and raid requests pause during combat. The tracker checks again when combat ends.

Click the minus button to the right of Edit to minimize the tracker outside combat. Click the plus in the same spot to restore it. Each character keeps this setting across reloads. The left buttons still control scale.

Drag the Edit tracker header outside combat to move the expanded editor. Each character keeps separate positions for the editor and tracker. /fbt reset centers both.

Each row shows the item icon, localized name, bag count and remaining buff time. Green indicates active buffs. Yellow means five minutes or less. Red marks missing buffs. A dash means no readable timer. Hover for the full tooltip. For additional consumables, use Bags or Add ID in the editor.

- Drag the title to move the window. Click Edit to expand it. Scroll long lists outside combat. Ctrl + wheel or the − and + buttons resize the window.
- Left-click a row to use it. Select a weapon when prompted. Reagent icons only track inventory. Item use follows combat and target restrictions.
- Protection Potions stay below the gold divider. Fire, frost, nature, shadow and arcane are included by default. Change these in Raid picks. Holy is optional.
- Well Fed has a single timer on the first selected buff food. It represents the shared effect, regardless of which food you ate. Oil and imbue timers track the main hand. A tilde means only the slot was identifiable and a single matching item was selected. No timer appears if WoW provides no readable match.
- /fbt toggles the strip. /fbt edit opens the editor. /fbt reset restores size and position.

## Raid tools

- The header counts tracked long buffs, including learned class buffs and one Well Fed effect. Protection potions, short bursts and inventory-only items are not required. Time bars use readable aura durations. When a full duration is unavailable, remaining time can still appear without a bar. A missing match may indicate that the client withheld the aura.
- Missing only shows missing and expiring buffs. Sort puts missing buffs first and expiring buffs next. Automatic movement pauses in combat and while the pointer is over the tracker. If filtering is enabled, hidden items may stay hidden until combat ends.
- Ready checks and resurrection reminders highlight rows and print locally. No sounds or group messages. Class buffs use your known ranks, including alternatives for Mage armor and group Intellect. Rogues track poisons through their item list.
- Tools opens the Leveling, Dungeon, Raid and PvP profiles. Selecting a new profile copies your current list once. Close Tools and use Edit to customize it. Each profile remembers its builds and minimum stock. Auto selects the instance profile or Leveling below 60 and Raid at 60 outside instances. Selecting another profile turns Auto off. Use Tools to enable it again.
- In Stock enter the minimum bag count and price in gold per use. Short shows how many items you need to reach your bag target. Prices are shared across your character's profiles. Click Apply to refresh counts.
- Raid costs uses the prices you enter, including charges for oils. A zero price means unknown. The addon checks for a decrease in tracked inventory when a matching cast succeeds and checks again after a short delay if needed. Hidden spells, unmatched effects, or unusual bag changes can cause omissions or errors. Totals are estimates.
- Entering a raid instance starts a session automatically. Re-entering within 30 minutes resumes it. New session starts a fresh manual tally and replaces the previous totals. Stop session keeps the results. /fbt tools opens the same controls.

## Leveling

Below level 60, Leveling picks starts with the class preset and offers additional buffs such as elixirs and food. The catalog and the tracker filter by the character's level. Recommended items with lower ranks upgrade automatically. Items that unlock later stay saved when editing. Level changes during combat apply when combat ends.

The level filter uses the required level from your game client. It cannot guarantee that you meet profession, weapon or other requirements. Some late-game supplies without a listed level are delayed in the recommendations.

## Character setup

The first setup suggests the character's class and dominant active talent tree. Profiles are saved by character and tree. On login the detected tree loads silently after setup. A change of dominant tree during play opens the editor outside combat. Unresolved trees or ties keep the last selection. Talent trees with similar roles may start with the same preset. Select a different preset if preferred.

- Raid picks shows the role's recommended consumables and alternatives. Choose a suitable staff imbue alongside Wizard Oil.
- Item catalog searches class presets, learned supplies and your saved items by localized name, category or item ID.
- Click Bags to add consumables from carried bags once. Use Add ID to look up another consumable. If its data is still loading, try again shortly. Learned IDs stay on your character even if you cancel an edit.
- Selected shows checked items. Edit changes the live preview, where item use is disabled. Save keeps your choices for the current tree. Back and Cancel discard edits. Defaults restores suggestions in the preview.

## Data

Names, categories and level requirements come from the game client. The catalog starts with class presets and grows as you add items. Items without readable data may take a moment to appear. Your saved selections stay in your profile while they load.

## Changes in 1.3.0

- New local item catalog based on class presets and saved selections. The game supplies names, required levels and aura durations. The old static list is no longer bundled. Click Bags in the editor to find carried consumables or use Add ID to expand your catalog.
- Improved oil and imbue detection. An unrecognized enchant no longer confirms a specific oil.
- Grouped automatic stock updates in rest areas and at the bank. Bank checks focus on your tracked supplies. Use /fbt stock for a manual refresh.
- Added a shared minimap menu for editing, appearance, visibility and size. Updated the settings panel for standalone Emberframe Cooldowns.

## Compact view

The minimized header shows active and required buffs. Red indicates a missing buff and orange indicates that a buff has five minutes or less left. Charged items show applications with an x. Tools shows bag counts and charges.

## Shared controls

Open /forever outside combat for addon settings, stock profiles, a 16-unit alignment grid and profile sharing. Drag the buff header or unlocked cooldown block with the grid on. The grid switches off in combat. Export the active module and copy its code with Ctrl+C. Paste with Ctrl+V, check the import and confirm to replace the current profile. Profiles require the same class. Positions, prices, bag counts, session totals and character names stay local. For custom consumables, first add their IDs to both clients.

## Forever Suite 1.0

Open /forever and select CDM setup to change this character's layout. Backup stores one restore point for the three loaded modules per character. Click twice to confirm. Restore swaps the restore point with current settings and reloads the UI. Save unfinished edits first. /forever perf prints current memory use and, if already enabled in the client, total CPU time. No profiling options are changed.
