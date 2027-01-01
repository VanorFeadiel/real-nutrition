# Real Nutrition for Project Zomboid (Build 42)

Food that weighs and feeds what it should, and a body that notices how you eat. **In testing**, and not on the Steam Workshop yet.

| Folder | What it is |
|---|---|
| `RealWeightsNutrition` | **Real Weights and Nutrition**: realistic food and drinks. Works on its own. |
| `RealNutrition` | **Real Nutrition: Fullness and Diet**: the diet system. Needs the first one. |
| `RealWeightsNutrition_VFE` | **Vanilla Foods Expanded add-on**: only for players who use that mod. Needs it and the first one. |
| `mod-source`, `nutrition-system-source` | The tables and scripts that the two mods are built from. |

## What it does

- 1 weight = 1 kg. Calories, carbohydrates, fat and protein are based on USDA data where a matching food exists, and on estimates elsewhere.
- Cooked dishes hold what you put in them, and each portion gets its fair share.
- **Fullness** is what is in your stomach. **Nutrition** is how well you have been eating, and is what the Hungry moodle shows.
- Diet affects tiredness, endurance, healing, body weight, Strength and Fitness. Thirst, vitamin C (scurvy) and focus are tracked too.
- Press **F7** for the panel. The sandbox options switch each part off or make it gentler or harsher.

## Install for testing

Copy `RealWeightsNutrition` and `RealNutrition` into `Zomboid\mods` in your user folder, then switch both on in the game's mod list. If you use Vanilla Foods Expanded, do the same with `RealWeightsNutrition_VFE`. Without that mod, leave the add-on out: the other two don't need it.

Made for single player on 42.23. The automatic tests pass, but the latest versions have had little testing in actual play, so back up your save first. Multiplayer has not been tested. Do not use it with Real Calories or other mods that replace hunger, thirst or nutrition.

## Supported mods

- **Isolated Isle** and **Lost Province**, with permission from their author, Oppolla.
- **Alcohol+**, with or without its two 1993 Lore Accurate add-ons, with permission from its author, tropiks. See [what changes](alcohol-plus-changes.md).
- **[Pomp's Items](https://steamcommunity.com/sharedfiles/filedetails/?id=2752664795)** and **[Just the Food](https://steamcommunity.com/sharedfiles/filedetails/?id=2792348686)** by Pompadour Nautice and albion, who allow changes with credit on their mod pages. See [what changes](pomps-items-changes.md).
- **[Vanilla Foods Expanded](https://steamcommunity.com/sharedfiles/filedetails/?id=3577903007)** by JiizzJacuzzii, Aatheom and Tenhats, with their permission, through the separate add-on, which requires their mod. See [what changes](vanilla-foods-expanded-changes.md).

None of their files are included: you still need their mods. Please report weight or nutrition problems here, not to them.

## Build

Needs Python 3, the game, and subscriptions to Isolated Isle, Alcohol+ and Pomp's Items. Paths are at the top of each script.

```
python mod-source/make_mod.py
python nutrition-system-source/make_system.py
```

The Vanilla Foods Expanded add-on is not built by these scripts: edit its Lua tables directly.

## License

[MIT](LICENSE.md): use, change and share it, as long as the copyright line and license text stay with it. This covers my own work only, not content that belongs to The Indie Stone or other modders. The food data in `usda.tsv` and `vitamin-c.tsv` is from the USDA and is in the public domain.
