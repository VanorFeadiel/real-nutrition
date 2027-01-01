"""Builds the Real Weights and Nutrition mod from nutrition.txt (per 100 g) and weights.txt (kg).

  C:\\llm\\venv\\Scripts\\python.exe make_mod.py          build into ..\\RealWeightsNutrition and write ..\\mod-values.csv
Every value = nutrition per 100 g x kg of edible food x 10, or the sum of the ingredients for home-made food (CRAFT).
Hunger is only changed for the whole ham.
"""
import itertools, csv, glob, json, os, re, shutil, sys
H = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(H)
PZ = r"C:\Program Files (x86)\Steam\steamapps\common\ProjectZomboid\media"
MODID, NAME, VERSION = "RealWeightsNutrition", "Real Weights and Nutrition", "1.35"
OUT = os.path.join(ROOT, MODID)

def parse(path):
    txt = re.sub(r"/\*.*?\*/", "", open(path, encoding="utf-8-sig", errors="replace").read(), flags=re.S)
    for m in re.finditer(r"\bitem\s+([\w\-]+)\s*\{(.*?)\}", txt, flags=re.S):
        yield m.group(1), {k.strip().lower(): v.strip() for k, v in (l.rstrip(",").split("=", 1) for l in (x.strip() for x in m.group(2).splitlines()) if "=" in l)}

van = {}
for f in sorted(glob.glob(PZ + r"\scripts\generated\items\*.txt")):
    for i, p in parse(f): van.setdefault(i, {}).update(p)
names = json.load(open(PZ + r"\lua\shared\Translate\EN\ItemName.json", encoding="utf-8-sig"))
num = lambda i, k: float(van[i][k]) if k in van[i] else None

def table(fn):
    for n, ln in enumerate(open(os.path.join(H, fn), encoding="utf-8"), 1):
        ln = ln.strip()
        if ln and ln[0] != "#":
            ids, rest = ln.split(" = ", 1)
            yield n, ids.split(), [x.strip() for x in rest.split(" | ")]

W, WHY = {}, {}
for n, ids, (kg, why) in table("weights.txt"):
    for i in ids:
        assert i in van, (n, i); assert i not in W, ("dup weight", i)
        W[i], WHY[i] = float(kg), why
usda = [l.rstrip("\n").split("\t") for l in open(os.path.join(H, "usda.tsv"), encoding="utf-8")]
N = {}
for n, ids, f in table("nutrition.txt"):
    basis, rx, nums, ed, kind = f[:5]; v = [float(x) for x in nums.split()]; src = "estimate" if kind == "E" else "usda, not looked up"; desc = ""
    if rx != "-":
        for a in usda:
            if re.search(rx, a[0], re.I): v, desc, src = [float(x) for x in a[1:5]], a[0], "usda, looked up"; break
    for i in ids:
        assert i in van, (n, i); assert i not in N, ("dup nutrition", i)
        N[i] = dict(basis=basis, v=v, ed=float(ed), src=src, desc=desc, abs=float(f[5][4:]) if len(f) > 5 and f[5].startswith("abs=") else None)

VES = dict(Bowl=.5, ClayBowl=.5, Bucket=1, EmptyJar=.2, GridlePan=1.5, MayonnaiseEmpty=.1, MuffinTray=1, BakingTray=1, BakingPan=1, Pan=1.5, PanForged=1.5,
           Pot=1, PotForged=1, RemouladeEmpty=.1, RoastingPan=1.3, Saucepan=.7, SaucepanCopper=.7, TinCanEmpty=.05)
# Results of evolved recipes: the game adds up their ingredients, so listed values only matter when the item is found or spawned. Keep vanilla weights.
EVOLVED = set("""PotOfSoupRecipe BucketOfSoup PotForgedSoupRecipe PotOfStew BucketOfStew PotForgedStew PieWholeRaw PieWholeRawSweet CakeRaw
PanFriedVegetables GriddlePanFriedVegetables PanFriedVegetablesForged PanFriedVegetables2 Sandwich BaguetteSandwich BurgerRecipe Salad SaladClay
FruitSalad FruitSaladClay PastaPan PastaPanCopper RicePan RicePanCopper PastaPot PastaPotForged RicePot RicePotForged TacoRecipe BurritoRecipe
WafflesRecipe PancakesRecipe BakingTray_Muffin_Recipe ConeIcecreamToppings""".split())
KEEP = {"BakingSoda", "SugarBeetPulpPot", "SugarBeetSugarPot", "SugarBeetSyrupPot"}  # no food value, or already right (100 g of sugar)
ves = lambda i: VES.get(van[i].get("replaceonuse", "").replace("Base.", ""), 0)

def weight(i):
    if i in W: return W[i]
    if i in EVOLVED or (ves(i) and ves(i) not in (.05, .1, .2)): return num(i, "weight")
    return num(i, "weight")
per_hunger = lambda i, units: weight(i) * units / abs(num(i, "hungerchange"))   # recipes take food by hunger units
CONTENT = {"SeedPasteBowl": weight("SeedPaste"), "BeanBowl": weight("OpenBeans") - VES["TinCanEmpty"], "RamenBowl": weight("Ramen"), "Oatmeal": per_hunger("OatsRaw", 10), "CerealBowl": per_hunger("Cereal", 5) + .3,
           "CannedRoe": weight("FishRoe"), "CannedRoe_Open": weight("FishRoe"), "OmeletteRecipe": 2 * weight("Egg") * .88, "OmeletteRecipeForged": 2 * weight("Egg") * .88}
for i in N:
    if re.match(r"(Water)?(Pasta|Rice|Pot|Saucepan)", i) and re.search(r"Pasta|Rice", i) and N[i]["abs"]: CONTENT[i] = per_hunger("Pasta" if "Pasta" in i else "Rice", 10)

def r(x, step=(100, 0), small=1):
    return round(x) if x >= step[0] else round(x, small) if x >= 10 else round(x, small + 1)
items = {}
for i in sorted(set(N) | set(W)):
    if i in KEEP: continue
    w = weight(i); e = dict(w=w, vw=num(i, "weight"), kg=None, vals=None)
    if i in N:
        q = N[i]; canned = i.startswith(("Canned", "Tinned", "TunaTin", "Dogfood", "OpenBeans")) and not i.startswith("Canned_")
        box = ves(i) or ((.2 if i + "_Open" in van else VES["TinCanEmpty"]) if canned else 0)   # a jar, or a tin
        kg = CONTENT.get(i) or q["abs"] or None
        if kg is None:
            kg = w - box
            if kg <= 0: kg = .5          # vanilla lists these pans as lighter than the empty pan; assume a 0.5 kg portion
        e.update(kg=kg, vals=[x * kg * q["ed"] * 10 for x in q["v"]], q=q)
        if van[i].get("itemtype", "base:food") != "base:food" and "calories" not in van[i]: e["vals"] = None   # flour-type drainables cannot be eaten
    items[i] = e

