# Format of the tables in this folder

Drinks are in the folder above, and that format is explained at the top of each file. This one is for foods, bottles and cans.

One table per supported mod, named after its mod id. A line is: `ids = what it is | source | edible share | kind | size`

- **source**: `~USDA pattern` (must match exactly one entry of `usda.tsv`), four numbers per 100 g (kcal, carbohydrates, fat, protein), or for kind R a sum: `name amount + name amount ...` (`2` = two items, `8u` = 8 hunger units, liquids in litres).
- **kind**: U = USDA, E = estimate, R = sum of the ingredients, W = weight only.
- **size**: the weight in kg, or `kg food_kg` when part of it is container. `auto x` = weight of the ingredients + x kg.
