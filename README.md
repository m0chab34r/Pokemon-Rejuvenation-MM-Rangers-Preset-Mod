# MM Rangers Presets Mod

**Pokémon Rejuvenation V14 · Unofficial community beta**

Save a build for one Pokémon or your whole party. Switch from a singles setup to a doubles team from the party menu, then bring back your original moves, EVs, natures, abilities and held items after the fight.

## Install

1. **Close the game and back up your save folder.**
2. Download [zzz_MMRangersPresets.rb](Data/Mods/zzz_MMRangersPresets.rb) using GitHub’s **Download raw file** button. If you already have the release ZIP, extract it and use the same file inside.
3. Put the script in your game’s `Data/Mods` folder. Create `Mods` if needed. Keep only one copy and remove any older Ranger Sets scripts.
4. Start the game, open your party and select a Pokémon. Choose **MM Rangers Presets**.

No extra mods or particular species are required.

## Try your first team swap

Opening the menu captures your eligible lineup as **Current**. It stays as you first saved it until you explicitly overwrite it.

1. Open the menu with your usual team, then save the game normally.
2. Change a move or held item for a doubles battle.
3. Choose **Whole party → Save current → New name** and enter `Doubles`.
4. Choose **Whole party → Load → Current** to restore the original setup.
5. Load **Doubles** to get your changes back. Save the game again to keep both sets.

For one Pokémon, select its name instead of **Whole party**. Each individual gets a separate **Current** snapshot the first time you select it.

## Menu guide

| Option | What it does |
| --- | --- |
| Load | Applies a saved build to the selected Pokémon or lineup. |
| Save current | Creates a name up to 18 characters long or asks before replacing a saved set. |
| Delete custom | Removes a named preset. Current is protected from deletion. |
| Undo last load | Reverses the last successful load once. Keep the affected Pokémon in your party. |
| Auto PP Max | Starts off. Maximizes PP Ups on eligible moves, including new ones, while preserving spent PP. Turning it off leaves existing boosts in place. |
| Restore All PP | Refills all moves for the selection. Reusable outside battle. |

**Save normally after making changes.** The game stores presets with your save. Undo covers builds only. It cannot reverse preset deletion, PP boosts or refills.

## What changes when you load a set?

- **Build** — moves in slot order, PP Up levels, EVs, nature, ability and held item. Levels, IVs, status and party order stay as they are. HP is capped at the new maximum.
- **Items** — the mod uses your bag and selected holders. If a regular item is missing, you can cancel or keep every selected Pokémon’s current item and load the rest. Keep required Z-Crystals in the bag and handle form-changing items manually.
- **Moves** — retained moves keep spent PP and any higher PP boosts. Returning moves start at full PP. Loading can bypass relearning costs, so consider your challenge rules.

## Troubleshooting

**Where did my preset go?** Check whether you saved it for one Pokémon or the whole party. Order and nicknames are flexible. Replacing a teammate, evolving it or changing its form (even cosmetically) gives you a different list. Bring back the same individuals and forms to access their sets.

**Why won’t my party load?** Use your regular party outside battles and rental teams. Eggs, mail, Shadow Pokémon, temporary transformations and Intercept-Z can prevent a team snapshot. Try an eligible individual. Check for missing modded items, a full bag stack or EVs above 252 per stat or 510 total.

**How do I remove it?** Close the game and remove the script. Changes already applied to Pokémon persist. Restore your backup to revert them.

## Feedback

This beta targets V14. Automated checks used simulated party and bag interactions. If something goes wrong, open an issue here with your game version, other installed mods, party species and forms, exact menu steps, and any error text. Please crop personal information from screenshots.