# --- recipes: amounts changed, and home-made food whose values are the sum of what the recipe uses up
RECIPE_EDITS = {   # recipe: (vanilla text, new text) pairs
    "MakeCakeBatter": [("item 2 tags[base:flour]", "item 8 tags[base:flour]"), ("item 1 tags[base:bakingfat]", "item 8 tags[base:bakingfat]"), ("item 2 tags[base:sugar]", "item 12 tags[base:sugar]"),
                       ("-fluid 1.0 [CowMilk]", "-fluid 0.25 [CowMilk]"), ("item 1 [Base.Yeast],", "")],   # 267 g flour, 100 g butter, 182 g sugar, 2 eggs, 250 ml milk, no yeast
    "MakeCabbageRolls": [("item 1 [Base.Cabbage]", "item 12 [Base.Cabbage]"), ("item 1 [Base.MincedMeat]", "item 20 [Base.MincedMeat]"), ("item 1 tags[base:ricerecipe]", "item 5 tags[base:ricerecipe]"),
                         ("item 1 [Base.Onion]", "item 5 [Base.Onion]"), ("item 1 [Base.Marinara]", "item 10 [Base.Marinara]")],   # half a cabbage, 227 g meat, 76 g dry rice, half an onion, a jar of marinara
    "MakeOnigiri": [("item 1 Base.Onigiri", "item 2 Base.Onigiri")],
    "SliceHam": [("item 6 Base.HamSlice", "item 12 Base.HamSlice")],
    "MakeBaguetteDough": [("item 10 tags[base:flour]", "item 6 tags[base:flour]")],   # 200 g of flour for a 0.3 kg baguette
    "MakeBiscuits": [("item 1 tags[base:flour]", "item 8 tags[base:flour]"), ("item 1 tags[base:bakingfat]", "item 4 tags[base:bakingfat]")]}   # 267 g of flour and 50 g of fat for 6 biscuits
HUNGER = {"Ham": -120}   # twice the slices, each as filling as before
RESEARCH = {"Tomato": "RWN_MakeMarinara"}   # item to study -> recipe it teaches (Cooking 2, or 1 with the Inventive trait)
for i in RESEARCH: assert "researchablerecipes" not in van[i], i   # would need merging with the game's own list
CRAFT = {"MakeCabbageRolls": (4, "CabbageRoll"), "MakeGuacamole": (5, "Guacamole"), "MakeCakeBatter": (1, "CakeBatter CakePrep CakeRaw"), "MakePieDough": (1, "PieDough PiePrep PieWholeRaw PieWholeRawSweet"), "PrepareMuffins": (1, "BakingTray_Muffin BakingTray_Muffin_Recipe"),
         "MakeChocolateCookieDough": (1, "CookiesChocolateDough"), "MakeChocolateChipCookieDough": (1, "CookieChocolateChipDough"), "MakeOatmealCookieDough": (1, "CookiesOatmealDough"),
         "MakeSugarCookieDough": (1, "CookiesSugarDough"), "MakeShortbreadCookieDough": (1, "CookiesShortbreadDough"), "MakeFriedShrimp": (1, "ShrimpFriedCraft"), "MakeFriedOnionRings": (2, "FriedOnionRingsCraft")}
SIXTH = {"BakingTray_Muffin": "MuffinGeneric", "CookiesChocolateDough": "CookiesChocolate", "CookieChocolateChipDough": "CookieChocolateChip", "CookiesOatmealDough": "CookiesOatmeal", "CookiesSugarDough": "CookiesSugar", "CookiesShortbreadDough": "CookiesShortbread"}
HERBS = [x for h in "Basil Oregano Thyme Rosemary Parsley Sage Chives Cilantro".split() for x in (h, h + "Dried", "Seasoning_" + h)] + ["MintHerb", "MintHerbDried"]
GARLIC = ["Garlic", "PowderedGarlic", "WildGarlic2", "WildGarlicDried"]
for i in HERBS + GARLIC: assert i in van, i
bl = lambda ids: ";".join("Base." + i for i in ids)
MARINARA = f"""craftRecipe RWN_MakeMarinara
	{{
		timedAction = MixingBowl,
		time = 80,
		NeedToBeLearn = true,
		ResearchSkillLevel = 2,
		ResearchAny = Cooking,
		OnCreate = RealWeightsNutrition.onMarinara,
		Tags = AnySurfaceCraft;Cooking,
		category = Cooking,
		xpAward = Cooking:3,
		inputs
		{{
			item 1 [Base.Pot;Base.PotForged;Base.Saucepan;Base.SaucepanCopper] mode:keep flags[IsEmpty],
			item 1 tags[base:fork;base:mixingutensil;base:spoon] mode:keep flags[MayDegradeVeryLight],
			item 2 [Base.Tomato] flags[ItemCount],
			item 1 [{bl(HERBS)}],
			item 1 [{bl(HERBS + GARLIC)}],
			item 1 [*],
			-fluid 0.1 categories[Water] mode:mixture,
		}}
		outputs
		{{
			item 1 Base.Marinara,
		}}
	}}"""
KEYS = ("calories", "carbohydrates", "lipids", "proteins")
RECIPES = {}
for f in glob.glob(PZ + r"\scripts\generated\recipes\*.txt"):
    txt = re.sub(r"/\*.*?\*/", "", open(f, encoding="utf-8-sig", errors="replace").read(), flags=re.S)
    for m in re.finditer(r"craftRecipe\s+(\S+)\s*\{", txt):
        d, e = 1, m.end()
        while d: d += {"{": 1, "}": -1}.get(txt[e], 0); e += 1
        RECIPES[m[1]] = txt[m.start():e]
RECIPES["RWN_MakeMarinara"] = MARINARA
for k, ed in RECIPE_EDITS.items():
    for a, b in ed: assert RECIPES[k].count(a) == 1, (k, a); RECIPES[k] = RECIPES[k].replace(a, b)
FLUID = {}
for f in glob.glob(PZ + r"\scripts\**\*fluid*.txt", recursive=True):
    for m in re.finditer(r"\bfluid\s+(\w+)\s*\{(.*?\n\s{0,4}\})", open(f, encoding="utf-8-sig", errors="replace").read(), re.S):
        d = {k.lower(): float(x) for k, x in re.findall(r"(Calories|Carbohydrates|Lipids|Proteins)\s*=\s*(-?[\d.]+)", m[2], re.I)}
        if d.get("calories"): FLUID[m[1]] = [d.get(k, 0) for k in KEYS]
FLUID_VAN = {k: list(v) for k, v in FLUID.items()}; DRINKS = {}
for n, ids, f in table("drinks.txt"):
    if f[3] == "E": v, desc = [float(x) for x in f[2].split()], "estimate: " + f[1]
    else:
        hit = [a for a in usda if re.search(f[1], a[0], re.I)]; assert len(hit) == 1, (n, len(hit), f[1])
        v, desc = [float(x) * float(f[2]) * 10 for x in hit[0][1:5]], f"{hit[0][0]}, {f[2]} kg/L"
    for i in ids: assert i not in DRINKS, i; DRINKS[i] = (v, desc); FLUID[i] = v
TAGS = {}
for i, v in van.items():
    for x in v.get("tags", "").lower().split(";"): TAGS.setdefault(x.strip(), []).append(i)
USUAL = ["Flour2", "Sugar", "Butter", "Egg", "FishFillet", "WaterPotRice", "MincedMeat"]   # when a recipe accepts several foods, count this one
def used(recipe, value):
    """Nutrition a recipe uses up. Food is taken by hunger units, or whole with ItemCount; fluids by the litre."""
    tot = [0.0] * 4
    for ln in re.search(r"inputs\s*\{(.*?)\}", RECIPES[recipe], re.S)[1].split("\n"):
        ln = ln.strip()
        if "mode:keep" in ln: continue
        m = re.match(r"-fluid\s+([\d.]+)\s+\[(\w+)", ln)
        if m: tot = [a + float(m[1]) * b for a, b in zip(tot, FLUID.get(m[2], [0] * 4))]; continue
        m = re.match(r"item\s+([\d.]+)\s+(?:tags\[(.*?)\]|\[(.*?)\])", ln)
        if not m: continue
        c = [i for x in m[2].lower().split(";") for i in TAGS.get(x.strip(), [])] if m[2] else [x.strip().replace("Base.", "") for x in m[3].split(";")]
        c = [i for i in c if i in van and num(i, "hungerchange")]
        if not c: continue
        i = next((u for u in USUAL if u in c), c[0]); s = float(m[1]) / (1 if "ItemCount" in ln else abs(num(i, "hungerchange")))
        tot = [a + s * b for a, b in zip(tot, value(i))]
    return tot
for rec, (n, ids) in CRAFT.items():
    v = [x / n for x in used(rec, lambda i: items[i]["vals"] if i in items and items[i]["vals"] else [0] * 4)]
    for i in ids.split():
        for j, share in ((i, 1), (SIXTH.get(i), 6)):
            if not j: continue
            kg = weight(j) - ves(j)
            items[j] = dict(w=weight(j), vw=num(j, "weight"), kg=kg, vals=[x / share for x in v], q=dict(basis=f"sum of the ingredients of {rec}", ed=1, src="recipe", desc=""))

# Drinks from other mods, one file per mod in mods\, named after the mod id. Written to a Lua file that only touches them when that mod is on.
def drink_table(fn, known):
    got = {}
    for n, ids, f in table(fn):
        kind = f[3]
        if kind == "U":
            hit = [a for a in usda if re.search(f[1], a[0], re.I)]; assert len(hit) == 1, (fn, n, len(hit), f[1])
            v, desc = [float(x) * float(f[2]) * 10 for x in hit[0][1:5]], f"{hit[0][0]}, {f[2]} kg/L"
        elif kind == "E": v, desc = [float(x) for x in f[2].split()], f[1]
        elif kind == "A": a, c, l, p = (float(x) for x in f[2].split()); v, desc = [a * 789 * 6.93 + c * 3.87 + l * 9 + p * 4, c, l, p], (f"{a:.1%} alcohol; " if a else "") + f[1]
        else:
            assert kind == "R", (fn, n); tot = [0.0] * 4; desc = "sum of the ingredients: " + f[1]
            for part in f[1].split(" + "):
                name, amount = part.split()
                if name in ("Water", "CarbonatedWater"): continue
                if amount.endswith("u"): one, k = items[name]["vals"], float(amount[:-1]) / abs(num(name, "hungerchange"))
                elif name in items and items[name]["vals"]: one, k = items[name]["vals"], float(amount)   # not the bottle a drink of the same name comes in
                elif "." in name: one, k = MOD_FOODS[os.path.basename(fn)[:-4]][name]["vals"], float(amount)
                else: one, k = {**known, **got}[name], float(amount)
                one = one[0] if isinstance(one, tuple) else one; tot = [a + k * b for a, b in zip(tot, one)]
            v = [x / float(f[2]) for x in tot]
        for i in ids: assert i not in got, (fn, n, i); got[i] = (v, desc)
    return got

# Foods from other mods, one file per mod in mods\foods, named after the mod id. The format is explained in FORMAT.md.
WORKSHOP = r"C:\Program Files (x86)\Steam\steamapps\workshop\content\108600"
MOD_DIRS = {"Isolated Isle": r"3683274299\mods\Isolated Isle\common", "AlcoholPlus": r"3851705649\mods\AlcoholPlus\42", "PompsItems": r"2752664795\mods\PompsItems\42.0"}
ITEM_FILES = {}   # mod id: script files with other names than usual
TWINS = {"Isolated Isle": ("Lost Province", r"3815128534\mods\Lost Province\common"), "PompsItems": ("PompsItemsFood", r"2792348686\mods\PompsItemsFood\42.0")}   # another mod with the same foods: one table for both
SIZES = {"can": (.35, .3, 2.3), "can4": (.25, .2, 1.7), "can3": (.23, .2, 1.6), "tin": (.08, .05, .7), "jar": (.8, .6, None), "bigjar": (1.2, 1.0, None)}   # weight, food in it, box of 6
# Foods whose recipe gives them another hunger than their own. The game scales the weight by that, so home-made ones would weigh less than what is in them.
SAME_HUNGER = {}
# Foods that leave an empty shell that doesn't exist: the game then gives them no weight at all, and no shell. They get one that does.
SHELLS = {"Isolated Isle": {"Base.Quahog": "Base.ClamShell", "Base.CookedQuahog": "Base.ClamShell", "Base.BlueMussel": "Base.MusselShell", "Base.CookedBlueMussel": "Base.MusselShell", "Base.Oyster2": "Base.OysterShell"}}
def spread(ids, f):
    """{a,b} in a name: one line per word, which {1}, {2}... repeat in the rest of the line"""
    plain = [i for i in ids if "{" not in i]
    if plain: yield plain, f
    for i in ids:
        if "{" not in i: continue
        parts = re.split(r"\{([^}]*)\}", i)
        for words in itertools.product(*[p.split(",") for p in parts[1::2]]):
            full = parts[0] + "".join(w + p for w, p in zip(words, parts[2::2])); g = f
            for k, w in enumerate(words, 1): g = [x.replace("{%d}" % k, w) for x in g]
            yield [full], g
FLUID_HUNGER = {"CowMilk": 50, "SheepMilk": 50}   # hunger units per litre in the game's fluids.txt, for the recipes that count them
def item_scripts(folder, more=()):
    d = {}
    for p in (r"items\*.txt", "*archive*.txt", "*_Items.txt", "hunting_gear.txt", "*_items .txt", *more):   # the last one: a file name with a space before its extension
        for f in glob.glob(os.path.join(WORKSHOP, folder, "media", "scripts", p)):
            m = re.search(r"^\s*module\s+(\w+)(?!\s*\{\s*\})\b", open(f, encoding="utf-8-sig", errors="replace").read(), re.M)   # not an empty one
            for i, q in parse(f): d.setdefault(f"{m[1]}.{i}", {}).update(q)
    return d
def food_table(mod):
    fn = os.path.join("mods", "foods", mod + ".txt"); prefix = ""; theirs, got = item_scripts(MOD_DIRS[mod], ITEM_FILES.get(mod, ())), {}
    for ln in open(os.path.join(H, fn), encoding="utf-8"):
        if ln.startswith("#@ module "): prefix = ln.split()[2] + "."
    look = lambda i: {k: float(theirs[i].get(k, 0)) for k in ("weight", "hungerchange", *KEYS)}
    for i, x in SHELLS.get(mod, {}).items(): assert (x in theirs or x[5:] in van) and theirs[i].get("replaceonuse") not in theirs, (i, theirs[i].get("replaceonuse"), "that mod has fixed its shell")
    def part(name, amount):
        """nutrition, kg and hunger units of one ingredient of a sum, and its name with how many (litres of a drink), for the vitamin C in RealNutrition"""
        if name == "Water": return [0.0] * 4, float(amount), 0, None
        if name in FLUID and not amount.endswith("u"): return [float(amount) * x for x in FLUID[name]], float(amount) * 1.031, float(amount) * FLUID_HUNGER.get(name, 0), ("fluid", name, float(amount))
        full = name if "." in name else prefix + name
        if full in got: vals, kg, hunger = got[full]["vals"], got[full]["kg"], got[full].get("hunger") or look(full)["hungerchange"]
        elif full in theirs: v = look(full); vals, kg, hunger = [v[k] for k in KEYS], v["weight"] - VES.get(theirs[full].get("replaceonuse", "").replace("Base.", ""), 0), v["hungerchange"]
        else: vals, kg, hunger = items[name]["vals"] or [x * weight(name) * 10 for x in N[name]["v"]], items[name].get("kg") or weight(name), num(name, "hungerchange")
        k = float(amount[:-1]) / abs(hunger) if amount.endswith("u") else float(amount)
        return [k * x for x in vals], k * kg, k * abs(hunger or 0), ("food", full if full in got or full in theirs else name, k)
    for n, ids, f in ((n, *x) for n, ids, f in table(fn) for x in spread(ids, f)):
        ln = " ".join([*ids, "=", *f]); assert len(f) == 5, (fn, n, len(f), ln)
        basis, source, ed, kind, size = f; ed = float(ed); desc = ""
        if kind == "B":
            for i in ids: e = items[i[5:]]; got[i] = dict(w=None, kg=e["kg"], vals=e["vals"], ed=1, basis=basis, kind=kind, desc="", old=van[i[5:]])
            continue
        auto = units = 0; own = None; parts = []
        size, wants, same = size.partition(" same")   # "same" = the hunger its recipe gives it, "same 30" = this hunger
        if kind == "R" or kind == "W" and size.startswith("auto"):
            vals = [0.0] * 4
            for x in source.split(" + "):
                if x[0] == "[": vals = [a + float(b) for a, b in zip(vals, x[1:-1].split())]; continue
                v, kg, u, p = part(*x.split()); parts += [p] if p else []; vals = [a + b for a, b in zip(vals, v)]; auto += kg; units += u
            if wants: own = -round(float(same or units), 2)
        elif source[0] == "~":
            hit = [a for a in usda if re.search(source[1:], a[0])]; assert len(hit) == 1, (fn, n, len(hit), source)
            per, desc = [float(x) for x in hit[0][1:5]], hit[0][0]
        else: per = [float(x) for x in source.split()]; assert len(per) == 4, (fn, n)
        box = None
        if size in SIZES: w, kg, box = SIZES[size]
        elif size.startswith("auto"): kg = auto; w = round(auto + float(size[4:] or 0), 3 if auto < .3 else 2)
        elif size.startswith("moist"):
            x = [float(a) for a in size.split()[1:]] + [0]; kg = sum(vals[1:]) / 1000 / (1 - x[0]); w = round(kg + x[1], 3 if kg < .3 else 2)
        else: w, kg = [float(x) for x in (size + " " + size).split()[:2]]
        if kind == "W": vals = kg = None
        elif kind != "R": vals = [x * kg * ed * 10 for x in per]
        for i in ids:
            i = i if "." in i else prefix + i
            assert i in theirs or i[5:] in van, (fn, n, i)
            same = [i] + ([i + "Open"] if size in SIZES and i + "Open" in theirs else [])
            for j in same:
                assert j not in got, (fn, n, j, "twice")
                got[j] = dict(w=w, kg=kg, vals=vals, ed=ed, basis=basis, kind=kind, desc=desc, old=theirs.get(j) or van[j[5:]], hunger=SAME_HUNGER.get(mod, {}).get(j) or own, parts=parts)
            if box and i + "_Box" in theirs: got[i + "_Box"] = dict(w=box, kg=None, vals=None, ed=1, basis="box of 6", kind="", desc="", old=theirs[i + "_Box"])
    if mod in TWINS and os.path.isdir(os.path.join(WORKSHOP, TWINS[mod][1])):
        twin = item_scripts(TWINS[mod][1]); part_of = lambda d: {i: {k: v for k, v in d[i].items() if k != "displaycategory"} if i in d else None for i in got if i in theirs}
        assert part_of(twin) == part_of(theirs), (mod, TWINS[mod][0], "no longer have the same items")
    return got
MOD_FOODS = {os.path.basename(p)[:-4]: food_table(os.path.basename(p)[:-4]) for p in sorted(glob.glob(os.path.join(H, "mods", "foods", "*.txt")))}
# After the foods: some drinks are sums of them (powders).
MOD_DRINKS = {os.path.basename(p)[:-4]: drink_table(os.path.join("mods", os.path.basename(p)), FLUID) for p in sorted(glob.glob(os.path.join(H, "mods", "*.txt")))}
# Recipes of other mods that use other amounts with ours: text of the recipe, the text it gets. Fruit without ItemCount is taken by hunger units: 2 of a lime are a wedge of 16 g, 3 of a peach a quarter of it.
# The cocktails of Alcohol+: all that goes in must fit in the 0.2 L of the glass. They poured 0.2 L and then added a whole lime or peach, and up to 30 g of sugar; one unit (15 g) is the least the game can take.
SUGAR, LIME = ("item 2 tags[base:sugar]", "item 1 tags[base:sugar]"), ("item 1 [Base.Lime] flags[ItemCount]", "item 2 [Base.Lime]")
NEW_AMOUNTS = {"AlcoholPlus": {
    "MakeCocktail_SexOnTheBeach": [("-fluid 0.07 [JuiceOrange", "-fluid 0.05 [JuiceOrange"), ("-fluid 0.07 [JuiceCranberry", "-fluid 0.05 [JuiceCranberry"), ("item 1 [Base.Peach] flags[ItemCount]", "item 3 [Base.Peach]")],
    "MakeCocktail_Mojito": [("-fluid 0.08 [Water", "-fluid 0.06 [Water"), SUGAR], "MakeCocktail_OldFashioned": [SUGAR], "MakeCocktail_Caipirinha": [SUGAR], "MakeCocktail_IrishCoffee": [("-fluid 0.1 [Coffee", "-fluid 0.09 [Coffee")],
    "MakeCocktail_MoscowMule": [("-fluid 0.14 [GingerAle", "-fluid 0.12 [GingerAle"), LIME], "MakeCocktail_DarkAndStormy": [("-fluid 0.14 [GingerAle", "-fluid 0.12 [GingerAle"), LIME],
    "MakeCocktail_GinAndTonic": [("-fluid 0.14 [TonicWater", "-fluid 0.12 [TonicWater"), LIME], "MakeCocktail_Paloma": [("-fluid 0.14 [TonicWater", "-fluid 0.12 [TonicWater"), LIME],
    "MakeCocktail_Grog": [("-fluid 0.12 [Water", "-fluid 0.09 [Water"), LIME],
}}
VOLUME = {}   # cocktail: ml in the glass, with that mod's recipe and with ours
def check_glasses(mod="AlcoholPlus", glass=200):
    """every cocktail: our changes find their text once, the drinks table has what the recipe uses, and it all fits in the glass"""
    t = open(os.path.join(WORKSHOP, MOD_DIRS[mod], "media", "scripts", "AlcoholPlus_Recipes.txt"), encoding="utf-8-sig").read(); seen = set()
    for m in re.finditer(r"craftRecipe (MakeCocktail_(\w+))\s*\{(.*?)outputs", t, re.S):
        texts = [m[3], m[3]]; seen.add(m[1])
        for a, b in NEW_AMOUNTS[mod].get(m[1], []): assert texts[1].count(a) == 1, (m[1], a, texts[1].count(a)); texts[1] = texts[1].replace(a, b)
        ml = []
        for x in texts:
            use = {n: float(q) for q, n in re.findall(r"-fluid ([\d.]+) \[(\w+)", x)}; v = sum(use.values()) * 1000
            for q, n, whole in re.findall(r"item (\d+) \[Base\.(\w+)\]( flags\[ItemCount\])?", x):
                k = float(q) / (1 if whole else abs(num(n, "hungerchange"))); use[n] = q if whole else q + "u"; v += k * weight(n) * 1000   # fruit: 1 g takes about 1 ml
            for q in re.findall(r"item (\d+) tags\[base:sugar\]", x): use["Sugar"] = q + "u"; v += float(q) / abs(num("Sugar", "hungerchange")) * weight("Sugar") * 620   # dissolved: 0.62 ml a gram
            ml.append(v)
        table_ = {n: q if q[-1] == "u" or n in ("Peach", "Lime", "MintHerb") else float(q) for n, q in (p.split() for p in MOD_DRINKS[mod]["Cocktail_" + m[2]][1].split(": ")[1].split(" + "))}
        same = {("Water" if n == "CarbonatedWater" else n): q for n, q in use.items()}; assert table_ == same, (m[1], table_, same)
        assert ml[1] <= glass, (m[1], ml); VOLUME[m[2]] = ml
    assert set(NEW_AMOUNTS[mod]) <= seen and len(seen) == 28, len(seen)
if "AlcoholPlus" in MOD_DRINKS: check_glasses()
def build():
    g = lambda x: f"{x:g}"
    if os.path.isdir(OUT): shutil.rmtree(OUT)
    sd = os.path.join(OUT, "42", "media", "scripts"); os.makedirs(sd); os.makedirs(os.path.join(OUT, "common"))
    open(os.path.join(OUT, "common", "readme.txt"), "w").write("Required by Build 42 mod loading. Nothing is shared between versions.\n")
    info = f"name={NAME}\nid={MODID}\ndescription=Real calories, carbohydrates, fat and protein for vanilla food and drinks, with 1 weight = 1 kg. Foods get their real weight, from candy bars to whole pumpkins, and foraged plants come as a handful or bunch. Bottles, cans, cartons and food tins have their real empty weight. Home-made food has the calories of its ingredients. Also covers the drinks, cocktails and bottles of Alcohol+, and the berries, fish, seaweed, shellfish and mushrooms of Isolated Isle and Lost Province, and the food, candy and drinks of Pomp's Items and its food-only version, when those mods are on. Do not use together with Real Calories.\nmodversion={VERSION}\nversionMin=42.0\nincompatible=\\b42RealCalories\n"
    open(os.path.join(OUT, "42", "mod.info"), "w", newline="\n").write(info.rstrip("\n") + "\nposter=poster.png\nicon=icon.png\n"); [shutil.copy(os.path.join(H, f), os.path.join(OUT, "42")) for f in ("poster.png", "icon.png")]
    L = ["module Base", "{"]
    for i, e in items.items():
        b = []
        if e["w"] != e["vw"]: b.append(f"\t\tWeight = {g(e['w'])},")
        if e["vals"]:
            for k, x in zip(("Calories", "Carbohydrates", "Lipids", "Proteins"), e["vals"]): b.append(f"\t\t{k} = {g(r(x))},")
        if i in HUNGER: b.append(f"\t\tHungerChange = {HUNGER[i]},")
        if i in RESEARCH: b.append(f"\t\tResearchablerecipes = {RESEARCH[i]},")
        if b: L += [f"\titem {i}", "\t{", *b, "\t}", ""]
    L += ["}", ""]
    open(os.path.join(sd, "RealWeightsNutrition_items.txt"), "w", newline="\n").write("\n".join(L))
    D = ["module Base", "{"]
    for i, (v, _) in DRINKS.items(): D += [f"\tfluid {i}", "\t{", "\t\tProperties", "\t\t{", *(f"\t\t\t{k} = {r(x):.1f}," for k, x in zip(("Calories", "Carbohydrates", "Lipids", "Proteins"), v)), "\t\t}", "\t}", ""]
    open(os.path.join(sd, "RealWeightsNutrition_fluids.txt"), "w", newline="\n").write("\n".join(D + ["}", ""]))
    with open(os.path.join(ROOT, "drink-values.csv"), "w", newline="", encoding="utf-8-sig") as fh:
        c = csv.writer(fh); c.writerow("fluid vanilla_kcal_per_L new_kcal_per_L vanilla_carbs_g new_carbs_g vanilla_fat_g new_fat_g vanilla_protein_g new_protein_g reference".split())
        for i, (v, desc) in DRINKS.items(): c.writerow([i, *[x for p in zip(map(g, FLUID_VAN.get(i, [0] * 4)), map(r, v)) for x in p], desc])
    ld = os.path.join(OUT, "42", "media", "lua", "shared"); os.makedirs(ld)
    rows = "\n".join(f"\t{m} = {{\n" + "\n".join(f"\t\t{i} = {{ {', '.join(f'{r(x):.1f}' for x in v)} }}," for i, (v, _) in d.items()) + "\n\t}," for m, d in MOD_DRINKS.items())
    food_rows = "\n".join(f"\t[\"{m}\"] = {{\n" + "\n".join(f'\t\t["{i}"] = {{ {"false" if e["w"] is None else g(e["w"])}{"".join(", " + g(r(x)) for x in e["vals"] or [])}{", " + g(e["hunger"]) if e.get("hunger") else ""} }},' for i, e in d.items()) + "\n\t}," for m, d in MOD_FOODS.items())
    lua_find = lambda x: re.sub(r"\\? ", "%s+", re.sub(r"([-.\[\]()+*?^$%])", r"%\1", x))   # as a pattern of the game's Lua, whatever the spaces
    amount_rows = "\n".join(f"\t{m} = {{\n" + "\n".join(f"\t\t{n} = {{ " + ", ".join(f'{{ "{lua_find(a)}", "{b}" }}' for a, b in e) + " }," for n, e in d.items()) + "\n\t}," for m, d in NEW_AMOUNTS.items())
    open(os.path.join(ld, "RealWeightsNutrition_OtherMods.lua"), "w", newline="\n").write(f"""-- Generated by make_mod.py: real nutrition for food and drinks added by other mods, used only when that mod is on.
-- Runs after the game has read every mod's scripts, so the order of the mods doesn't matter.
RealWeightsNutrition = RealWeightsNutrition or {{}};

-- mod id = {{ liquid = {{ kcal, carbohydrates, fat, protein }} per litre }}
local DRINKS = {{
{rows}
}};

-- mod id = {{ item = {{ weight (false = leave it), kcal, carbohydrates, fat, protein, hunger if it changes }} }}
local FOODS = {{
{food_rows}
}};

-- mod id = the other mod that brings the same foods
local TWINS = {{ {", ".join(f'["{a}"] = "{b[0]}"' for a, b in TWINS.items())} }};

-- mod id = {{ item = the empty shell it leaves, where that mod names one that doesn't exist }}
local SHELLS = {{ {", ".join(f'["{m}"] = {{ ' + ", ".join(f'["{i}"] = "{x}"' for i, x in d.items()) + " }" for m, d in SHELLS.items())} }};

-- mod id = {{ recipe = {{ text to find in it, what it becomes }}... }}: other amounts, so that all of it fits in the glass
local AMOUNTS = {{
{amount_rows}
}};

local function isOn(id)
	local mods = getActivatedMods();
	return mods:contains(id) or mods:contains("\\\\" .. id);
end

local function setDrink(name, v)
	local scripts = ScriptManager.instance;
	local drink = scripts:getFluidDefinitionScript(name);
	if not drink then return false end   -- a different version of that mod
	drink:Load(name, string.format("fluid %s {{ Properties {{ Calories = %.1f, Carbohydrates = %.1f, Lipids = %.1f, Proteins = %.1f, }} }}", name, v[1], v[2], v[3], v[4]));
	return true;
end

local function setFood(name, v)
	local item = ScriptManager.instance:getItem(name);
	if not item then return false end
	if v[1] then item:DoParam("Weight = " .. v[1]) end
	if v[2] then
		item:DoParam("Calories = " .. v[2]);
		item:DoParam("Carbohydrates = " .. v[3]);
		item:DoParam("Lipids = " .. v[4]);
		item:DoParam("Proteins = " .. v[5]);
		if v[6] then item:DoParam("HungerChange = " .. v[6]) end
	end
	return true;
end

local function setShell(name, shell)
	local scripts = ScriptManager.instance;
	local item = scripts:getItem(name);
	if not item or not scripts:getItem(shell) then return false end
	item:DoParam("ReplaceOnUse = " .. shell);
	return true;
end

-- The game keeps the text of each recipe it has loaded. That text is loaded again with only our changes, so whatever else that mod has in it stays.
local function loadAgain(recipe, name, texts)
	recipe:PreReload();   -- this clears its name too
	for _, text in ipairs(texts) do recipe:Load(name, text) end
	recipe:OnScriptsLoaded(nil);
end

-- Other amounts in a recipe. If any of them is not the one we know, the recipe is left alone.
function RealWeightsNutrition.setAmounts(name, changes)
	local recipe = ScriptManager.instance:getCraftRecipe(name);
	if not recipe then return false end
	local bodies, texts, found = recipe:getLoadedScriptBodies(), {{}}, {{}};
	for i = 1, bodies:size() - 1, 2 do   -- in pairs: the mod it comes from, then its text
		local text = bodies:get(i);
		for k, c in ipairs(changes) do
			local new, n = string.gsub(text, c[1], c[2]);
			text = new; found[k] = (found[k] or 0) + n;
		end
		texts[#texts + 1] = text;
	end
	for k in ipairs(changes) do if found[k] ~= 1 then return false end end
	loadAgain(recipe, name, texts);
	return true;
end

local function setAll(id, list, set, what)
	local done, missing = 0, 0;
	for name, v in pairs(list or {{}}) do
		local ok, found = pcall(set, name, v);
		if ok and found then done = done + 1 else missing = missing + 1 end
	end
	if done + missing > 0 then print("[RealWeightsNutrition] " .. id .. ": " .. done .. " " .. what .. " updated, " .. missing .. " not found") end
	return done;
end

for id, drinks in pairs(DRINKS) do
	if (isOn(id) or TWINS[id] and isOn(TWINS[id])) and setAll(isOn(id) and id or TWINS[id], drinks, setDrink, "drinks") > 0 then
		Fluid.Init(nil);   -- the game made its drinks from the scripts before Lua: make them again
	end
end
for id, foods in pairs(FOODS) do
	if isOn(id) or TWINS[id] and isOn(TWINS[id]) then
		setAll(isOn(id) and id or TWINS[id], foods, setFood, "foods");
		setAll(id, SHELLS[id], setShell, "empty shells");
		setAll(id, AMOUNTS[id], RealWeightsNutrition.setAmounts, "recipe amounts");
	end
end
""")
    with open(os.path.join(ROOT, "mod-food-values.csv"), "w", newline="", encoding="utf-8-sig") as fh:
        c = csv.writer(fh); c.writerow("mod item mod_weight_kg new_weight_kg edible_food_kg mod_kcal new_kcal mod_carbs_g new_carbs_g mod_fat_g new_fat_g mod_protein_g new_protein_g reference reference_source usda_entry".split())
        for m, d in MOD_FOODS.items():
            for i, e in d.items():
                v = [r(x) for x in e["vals"]] if e["vals"] else [""] * 4
                c.writerow([", ".join([m, *[t[0] for t in [TWINS.get(m)] if t]]), i, e["old"].get("weight", ""), "" if e["w"] is None else g(e["w"]), round(e["kg"] * e["ed"], 4) if e["vals"] else "", *[x for p in zip([e["old"].get(k, "") for k in KEYS], v) for x in p], e["basis"], {"U": "usda", "E": "estimate", "R": "recipe", "B": "own value"}.get(e["kind"], ""), e["desc"]])
    with open(os.path.join(ROOT, "mod-drink-values.csv"), "w", newline="", encoding="utf-8-sig") as fh:
        c = csv.writer(fh); c.writerow("mod fluid kcal_per_L carbs_g fat_g protein_g reference".split())
        for m, d in MOD_DRINKS.items():
            for i, (v, desc) in d.items(): c.writerow([m, i, *map(r, v), desc])
    for x in glob.glob(os.path.join(H, "lua", "*.lua")): shutil.copy(x, ld)
    open(os.path.join(sd, "RealWeightsNutrition_recipes.txt"), "w", newline="\n").write("module Base\n{\n\t" + MARINARA + "".join(f"\n\n\tcraftRecipe {k}\n\t{{\n\t\tOnCreate = RealWeightsNutrition.{fn},\n\t{chr(9) + 'OnTest = RealWeightsNutrition.canCutFish,' + chr(10) + chr(9) if k == 'SliceFillet' else ''}}}" for k, fn in (("CutChicken", "onCutPoultry"), ("CutTurkey", "onCutPoultry"), ("SliceFillet", "onCutFish"), ("HalveFillet", "onHalveFillet"))) + "\n}\n")   # only the function changes; the rest of a vanilla recipe stays
    fish = {i: items[i]["q"]["ed"] for i, v in van.items() if "uncutfish" in v.get("tags", "").lower() and items.get(i, {}).get("vals")}
    fish.update({i[5:]: e["ed"] for d in MOD_FOODS.values() for i, e in d.items() if i.startswith("Base.") and i[5:] not in van and "uncutfish" in e["old"].get("tags", "").lower()})   # fish of other mods
    usual = max(set(fish.values()), key=list(fish.values()).count)
    print("edible share of fish:", usual, {i: x for i, x in fish.items() if x != usual})
    open(os.path.join(ld, "RealWeightsNutrition_FishShares.lua"), "w", newline="\n").write("-- Generated by make_mod.py: the share of a whole fish that can be eaten.\nRealWeightsNutrition = RealWeightsNutrition or {};\nRealWeightsNutrition.FISH_SHARES = { " + ", ".join(f"{i} = {g(x)}" for i, x in [("other", usual)] + [(i, x) for i, x in fish.items() if x != usual]) + " };\n")
    for lang, name in (("EN", "Make Marinara Sauce"), ("FR", "Préparer de la sauce marinara")):
        td = os.path.join(ld, "Translate", lang); os.makedirs(td)
        json.dump({"RWN_MakeMarinara": name}, open(os.path.join(td, "Recipes.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=4)
    val = lambda i, units: [x * units / abs(num(i, "hungerchange")) for x in items[i]["vals"]]
    sauce = [2 * a + b + c for a, b, c in zip(items["Tomato"]["vals"], val("Basil", 1), val("Garlic", 1))]   # 2 tomatoes, basil and 10 g of garlic; other herbs differ by about 20 kcal at most
    print("home-made marinara:", [round(x, 1) for x in sauce])
    open(os.path.join(ld, "RealWeightsNutrition_Marinara.lua"), "w", newline="\n").write(f"""-- Generated by make_mod.py. Home-made marinara gets the nutrition of its ingredients, not of a store-bought jar.
RealWeightsNutrition = RealWeightsNutrition or {{}};

function RealWeightsNutrition.onMarinara(craftRecipeData, character)
	local results = craftRecipeData:getAllCreatedItems();
	for i = 0, results:size() - 1 do
		local item = results:get(i);
		if item:getFullType() == "Base.Marinara" then
			item:setCalories({sauce[0]:.1f});
			item:setCarbohydrates({sauce[1]:.1f});
			item:setLipids({sauce[2]:.1f});
			item:setProteins({sauce[3]:.1f});
		end;
	end;
end
""")
    # The game adds a mod's recipe lines to the vanilla ones instead of replacing them, so the changed recipes are cleared and loaded again from Lua.
    defs = "\n".join(f"\t{k} = [==[\n" + re.sub(r"[ \t]*\n", "\n", RECIPES[k]) + "\n]==]," for k in RECIPE_EDITS)
    open(os.path.join(ld, "RealWeightsNutrition_Recipes.lua"), "w", newline="\n").write(f"""-- Generated by make_mod.py: vanilla recipes with different amounts.
-- Runs after the game has read its scripts and before it prepares the crafting menus.
local RECIPES = {{
{defs}
}};

for name, text in pairs(RECIPES) do
	local recipe = ScriptManager.instance:getCraftRecipe(name);
	if recipe then
		recipe:PreReload();
		recipe:Load(name, text);
		recipe:OnScriptsLoaded(nil);
	end;
end;
""")
    with open(os.path.join(ROOT, "mod-values.csv"), "w", newline="", encoding="utf-8-sig") as fh:
        c = csv.writer(fh)
        c.writerow("item_id name vanilla_weight_kg new_weight_kg weight_reason edible_food_kg vanilla_kcal new_kcal vanilla_carbs_g new_carbs_g vanilla_fat_g new_fat_g vanilla_protein_g new_protein_g reference reference_source usda_entry".split())
        for i, e in items.items():
            q = e.get("q"); v = [r(x) for x in e["vals"]] if e["vals"] else [""] * 4
            old = [num(i, k) for k in ("calories", "carbohydrates", "lipids", "proteins")]
            why = WHY.get(i) or "unchanged"
            c.writerow([i, names.get("Base." + i) or i, g(e["vw"]), g(e["w"]), why, round(e["kg"] * q["ed"], 4) if e["vals"] else "", *[x for p in zip(["" if o is None else g(o) for o in old], v) for x in p], q["basis"] if q else "", q["src"] if q else "", q["desc"] if q else ""])

def check():
    """Re-reads the generated script, not the values in memory."""
    got = dict(parse(os.path.join(OUT, "42", "media", "scripts", "RealWeightsNutrition_items.txt"))); bad = []
    f = lambda i, k: float(got.get(i, {}).get(k, van[i].get(k, 0)))
    for i, p in got.items():
        if i not in van: bad.append(f"{i}: not a game item")
        k, c, l, p_ = (f(i, x) for x in ("calories", "carbohydrates", "lipids", "proteins")); w = f(i, "weight")
        if "calories" not in p: continue
        if c + l + p_ > w * 1000 * 1.02 + .5: bad.append(f"{i}: {c+l+p_:.1f} g of macros in {w*1000:.0f} g")
        at = 4 * c + 9 * l + 4 * p_
        plant = items[i]["q"]["src"] not in ("estimate", "recipe") and at > k and c * 4 > .3 * at   # USDA counts fibre as carbohydrate, so plant macros can add up to more than the calories
        if k > 5 and abs(at - k) > max(.2 * k, 5) and not plant and "Vinegar" not in i: bad.append(f"{i}: macros give {at:.0f} kcal, listed {k:.0f}")
        if k > w * 9020: bad.append(f"{i}: more kcal than pure fat")
    pairs = [("BunsHamburger", "BunsHamburger_single", 4), ("BunsHotdog", "BunsHotdog_single", 4), ("BreadDough", "Bread", 1), ("BreadSlices", "Toast", 1), ("HotdogPack", "Hotdog_single", 4), ("Ham", "HamSlice", 12), ("Baloney", "BaloneySlice", 6), ("Salami", "SalamiSlice", 4),
             ("Bacon", "BaconRashers", 4), ("BaconRashers", "BaconBits", 4), ("Bread", "BreadSlices", 3), ("PizzaWhole", "Pizza", 6), ("Watermelon", "WatermelonSliced", 10), ("Watermelon", "WatermelonSmashed", 5), ("Pumpkin", "PumpkinSliced", 10),
             ("Pumpkin", "PumpkinSmashed", 5), ("Frozen_ChickenNuggets", "ChickenNuggets", 3), ("Frozen_FishFingers", "FishFingers", 3), ("Frozen_FrenchFries", "FrenchFries", 3), ("Frozen_TatoDots", "TatoDots", 3), ("Tortilla", "TortillaChipsBaked", 1),
             ("Muffintray_Biscuit", "Biscuit", 6), ("BakingTray_Muffin", "MuffinGeneric", 6), ("CookieChocolateChipDough", "CookieChocolateChip", 6), ("CookiesChocolateDough", "CookiesChocolate", 6), ("CookiesOatmealDough", "CookiesOatmeal", 6),
             ("CookiesShortbreadDough", "CookiesShortbread", 6), ("CookiesSugarDough", "CookiesSugar", 6)]
    for a, b, n in pairs:
        A, B = f(a, "calories"), n * f(b, "calories")
        if abs(A - B) > .15 * A: bad.append(f"craft: 1 {a} ({A:.0f} kcal) -> {n} {b} ({B:.0f} kcal)")
    links = [(k, v[0] * f(v[1].split()[0], "calories")) for k, v in CRAFT.items()] + [(k, f(i, "calories")) for k, i in (("MakeBreadDough", "BreadDough"), ("MakeBaguetteDough", "BaguetteDough"), ("MakeBiscuits", "Muffintray_Biscuit"), ("MakePizza", "PizzaRecipe"))] + [("MakeOnigiri", 2 * f("Onigiri", "calories"))]
    for k, B in links:
        A = used(k, lambda i: [f(i, x) for x in KEYS])[0]
        print(f"   {k}: ingredients {A:.0f} kcal, result {B:.0f} kcal")
        if abs(A - B) > .15 * A: bad.append(f"recipe {k}: ingredients {A:.0f} kcal, result {B:.0f} kcal")
    opened = [(a, b) for a, b in (("TinnedBeans", "OpenBeans"), ("TinnedSoup", "TinnedSoupOpen"), ("TunaTin", "TunaTinOpen"), ("Dogfood", "DogfoodOpen"), ("CannedCarrots2", "CannedCarrotsOpen"), ("CannedPotato2", "CannedPotatoOpen"), ("CannedTomato2", "CannedTomatoOpen"))]
    opened += [(x, x + s) for x in got for s in ("Open", "_Open") if x + s in got and (x, s) not in {("CannedCarrots", "Open"), ("CannedPotato", "Open"), ("CannedTomato", "Open")}]   # those three are jars; the cans end in 2
    for a, b in opened:
        if [f(a, k) for k in ("calories", "carbohydrates", "lipids", "proteins")] != [f(b, k) for k in ("calories", "carbohydrates", "lipids", "proteins")]: bad.append(f"open/closed differ: {a} {b}")
        if f(a, "weight") != f(b, "weight"): bad.append(f"open/closed weight: {a} {b}")
    print(f"{len(got)} items; {sum('weight' in p for p in got.values())} weights, {sum('calories' in p for p in got.values())} with nutrition; {len(pairs)} craft links, {len(opened)} cans/jars checked; problems: {len(bad)}")
    for b in bad: print("  ", b)
    missing = [i for i, v in van.items() if "calories" in v and "calories" not in got.get(i, {})]
    print("vanilla foods with calories left alone:", missing)
    for m, d in MOD_FOODS.items():
        bad = []
        for i, e in d.items():
            if not e["vals"]: continue
            k, c, l, p_ = e["vals"]; at = 4 * c + 9 * l + 4 * p_; food = e["kg"] * 1000
            if c + l + p_ > food * 1.02 + .5: bad.append(f"{i}: {c+l+p_:.0f} g of macros in {food:.0f} g")
            if k > 5 and abs(at - k) > max(.2 * k, 5) and not (e["desc"] and at > k and c * 4 > .3 * at): bad.append(f"{i}: macros give {at:.0f} kcal, listed {k:.0f}")
            if e["w"] is not None and e["w"] < e["kg"] - .0051: bad.append(f"{i}: lighter than its food")
        print(f"{m}: {len(d)} items, {sum(1 for e in d.values() if e['vals'])} with nutrition; problems: {len(bad)}")
        for b in bad: print("  ", b)

if __name__ == "__main__":
    build(); check()
