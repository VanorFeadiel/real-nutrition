-- Real Nutrition: measures stomach content, calories burned, diet and nutrition. Low nutrition makes the character tire faster,
-- shows as the Hungry moodle, slows Strength and Fitness gains and makes both fade. Good nutrition speeds up healing. Body weight follows calories eaten minus calories burned.
-- Thirst is the water missing from the body: lost at rest and by sweating, made up by drinks and by the water in food.
-- Focus falls with tiredness, sadness, stress, panic and pain. It sets reading speed and the experience earned.
-- Vitamin C is a reserve that lasts weeks. When it runs low, scurvy sets in.
require "RealNutrition_Foods"
RealNutrition = RealNutrition or {};
local RN = RealNutrition;

RN.GROUPS = { "V", "F", "S", "P", "H", "D" };   -- H = healthy fats, counted in grams of fat; the others in grams of food
RN.T = {
	capacity = 1.2,        -- kg the stomach holds at 80 kg body weight
	emptySolid = 0.10,     -- kg per hour, ordinary food
	emptyLiquid = 1,       -- kg per hour, for everyone; the body takes up water at the same speed
	sleepEmpty = 0.5,      -- emptying while asleep
	heartyAppetite = 1.5, lightEater = 0.75,   -- how fast the stomach empties with these traits: the game's own factors for hunger
	sit = 1.3, stand = 1.6, walk = 3.5, run = 8, sprint = 14, melee = 14, climb = 8,   -- effort, 1 = lying still
	energyDays = 2, proteinDays = 4, macroDays = 2, qualityDays = 5,
	proteinPerLean = 1.6,  -- g per kg of lean mass per day
	carbShare = 0.40, fatShare = 0.20,   -- share of the calories burned that carbs and fat should cover
	target = { V = 250, F = 150, S = 250, P = 150, H = 20, D = 250 },   -- g per day for a group to count in full
	groupsNeeded = 4,      -- one of them must be vegetables or fruit
	noProduce = 0.69,      -- the highest nutrition without any vegetables or fruit in those days
	junkFree = 0.20,       -- share of calories from junk food that does no harm
	junkCost = 1.25,
	vitaminQuality = 0.70, vitaminHours = 48,
	-- Effects start below this nutrition and grow evenly down to nutrition 0, where they reach the values here.
	effectsBelow = 0.60,
	tiredness = 0.60,      -- tiredness builds 60% faster
	enduranceLoss = 0.75,  -- 75% more endurance lost
	enduranceGain = 0.60,  -- 60% less endurance regained
	-- The game's hunger value for a nutrition. Its Hungry moodle steps up above 0.15, 0.25, 0.45 and 0.70: below 70, 60, 40 and 20 nutrition.
	hunger = { { 0, 0.90 }, { 0.20, 0.70 }, { 0.40, 0.45 }, { 0.60, 0.25 }, { 0.70, 0.15 }, { 1, 0 } },
	-- Strength and Fitness experience for a nutrition.
	experience = { { 0, 0 }, { 0.20, 0.25 }, { 0.40, 0.60 }, { 0.60, 1 }, { 0.80, 1.20 } },
	healing = { { 0.70, 1 }, { 1, 1.50 } },   -- how fast health points come back and wounds close
	kcalPerKg = 7700,      -- calories in one kg of body weight
	macroWeight = 0.25,    -- a day's gain is this much bigger with twice the carbs or fat needed, a day's loss this much bigger without either
	arrow = 0.10,          -- the character screen shows gaining or losing from 10% over or under the calories burned, over about 2 days
	bodyFat = 0.225,       -- at 80 kg with Strength 5 and Fitness 5; 35% with both at 0, 10% with both at 10
	fatPerStrength = 0.05 / 3, fatPerFitness = 0.025 / 3,   -- less body fat per level: Strength counts twice as much as Fitness
	metabolism = 0.10,     -- Slow Metabolism burns this much less, Fast Metabolism this much more
	-- Stomach fullness, 1 = full. The game's "food eaten" moodle steps up at these; from its third level the game refuses food.
	fullLevels = { 0.10, 0.40, 1, 1.25 },
	drinkShare = 0.25, drinkMost = 0.20,   -- water counts this much of its weight, and never fills more than this share of the stomach
	boredBelow = 0.25, boredPerHour = 12.5, boredMax = 30,   -- boredom can't stay below a value that climbs to 25 (first level) in 2 hours
	boredomRests = 0.5,    -- hours after a fight before an empty stomach bores you again; during the fight it doesn't either
	sadBelow = 0.10, sadPerHour = 5, sadMax = 24,            -- sadness reaches 20 (first level) in 4 hours; the second level starts at 45
	-- Water, in litres.
	restWater = 0.06,      -- lost per hour, always
	sweat = 1.2,           -- lost per 1,000 kcal burned above sitting; more when the body is hot
	highThirst = { sweat = 1.5, reserve = 0.8 }, lowThirst = { sweat = 0.5, reserve = 1.2 },   -- the traits: sweating, and how much water the body can miss
	lastLevelLoss = 0.5,   -- at the last thirst level the body loses only this much of it
	alcoholWater = 8.9,    -- litres each litre of pure alcohol costs: itself, and 10 mL for each of its 789 grams
	seaWater = 1.5,        -- litres each litre of sea water costs: that much urine to get rid of its salt (Isolated Isle and Lost Province have it)
	dryLevels = { 1, 3, 6, 10 }, dryDeath = 12,   -- water missing as % of body weight: the four thirst levels, and death
	-- The game's thirst value for it. Its Thirst moodle steps up above 0.12, 0.25, 0.70 and 0.84.
	thirst = { { 0, 0 }, { 1, 0.121 }, { 3, 0.251 }, { 6, 0.701 }, { 10, 0.841 }, { 12, 1 } },
	-- What each level does: tiredness builds faster, more endurance lost and less regained.
	thirstEffects = { { tiredness = 0, endurance = 0 }, { tiredness = 0.10, endurance = 0.15 }, { tiredness = 0.25, endurance = 0.35 }, { tiredness = 0.50, endurance = 0.60 } },
	-- Pain by body part: a headache, and at the last level a cramp in a leg (slower walking above 20) and in the arms (weaker blows above 10 together).
	-- Together that is the first pain level when Thirsty and the second from Parched on, never the third.
	thirstPain = { {}, { Head = 19 }, { Head = 44 }, { Head = 10, UpperLeg_L = 40, ForeArm_L = 8, ForeArm_R = 8 } },
	noSprintFrom = 3, sadFrom = 3,   -- thirst levels
	dizzy = 35,            -- the lowest drunkenness at the last level: the second level of the game's Drunk moodle starts at 30
	autoDrinkTo = 1, tapDrinkTo = 1.2,   -- how full the stomach may get from drinking automatically and from a tap
	proteinStrength = 2,   -- Strength experience is also multiplied by this at 100% protein, falling evenly to none at 0%
	-- Strength and Fitness fade: this % of the experience per day for each level of the skill. Underfed = nutrition below effectsBelow.
	fadeOne = 0.2,         -- underfed, or not trained for trainingDays
	fadeBoth = 0.5,
	trainingDays = 7,
	fadeProtein = { { 0, 1.2 }, { 0.5, 1 }, { 1, 0.5 } },   -- Strength only, and only while underfed: how much faster or slower it fades, by protein
	recovery = 10,         -- experience counts this many times below the best ever reached, unless underfed
	-- The highest level a body weight allows: 6 at 50 kg, and one more for every 5 kg.
	ceilingLevel = 6, ceilingWeight = 50, ceilingStep = 5,
	ceilingMargin = 1,     -- kg above a step before it allows the higher level again
	ceilingGap = 50,       -- experience that stays missing for the next level while the body weight doesn't allow it
	-- Focus: 100 minus these points for each moodle level times the moodle's weight, all added up. The first level is only a warning.
	focusCost = { 1, 5, 11, 20 },
	focusMoodles = { { name = "PANIC", weight = 4 }, { name = "TIRED", weight = 3 }, { name = "PAIN", weight = 3 }, { name = "UNHAPPY", weight = 2 }, { name = "STRESS", weight = 1 } },
	focusLearn = 30,       -- below this nothing can be learned from books, magazines or by research; other reading gets no slower than this
	focusBonus = 0.05,     -- reading speed and experience at exactly 100
	focusLoss = { { 0, 0.25 }, { 9, 1.70 } },   -- by skill level: the share of the lost focus that is taken off the experience
	-- Panic and pain are part of these, so there only tiredness, sadness and stress count. Strength and Fitness follow nutrition instead.
	focusInAction = { Axe = true, Blunt = true, SmallBlunt = true, LongBlade = true, SmallBlade = true, Spear = true, Aiming = true, Reloading = true,
		Sprinting = true, Nimble = true, Sneak = true, Lightfoot = true },
	forecastHours = 48, forecastStep = 0.25,   -- how far the panel looks ahead, and in what steps
	forecastPace = 0.5,    -- hours: it goes by the average calories burned over about this long
	-- Vitamin C, in mg.
	vitaminC = {
		full = 1500,       -- the reserve of a well-fed body
		daily = 0.03,      -- share of what is left that is lost per day
		taken = 0.85,      -- share of what is eaten that the body takes up
		most = 200,        -- eaten per day; the body passes the rest
		cooked = 2 / 3,    -- what cooking leaves
		seasoning = 0.005, -- kg of a herb, spice or sauce in a dish
		pill = 60,
		other = 100,       -- per kg of fruit or vegetables from other mods
		smoke = 0.05, smokeMost = 0.50,   -- each cigarette of the last 24 hours makes the loss this much faster, up to a limit
	},
	smokes = { Cigar = 2, Cigarillo = 2, SmokingPipe_Tobacco = 2, CanPipe_Tobacco = 2 },   -- these burn twice as long as a cigarette
	-- Scurvy: below these shares of the reserve. From the first the healing bonus of good nutrition is gone, at the last one health runs out.
	scurvy = { 0.40, 0.20, 0.10, 0.05 },
	scurvyEffects = { { tiredness = 0, wounds = 1 }, { tiredness = 0.25, wounds = 0.5 }, { tiredness = 0.50, wounds = 0 }, { tiredness = 0.50, wounds = 0 } },
	-- In the knees: the first pain level, then the second, with every injury setting. Not in the thighs, where the game slows walking above 20.
	scurvyPain = { 0, 12.5, 29, 29 },
	scurvyDays = 10,       -- from full health to death at the last level
};
local T = RN.T;

---------------------------------------------------------------- sandbox options
-- The values above are what the options at their defaults give. Read again with the body, so a change during a game works too.
T.burnShare, T.penalties, T.trainingXp, T.focusShare, T.weightLimit = 1, 1, 1, 1, true;
T.nutritionOn, T.thirstOn, T.focusOn = true, true, true;   -- a part that is off leaves its place to the game's own rules
local usual = { vitaminC = T.vitaminC.daily, healing = T.healing[2][2] };
for _, name in ipairs({ "emptySolid", "kcalPerKg", "proteinPerLean", "restWater", "sweat", "fadeOne", "fadeBoth", "trainingDays", "recovery", "focusBonus" }) do usual[name] = T[name] end

function RN.readOptions()
	local all = getSandboxOptions();   -- not SandboxVars: the game's screen for changing options during a game leaves that table as it was
	local function read(name)
		local option = all:getOptionByName("RealNutrition." .. name);
		if option then return option:getValue() end
	end
	local function number(name, default) return read(name) or default end
	local function share(name) return number(name, 100) / 100 end
	T.emptySolid = usual.emptySolid * share("StomachSpeed");
	T.burnShare = share("CaloriesBurned");
	T.kcalPerKg = usual.kcalPerKg / share("WeightSpeed");
	T.proteinPerLean = usual.proteinPerLean * share("ProteinNeed");
	T.restWater, T.sweat = usual.restWater * share("WaterLoss"), usual.sweat * share("WaterLoss");
	T.vitaminC.daily = usual.vitaminC * share("VitaminCLoss");
	T.penalties = share("Penalties");
	T.healing[2][2] = 1 + (usual.healing - 1) * share("HealingBonus");
	T.focusShare = share("FocusLoss");
	T.focusBonus = T.focusShare > 0 and usual.focusBonus or 0;
	T.trainingXp = share("TrainingXp");
	T.fadeOne, T.fadeBoth = usual.fadeOne * share("SkillLoss"), usual.fadeBoth * share("SkillLoss");
	T.trainingDays, T.recovery = number("UntrainedDays", usual.trainingDays), number("Recovery", usual.recovery);
	T.weightLimit = read("WeightLimit") ~= false;
	local more = read("FoodValuesOnly") ~= true;
	T.nutritionOn, T.thirstOn, T.focusOn = more and read("Nutrition") ~= false, more and read("Thirst") ~= false, more and read("Focus") ~= false;
end

-- The moodles we give another meaning have their own texts, only while that part is on. The game's text waits in the same table,
-- which outlives a reload of the Lua code.
local MOODLE_TEXTS = { nutritionOn = {}, thirstOn = {} };
for level = 1, 4 do
	for _, name in ipairs({ "Hungry_lvl", "Hungry_desc_lvl", "FoodEaten_lvl", "FoodEaten_desc_lvl" }) do table.insert(MOODLE_TEXTS.nutritionOn, "Moodles_" .. name .. level) end
	table.insert(MOODLE_TEXTS.thirstOn, "Moodles_Thirst_desc_lvl" .. level);
end
function RN.moodleTexts(nutritionOn, thirstOn)
	local texts, on = Translator.BY_NAME:get("Moodles"), { nutritionOn = nutritionOn, thirstOn = thirstOn };
	for part, keys in pairs(MOODLE_TEXTS) do
		for _, key in ipairs(keys) do
			local ours, now, kept = getText("IGUI_RN_" .. key), texts:get(key), "RealNutrition_" .. key;
			if on[part] and now ~= ours then
				texts:put(kept, now); texts:put(key, ours);
			elseif not on[part] and now == ours and texts:get(kept) then
				texts:put(key, texts:get(kept));
			end
		end
	end
end

local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
RN.clamp = clamp;

-- Reads a table of { x, y } points, straight lines in between.
function RN.curve(points, x)
	if x <= points[1][1] then return points[1][2] end
	for i = 2, #points do
		local a, b = points[i - 1], points[i];
		if x == b[1] then return b[2] end
		if x < b[1] then return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1]) end
	end
	return points[#points][2];
end

-- The four local players only: NPC mods use player objects too.
function RN.isTracked(player)
	if not player or not instanceof(player, "IsoPlayer") then return false end
	local n = player:getPlayerNum();
	return n ~= nil and n >= 0 and getSpecificPlayer(n) == player;
end

function RN.now() return getGameTime():getWorldAgeHours() end

-- A fault in our code must never stop the player from eating or moving.
local reported = {};
local function guarded(what, f, ...)
	local ok, result = pcall(f, ...);
	if ok then return result end
	if not reported[what] then   -- once is enough: some of this runs every frame
		reported[what] = true;
		print("[RealNutrition] " .. what .. ": " .. tostring(result));
	end
	return nil;
end

---------------------------------------------------------------- body
-- Body fat is an estimate from weight, Strength and Fitness. Muscle burns more, at rest (lean mass) and even more when active (muscle).
function RN.body(weight, strength, fitness, burn, appetite)
	local trained = T.fatPerStrength * (strength - 5) + T.fatPerFitness * (fitness - 5);
	local fat = T.bodyFat - trained + math.max(-0.12, (weight - 80) * 0.006);
	local lean = weight * (1 - clamp(fat, 0.06, 0.50));
	return { weight = weight, lean = lean, rest = (370 + 21.6 * lean) / 24, capacity = T.capacity * weight / 80, burn = burn or 1, appetite = appetite or 1, muscle = 1 + trained / (1 - T.bodyFat) };
end

function RN.kcalPerHour(body, effort, load)
	if effort == 0 then return body.rest * 0.95 * body.burn end   -- asleep
	return (body.rest + (effort - 1) * (body.weight * body.muscle + load)) * body.burn;
end

---------------------------------------------------------------- saved values
local function newDay(day) return { day = day, k = 0, junk = 0, out = 0, p = 0, V = 0, F = 0, S = 0, P = 0, H = 0, D = 0 } end

-- A new character starts as someone who ate enough, with a middling diet.
function RN.newData(body, now)
	local day = math.floor(now / 24);
	local perDay = RN.kcalPerHour(body, T.stand, 0) * 24;
	local d = { version = 2, solid = 0.4 * body.capacity, density = 1500, liquid = 0,
		kIn = perDay * T.energyDays, kOut = perDay * T.energyDays,
		pIn = body.lean * T.proteinPerLean * T.proteinDays, pNeed = body.lean * T.proteinPerLean * T.proteinDays,
		cIn = perDay * T.carbShare / 4 * T.macroDays, fIn = perDay * T.fatShare / 9 * T.macroDays, mOut = perDay * T.macroDays,
		vitaminsUntil = 0, days = {},
		vitaminC = T.vitaminC.full, smokes = {},
		dry = 0, water = 0 };   -- litres missing from the body, and litres in the stomach that it still has to take up
	for i = T.qualityDays, 1, -1 do
		local b = newDay(day - i);
		for _, g in ipairs(RN.GROUPS) do b[g] = T.target[g] * 0.5 end
		b.k = perDay; b.out = perDay;
		table.insert(d.days, b);
	end
	table.insert(d.days, newDay(day));
	return d;
end

function RN.today(d, now)
	local day = math.floor(now / 24);
	local last = d.days[#d.days];
	if last.day ~= day then
		last = newDay(day);
		table.insert(d.days, last);
		while #d.days > T.qualityDays + 1 do table.remove(d.days, 1) end
	end
	return last;
end

---------------------------------------------------------------- water
function RN.waterPerHour(body, kcal, heat)
	return T.restWater + math.max(0, kcal - RN.kcalPerHour(body, T.sit, 0)) / T.burnShare / 1000 * T.sweat * (body.sweat or 1) * (heat or 1);
end

-- Litres missing as % of body weight. A trait can make the reserve smaller or larger.
function RN.dryness(body, litres) return 100 * math.max(0, litres) / (body.weight * (body.reserve or 1)) end

-- The level the body itself is at. The moodle can be lower: it also counts what was drunk but not taken up yet.
function RN.thirstLevel(d, body)
	local dry, level = RN.dryness(body, d.dry), 0;
	for i, from in ipairs(T.dryLevels) do if dry >= from then level = i end end
	return level;
end

---------------------------------------------------------------- vitamin C
-- How much faster smoking makes the loss: 0 to 0.5. The forecast keeps it as it is now.
function RN.smoking(d, now)
	if d.smoking then return d.smoking end
	local n = 0;
	for _, s in ipairs(d.smokes) do if now - s.at < 24 then n = n + s.n end end
	return math.min(T.vitaminC.smokeMost, n * T.vitaminC.smoke);
end

function RN.smoke(d, n, now)
	for i = #d.smokes, 1, -1 do if now - d.smokes[i].at >= 24 then table.remove(d.smokes, i) end end
	table.insert(d.smokes, { at = now, n = n });
end

function RN.addVitaminC(d, mg, now)
	local b = RN.today(d, now);
	local counted = math.min(mg, T.vitaminC.most - (b.C or 0));
	if counted <= 0 then return end
	b.C = (b.C or 0) + counted;
	d.vitaminC = math.min(T.vitaminC.full, d.vitaminC + counted * T.vitaminC.taken);
end

-- 0 = enough, 1 = low, 2 to 4 = scurvy.
function RN.scurvyLevel(d)
	local level = 0;
	for i, below in ipairs(T.scurvy) do if d.vitaminC < below * T.vitaminC.full then level = i end end
	return level;
end

-- Days until the reserve is down to this share, without any vitamin C and smoking as much as now. Nothing if it never goes down.
function RN.vitaminDays(d, share, now)
	if T.vitaminC.daily == 0 then return nil end
	return math.max(0, math.log(d.vitaminC / (share * T.vitaminC.full)) / (T.vitaminC.daily * (1 + RN.smoking(d, now))));
end

---------------------------------------------------------------- time passing
function RN.step(d, body, hours, kcal, asleep, now, heat)
	local loss = RN.waterPerHour(body, kcal, heat) * (RN.thirstLevel(d, body) == 4 and T.lastLevelLoss or 1) * hours;
	local taken = clamp(d.water, -T.emptyLiquid * hours, T.emptyLiquid * hours);   -- below 0 after spirits, which cost more water than they hold
	d.water = d.water - taken;
	d.dry = math.max(0, d.dry + loss - taken);   -- the body can't store more than it needs
	local slow = (asleep and T.sleepEmpty or 1) * body.appetite;
	d.liquid = math.max(0, d.liquid - T.emptyLiquid * hours);
	d.solid = math.max(0, d.solid - T.emptySolid * slow * clamp(1.3 - d.density / 5000, 0.5, 1.2) * hours);
	local burned = kcal * hours;
	RN.today(d, now).out = RN.today(d, now).out + burned;
	local e, p, m = 1 / (1 + hours / 24 / T.energyDays), 1 / (1 + hours / 24 / T.proteinDays), 1 / (1 + hours / 24 / T.macroDays);
	d.kIn = d.kIn * e; d.kOut = d.kOut * e + burned;
	d.pIn = d.pIn * p; d.pNeed = d.pNeed * p + body.lean * T.proteinPerLean * hours / 24;
	d.cIn = d.cIn * m; d.fIn = d.fIn * m; d.mOut = d.mOut * m + burned;
	if T.vitaminC.daily == 0 then d.vitaminC = T.vitaminC.full end   -- scurvy switched off
	d.vitaminC = d.vitaminC * math.exp(-T.vitaminC.daily * (1 + RN.smoking(d, now)) * hours / 24);
	if not T.thirstOn then d.dry, d.water = 0, 0 end
end

---------------------------------------------------------------- eating
-- meal: kg, liquid (true for drinks), water in litres, kcal, c, f, p in grams, mix = share of the mass per group, vitaminC in mg, spoiled
function RN.addMeal(d, meal, now)
	local solid, kcal = meal.kg, meal.kcal;
	if meal.liquid then   -- the sugar, fat and protein of a drink stay in the stomach like food, the rest leaves like water
		solid, kcal = math.min(meal.kg, (meal.c + meal.f + meal.p) / 1000), 4 * meal.c + 9 * meal.f + 4 * meal.p;
		d.liquid = d.liquid + meal.kg - solid;
	end
	if solid > 0 then
		d.density = (d.density * d.solid + kcal) / (d.solid + solid);
		d.solid = d.solid + solid;
	end
	d.water = d.water + (meal.water or 0);
	if (meal.vitaminC or 0) > 0 then RN.addVitaminC(d, meal.vitaminC, now) end
	d.kIn = d.kIn + meal.kcal; d.pIn = d.pIn + meal.p; d.cIn = d.cIn + meal.c; d.fIn = d.fIn + meal.f;
	local b = RN.today(d, now);
	b.k = b.k + meal.kcal; b.p = b.p + meal.p;
	local mix = meal.mix or {};
	b.junk = b.junk + meal.kcal * (mix.J or 0);
	if not meal.spoiled then
		for _, g in ipairs(RN.GROUPS) do b[g] = b[g] + (g == "H" and meal.f or meal.kg * 1000) * (mix[g] or 0) end
	end
end

-- How full the stomach feels. Water holds hunger back a little; only food makes it full (1 or more).
function RN.fullness(d, body)
	local food = d.solid / body.capacity;
	return food + math.min(T.drinkShare * d.liquid / body.capacity, T.drinkMost, math.max(0, 0.99 - food));
end

---------------------------------------------------------------- scores, all 0 to 1
function RN.scores(d, body, now)
	RN.today(d, now);
	local s = { group = {} };
	s.fullness = RN.fullness(d, body);
	s.food, s.drink = d.solid, s.fullness - d.solid / body.capacity;   -- kg, and the share that drinks add
	s.dry, s.water = d.dry, d.water;
	s.energyRatio = d.kOut > 0 and d.kIn / d.kOut or 1;
	s.energy = clamp((s.energyRatio - 0.40) / 0.55, 0, 1);
	s.protein = d.pNeed > 0 and clamp(d.pIn / d.pNeed, 0, 1) or 1;
	local cNeed, fNeed = d.mOut * T.carbShare / 4, d.mOut * T.fatShare / 9;
	s.macros = d.mOut > 0 and (clamp(d.cIn / cNeed, 0, 1) + clamp(d.fIn / fNeed, 0, 1)) / 2 or 1;
	s.surplus = d.mOut > 0 and clamp(math.max(d.cIn / cNeed, d.fIn / fNeed) - 1, 0, 1) or 0;
	-- The last 5 days exactly: the oldest day fades out while today fills up.
	local today, part = math.floor(now / 24), now / 24 - math.floor(now / 24);
	local k, junk, sum = 0, 0, {};
	for _, b in ipairs(d.days) do
		local age = today - b.day;
		local w = 0;
		if age >= 0 and age < T.qualityDays then w = 1 elseif age == T.qualityDays then w = 1 - part end
		k = k + b.k * w; junk = junk + b.junk * w;
		for _, g in ipairs(RN.GROUPS) do sum[g] = (sum[g] or 0) + b[g] * w end
	end
	local produce, others = 0, 0;
	for _, g in ipairs(RN.GROUPS) do
		s.group[g] = (sum[g] or 0) / T.qualityDays;   -- grams per day
		local part = clamp(s.group[g] / T.target[g], 0, 1);
		if g == "V" or g == "F" then produce = produce + part else others = others + part end
	end
	s.covered = produce + math.min(others, T.groupsNeeded - 1);
	s.junk = k > 0 and junk / k or 0;
	s.vitaminHours = math.max(0, d.vitaminsUntil - now);
	s.quality = math.min(1, s.covered / T.groupsNeeded);
	if s.vitaminHours > 0 then s.quality = math.max(s.quality, T.vitaminQuality) end
	s.quality = clamp(s.quality - math.max(0, s.junk - T.junkFree) * T.junkCost, 0, 1);
	s.nutrition = (0.40 * s.energy + 0.25 * s.protein + 0.20 * s.macros + 0.15 * s.quality) * (0.5 + 0.5 * math.min(s.energy, s.protein));
	-- Vitamin pills stand in for vegetables and fruit while they work.
	local limit = s.vitaminHours > 0 and 1 or T.noProduce + (1 - T.noProduce) * math.min(1, produce);
	s.vitaminC, s.scurvyDays = d.vitaminC / T.vitaminC.full, RN.vitaminDays(d, T.scurvy[2], now);
	s.needsProduce = s.nutrition > limit;
	s.nutrition = math.min(s.nutrition, limit);
	local b = d.days[#d.days];
	s.eatenToday, s.burnedToday, s.proteinToday = b.k, b.out, b.p;
	s.proteinNeed = body.lean * T.proteinPerLean;
	return s;
end

---------------------------------------------------------------- looking ahead
-- Hours until the next things that bring penalties, soonest first, for someone who eats and drinks nothing and goes on at this pace.
-- Runs the mod's own rules on a copy of the saved values. health: 0 to 100.
function RN.forecast(saved, body, kcal, asleep, now, heat, health)
	local d = {};
	for k, v in pairs(saved) do d[k] = v end
	d.smoking = RN.smoking(saved, now);
	d.days = {};
	for i, day in ipairs(saved.days) do
		d.days[i] = {};
		for k, v in pairs(day) do d.days[i][k] = v end
	end
	local function fullness() return RN.fullness(d, body) end
	local function dryness() return -RN.dryness(body, d.dry) end   -- below 0, so that all three fall
	local time = now;
	local function nutrition() return RN.scores(d, body, time).nutrition end
	local waiting, found = {}, {};
	local function wait(key, value, limit, every) table.insert(waiting, { key = key, value = value, limit = limit, every = every, last = value() }) end
	if not T.nutritionOn then   -- no stomach, nutrition or scurvy to look at
	elseif fullness() > T.boredBelow then wait("IGUI_RN_StomachLow", fullness, T.boredBelow, 1)
	elseif fullness() > T.sadBelow then wait("IGUI_RN_StomachEmpty", fullness, T.sadBelow, 1) end
	local level = math.max(2, RN.thirstLevel(d, body) + 1);   -- the first level is only a warning
	if not T.thirstOn then
	elseif level <= 4 then wait("Moodles_Thirst_lvl" .. level, dryness, -T.dryLevels[level], 1)
	else wait("IGUI_RN_DeathByThirst", dryness, -T.dryDeath, 1) end
	local fed = nutrition();
	for i, limit in ipairs({ 0.60, 0.40, 0.20 }) do   -- levels 2 to 4 of the Hungry moodle, as in T.hunger
		if T.nutritionOn and fed >= limit then wait("Moodles_Hungry_lvl" .. (i + 1), nutrition, limit, 4); break end
	end
	local scurvy = RN.scurvyLevel(d);
	if not T.nutritionOn then
	elseif scurvy < 2 then wait("IGUI_RN_Scurvy", function() return d.vitaminC / T.vitaminC.full end, T.scurvy[2], 4)
	elseif scurvy == 4 and health and health * T.scurvyDays * 0.24 <= T.forecastHours then
		table.insert(found, { key = "IGUI_RN_DeathByScurvy", hours = health * T.scurvyDays * 0.24 });
	end
	for step = 1, T.forecastHours / T.forecastStep do
		if #waiting == 0 then break end
		time = now + step * T.forecastStep;
		RN.step(d, body, T.forecastStep, kcal, asleep, time, heat);
		for i = #waiting, 1, -1 do
			local w = waiting[i];
			if step % w.every == 0 then
				local value = w.value();
				if value <= w.limit then
					local part = w.last > value and (w.last - w.limit) / (w.last - value) or 1;
					table.insert(found, { key = w.key, hours = (step - w.every + w.every * part) * T.forecastStep });
					table.remove(waiting, i);
				end
				w.last = value;
			end
		end
	end
	table.sort(found, function(a, b) return a.hours < b.hours end);
	return found;
end

-- For the panel: worked out at most once every 30 updates.
function RN.ahead(player)
	local l = RN.live(player);
	l.ahead = l.ahead or RN.forecast(RN.get(player), l.body, l.pace or l.rate, l.activity == "sleep", RN.now(), l.heat, player:getBodyDamage():getOverallBodyHealth());
	return l.ahead;
end

---------------------------------------------------------------- foods
local function emptyWeight(item)
	local name = item:getReplaceOnUse() and item:getReplaceOnUseFullType();
	local script = name and ScriptManager.instance:getItem(name);
	return script and script:getActualWeight() or 0;
end

local known = {};
-- Weight, calories and group of one whole ingredient, by item type.
local function ingredient(fullType)
	if known[fullType] == nil then
		local item = instanceItem(fullType);
		if item and instanceof(item, "Food") then
			known[fullType] = { kg = math.max(0.001, item:getActualWeight() - emptyWeight(item)), kcal = item:getCalories(), fat = item:getLipids(), mix = RN.plainMix(item),
				vitaminC = RN.plainVitaminC(item) * (RN.edible[item:getType()] or 1), loses = RN.losesVitaminC(item) };
		else
			known[fullType] = false;
		end
	end
	return known[fullType];
end

function RN.plainMix(food)
	local name = food:getFullType();
	local mix = RN.foods[string.sub(name, 1, 5) == "Base." and string.sub(name, 6) or name];   -- other mods' foods have their module in the name
	if mix then return mix end
	return RN.types[food:getFoodType() or ""] or {};
end

-- Vitamin C in mg per kg, before it is cooked in the game. Fruit and vegetables of mods without a table get a careful guess.
function RN.plainVitaminC(food)
	local name = food:getFullType();
	if string.sub(name, 1, 5) == "Base." then return RN.vitaminC[string.sub(name, 6)] or 0 end
	if RN.vitaminC[name] then return RN.vitaminC[name] end
	local mix = RN.plainMix(food);
	return T.vitaminC.other * ((mix.V or 0) + (mix.F or 0));
end

-- The share of it that is raw, 0 to 1: only that part suffers from cooking. A tin has had its loss.
function RN.losesVitaminC(food)
	local name = food:getFullType();
	local base = string.sub(name, 1, 5) == "Base.";
	if base then name = string.sub(name, 6) end
	return RN.losesByCooking[name] or (base or RN.vitaminC[name]) and 0 or 1;
end

-- Groups of a food and its vitamin C in mg per kg, as it is now, cooked or not. For a dish those are per kg of its ingredients, and so are
-- the calories, which come third.
function RN.foodMix(food)
	local cooked = food:isCooked() and T.vitaminC.cooked or 1;
	local function plain() return RN.plainMix(food), RN.plainVitaminC(food) * (1 - RN.losesVitaminC(food) * (1 - cooked)), nil end
	-- a piece of a divided dish has its list in RWN_in, written by RealWeightsNutrition_Divide.lua
	local divided = food:hasModData() and food:getModData().RWN_in or nil;
	if not divided and not food:haveExtraItems() then return plain() end
	local mix, total, kg, kcal, fat, healthy, vitaminC = {}, 0, 0, 0, 0, 0, 0;
	local function add(m, weight)
		total = total + weight;
		for g, share in pairs(m) do
			if g ~= "H" then mix[g] = (mix[g] or 0) + share * weight end
		end
	end
	local function addList(list)
		for i = 0, (list and list:size() or 0) - 1 do
			local it = ingredient(list:get(i));
			if it then
				-- A dish takes only part of a big ingredient: a spoon of oil or nut butter, a pinch of salt.
				local w = math.min(it.kg, it.mix.N == 1 and (it.mix.H and 0.04 or 0.02) or 0.3);
				add(it.mix, w);
				fat = fat + it.fat / it.kg * w; healthy = healthy + it.fat / it.kg * w * (it.mix.H or 0);
				kg = kg + w; kcal = kcal + it.kcal / it.kg * w;
				vitaminC = vitaminC + it.vitaminC * (1 - it.loses * (1 - cooked)) * (it.mix.N == 1 and math.min(w, T.vitaminC.seasoning) or w);
			end
		end
	end
	addList(food:getExtraItems());
	if divided then
		local names = luautils.split(divided, ";");
		addList({ size = function() return #names end, get = function(_, i) return names[i + 1] end });
	end
	addList(food:getSpices());   -- the game lists sauces such as marinara here
	local base = divided and RN.bases[food:getModData().RWN_from] or RN.bases[food:getType()];   -- a slice of sweet pie has the crust of the whole one
	if base then
		add(base, 0.3);
		local sweet, watery = base.J, base.V == 1;   -- a tomato broth has next to no calories
		kg = kg + 0.3; kcal = kcal + 0.3 * (sweet and 3500 or watery and 180 or 1500);
		fat = fat + 0.3 * (sweet and 150 or watery and 2 or 20);
	end
	if total <= 0 then return plain() end
	for _, g in ipairs({ "V", "F", "S", "P", "D", "J", "N" }) do mix[g] = mix[g] and mix[g] / total end
	if healthy > 0 then mix.H = healthy / fat end   -- share of the dish's fat
	return mix, vitaminC / kg, kcal / kg;
end

-- The share of what is left that the game will really take (same rules as its Eat function).
function RN.realShare(food, share)
	share = clamp(share, 0, 1);
	local hunger, thirst = food:getHungChange(), food:getThirstChange();
	if food:getBaseHunger() ~= 0 and hunger ~= 0 then share = clamp(food:getBaseHunger() * share / hunger, 0, 1) end
	if hunger < 0 and hunger * (1 - share) > -0.01 then share = 1 end
	if hunger == 0 and thirst < 0 and thirst * (1 - share) > -0.01 then share = 1 end
	return share;
end

function RN.mealFromFood(food, share)
	share = RN.realShare(food, share);
	local kcal = food:getCalories();
	if kcal == 0 and food:getHungChange() == 0 then return nil end   -- cigarettes and the like
	local kg = math.max(0, food:getActualWeight() - emptyWeight(food)) * (RN.edible[food:getType()] or 1);
	local mix, vitaminC, density = RN.foodMix(food);
	vitaminC = vitaminC * kg;
	-- A bowl or slice lists the full weight of every ingredient of the whole dish, so its weight is capped by its calories.
	-- The same calories tell how many kg of ingredients it holds, without the water of a soup: that is where the vitamin C is.
	if density and density > 0 then vitaminC = vitaminC / math.max(kg, 0.001) * kcal / density; kg = math.min(kg, 1.5 * kcal / density) end
	local n = food:isBurnt() and share / 5 or share;
	local spoiled = food:isBurnt() or food:isRotten();
	-- What isn't carbs, fat or protein is water.
	local water = math.max(0, kg - (food:getCarbohydrates() + food:getLipids() + food:getProteins()) / 1000);
	return { kg = kg * share, water = water * share, kcal = kcal * n, c = food:getCarbohydrates() * n, f = food:getLipids() * n, p = food:getProteins() * n,
		mix = mix, vitaminC = spoiled and 0 or vitaminC * share, spoiled = spoiled };
end

function RN.mealFromFluid(container, share)
	local amount = container:getAmount() * share;
	if amount <= 0 then return nil end
	local fluid, props = container:getPrimaryFluid(), container:getProperties();
	local vitaminC = 0;
	for name, mg in pairs(RN.vitaminCDrinks) do   -- also in a mixed drink
		local drink = Fluid.Get(name);   -- none when the mod it comes from is off
		if drink then vitaminC = vitaminC + mg * container:getSpecificFluidAmount(drink) end
	end
	local water = container:getAmount() - (props:getCarbohydrates() + props:getLipids() + props:getProteins()) / 1000 - props:getAlcohol() * T.alcoholWater;
	local sea = Fluid.Get("SeaWater");
	if sea then water = water - T.seaWater * container:getSpecificFluidAmount(sea) end
	return { liquid = true, kg = amount, water = water * share, kcal = props:getCalories() * share, c = props:getCarbohydrates() * share, f = props:getLipids() * share, p = props:getProteins() * share,
		vitaminC = vitaminC * share, mix = fluid and RN.fluids[fluid:getFluidTypeString()] or {} };
end

---------------------------------------------------------------- reading the player
local live = {};   -- per player: time of the last update, body, load, current activity

function RN.effort(player)
	if player:isAsleep() then return 0, "sleep" end
	if player:getVehicle() then return T.sit, "sit" end
	if player:isPerformingShoveAnimation() or player:isPerformingStompAnimation() then return T.melee, "melee" end
	if player:isPerformingAttackAnimation() then
		local weapon = player:getPrimaryHandItem();
		if not (weapon and instanceof(weapon, "HandWeapon") and weapon:isRanged()) then return T.melee, "melee" end
	end
	local moving = player:isPlayerMoving();
	if moving and player:isSprinting() then return T.sprint, "sprint" end
	if moving and player:isRunning() then return T.run, "run" end
	if player:isClimbing() then return T.climb, "climb" end
	local effort, name = T.stand, "stand";
	if moving then effort, name = T.walk, "walk" elseif player:isSitting() or player:isResting() then effort, name = T.sit, "sit" end
	local actions = player:getCharacterActions();
	if actions and not actions:isEmpty() then
		local queue = ISTimedActionQueue.getTimedActionQueue(player).queue;
		local work = queue and queue[1] and queue[1].caloriesModifier;
		if work then
			local e = 1 + 0.6 * work;
			if e > effort then effort, name = e, "work" end
		end
	end
	return effort, name;
end

function RN.readBody(player)
	RN.readOptions();
	local burn = 1;
	if player:hasTrait(CharacterTrait.WEIGHT_GAIN) then burn = burn - T.metabolism end
	if player:hasTrait(CharacterTrait.WEIGHT_LOSS) then burn = burn + T.metabolism end
	local appetite = player:hasTrait(CharacterTrait.HEARTY_APPETITE) and T.heartyAppetite or player:hasTrait(CharacterTrait.LIGHT_EATER) and T.lightEater or 1;
	local body = RN.body(player:getNutrition():getWeight(), player:getPerkLevel(Perks.Strength), player:getPerkLevel(Perks.Fitness), burn * T.burnShare, appetite);
	local thirst = player:hasTrait(CharacterTrait.HIGH_THIRST) and T.highThirst or player:hasTrait(CharacterTrait.LOW_THIRST) and T.lowThirst;
	if thirst then body.sweat, body.reserve = thirst.sweat, thirst.reserve end
	return body;
end

---------------------------------------------------------------- effects on tiredness and endurance
-- How strong the effects are: 0 = none, 1 = full.
function RN.hardship(nutrition) return not T.nutritionOn and 0 or clamp((T.effectsBelow - nutrition) / T.effectsBelow, 0, 1) end

-- Thirst and scurvy come on top of low nutrition.
function RN.effects(nutrition, thirst, scurvy)
	local x, dry, sick = RN.hardship(nutrition), T.thirstEffects[thirst or 0] or T.thirstEffects[1], T.scurvyEffects[scurvy or 0] or T.scurvyEffects[1];
	local share = T.penalties;
	return { strength = math.min(1, math.max(x, dry.endurance, sick.tiredness) * share), tiredness = 1 + (T.tiredness * x + dry.tiredness + sick.tiredness) * share, loss = 1 + (T.enduranceLoss * x + dry.endurance) * share,
		gain = math.max(0.05, 1 - (1 - (1 - T.enduranceGain * x) * (1 - dry.endurance)) * share) };   -- never none: resting has to end some day
end

-- Takes the current values as the new starting point: what changed before this is left alone.
function RN.resync(player)
	local l, stats = RN.live(player), player:getStats();
	l.fatigue, l.endurance = stats:get(CharacterStat.FATIGUE), stats:get(CharacterStat.ENDURANCE);
end

-- The game changes both values a little every update. We look at that change and add to it or take part of it back.
function RN.applyEffects(player, l)
	local stats = player:getStats();
	if l.fatigue and l.nutrition and not player:isGodMod() then
		local e = RN.effects(l.nutrition, l.thirst, l.scurvy);
		if e.strength > 0 then
			local tired = stats:get(CharacterStat.FATIGUE) - l.fatigue;
			if tired > 0 and tired < 0.1 then stats:add(CharacterStat.FATIGUE, tired * (e.tiredness - 1)) end   -- a bigger jump is not the game wearing the player out
			local now = stats:get(CharacterStat.ENDURANCE);
			local change = now - l.endurance;
			if not player:isUnlimitedEndurance() and math.abs(change) < 0.1 then
				if change < 0 then
					stats:add(CharacterStat.ENDURANCE, change * (e.loss - 1));
				elseif change > 0 and now < 1 then   -- at 1 the rest is over: actions wait for exactly that
					stats:add(CharacterStat.ENDURANCE, change * (e.gain - 1));
				end
			end
		end
	end
	RN.resync(player);
end

---------------------------------------------------------------- hunger: the Hungry moodle shows nutrition
-- What the game itself does to hunger no longer matters: ours is put back on every update.
function RN.applyHunger(player, l)
	if player:isGodMod() then return end   -- the game keeps it at 0
	player:getStats():set(CharacterStat.HUNGER, RN.curve(T.hunger, l.nutrition));
end

local function fullness(l, d) return RN.fullness(d, l.body) end

-- While eating and drinking, hunger is how empty the stomach is: alcohol hits harder on an empty one.
function RN.beforeMeal(player)
	local l, d = RN.live(player), RN.get(player);
	RN.applyEffects(player, l);
	l.mealCalories = player:getNutrition():getCalories();
	if not T.nutritionOn or not l.nutrition or player:isGodMod() then return end
	player:getStats():set(CharacterStat.HUNGER, clamp(1 - fullness(l, d), 0, 1));
	l.eating = true;
end

function RN.afterMeal(player, meal)
	local l = RN.live(player);
	RN.resync(player);   -- what food does to tiredness is left alone
	if l.calories and l.mealCalories then
		l.calories = l.calories + player:getNutrition():getCalories() - l.mealCalories;
		-- The game drops what doesn't fit in its reserve. A very big meal still counts in full.
		if meal then l.extra = (l.extra or 0) + math.max(0, l.mealCalories + meal.kcal - 3700) end
	end
	if l.eating then RN.applyHunger(player, l) end
	l.eating = nil;
end

---------------------------------------------------------------- fullness: the "food eaten" moodle shows how full the stomach is
function RN.fullnessLevel(full)
	local level = 0;
	for i, from in ipairs(T.fullLevels) do if full >= from then level = i end end
	return level;
end

-- The game's own rule (its isInCombat is closed to mods): a zombie very close, or three or more after you.
function RN.inCombat(player)
	local stats = player:getStats();
	return stats:getNumVeryCloseZombies() > 0 or stats:getNumChasingZombies() >= 3;
end

function RN.applyFullness(player, l, d, hours)
	local body, stats, full = player:getBodyDamage(), player:getStats(), T.nutritionOn and fullness(l, d) or 1;
	local level = T.nutritionOn and RN.fullnessLevel(full) or 0;
	if T.nutritionOn then body:setHealthFromFoodTimer(level * body:getStandardHealthFromFoodTime()) end   -- the highest value of each moodle level
	-- The moodle also clears poison a bit faster, meant for a short while after a feast. Not for every full stomach.
	if level > 0 and stats:get(CharacterStat.POISON) > 0 then stats:add(CharacterStat.POISON, 0.00015 * level) end
	if player:isGodMod() or player:isAsleep() then return end
	local now = RN.now();
	if RN.inCombat(player) then l.fought = now end
	if full >= T.boredBelow then
		d.boredom = nil;
	elseif not l.fought or now < l.fought or now - l.fought >= T.boredomRests then   -- in and just after a fight the value waits, and the game clears the boredom there is
		d.boredom = math.min(T.boredMax, (d.boredom or 0) + T.boredPerHour * hours);
		-- Panic clears boredom in the game: leave it so.
		if stats:get(CharacterStat.PANIC) <= 5 and stats:get(CharacterStat.BOREDOM) < d.boredom then stats:set(CharacterStat.BOREDOM, d.boredom) end
	end
	local sad = stats:get(CharacterStat.UNHAPPINESS);
	if (full < T.sadBelow or (l.thirst or 0) >= T.sadFrom) and sad < T.sadMax then stats:set(CharacterStat.UNHAPPINESS, math.min(T.sadMax, sad + T.sadPerHour * hours)) end
end

---------------------------------------------------------------- thirst: the game's moodle shows the water missing
-- The thirst value for the water still to drink: what is missing, less what is in the stomach.
function RN.toDrink(d, body)
	return RN.curve(T.thirst, RN.dryness(body, d.dry - d.water));
end

-- What thirst does to the body goes away as the water is taken up. The moodle never shows less than that; the first level, which does
-- nothing, goes away as soon as you drink enough.
function RN.applyThirst(player, l, d)
	local level = 0;
	if not player:isGodMod() then   -- there the game keeps thirst at 0
		level = RN.thirstLevel(d, l.body);
		player:getStats():set(CharacterStat.THIRST, math.max(RN.toDrink(d, l.body), level >= 2 and T.thirst[level + 1][2] or 0));
	end
	local changed = l.thirst ~= level;
	l.thirst = level;
	if level >= T.noSprintFrom then
		player:setAllowSprint(false); l.noSprint = true;
	elseif l.noSprint then
		player:setAllowSprint(true); l.noSprint = nil;
	end
	-- Pain wears off by itself once this stops.
	local parts = player:getBodyDamage();
	for name, pain in pairs(T.thirstPain[level] or {}) do
		local part = parts:getBodyPart(BodyPartType[name]);
		local now = part:getAdditionalPain();
		-- With injuries set to hurt more, the cramps alone reach the top of the second pain level.
		if name == "Head" and level == 4 and SandboxVars.InjurySeverity == 3 then pain = 0 end
		-- The headache of the level before makes way for this one's. More than that comes from something else.
		if now < pain or (changed and now <= RN.mostThirstPain(name)) then part:setAdditionalPain(pain) end
	end
	if level == 4 then
		local stats = player:getStats();
		if stats:get(CharacterStat.INTOXICATION) < T.dizzy then stats:set(CharacterStat.INTOXICATION, T.dizzy) end   
		RN.blur(player);
		l.blurred = true;
	elseif l.blurred then
		player:updateVisionEffects(); l.blurred = nil;
		local stats = player:getStats();   -- otherwise it would fade slowly, as a hangover from drinks nobody had
		if stats:get(CharacterStat.INTOXICATION) <= T.dizzy then stats:set(CharacterStat.INTOXICATION, 0) end
	end
end

function RN.mostThirstPain(name)
	local most = 0;
	for _, level in ipairs(T.thirstPain) do most = math.max(most, level[name] or 0) end
	return most;
end

-- The pain value without what scurvy and the last thirst level cause, counted the way the game does.
function RN.otherPain(player)
	local l, body, sum = RN.live(player), player:getBodyDamage(), 0;
	local function ours(name)
		if name == "LowerLeg_L" or name == "LowerLeg_R" then return (l.scurvy or 0) >= 2 and T.scurvyPain[4] or 0 end
		return l.thirst == 4 and RN.mostThirstPain(name) or 0;
	end
	for i = 0, body:getBodyParts():size() - 1 do
		local part = body:getBodyParts():get(i);
		local extra = part:getAdditionalPain();
		local known = extra > 0 and extra <= ours(BodyPartType.ToString(part:getType()));
		if known then part:setAdditionalPain(0) end
		sum = sum + part:getPain() * BodyPartType.getPainModifyer(i);
		if known then part:setAdditionalPain(extra) end
	end
	return sum - body:getPainReduction();
end

-- Someone dying of thirst is drowsy. The game refuses sleep from the second pain level, and any pain makes falling asleep slower. Both are
-- skipped for whoever took sleeping pills, so the character counts as that while the game decides. Wounds, panic and bad smells still
-- keep them awake, and so do the game's other rules.
-- The same goes for the sore knees of scurvy, which would otherwise keep someone awake for weeks.
function RN.drowsy(player)
	local l, moodles = RN.live(player), player:getMoodles();
	local sore = (l.scurvy or 0) >= 2 and moodles:getMoodleLevel(MoodleType.PAIN) >= 2;
	if (l.thirst ~= 4 and not sore) or player:getSleepingTabletEffect() >= 2000 then return false end
	return moodles:getMoodleLevel(MoodleType.PANIC) == 0 and moodles:getMoodleLevel(MoodleType.NOXIOUS_SMELL) == 0 and RN.otherPain(player) <= 20;
end

function RN.asDrowsy(player, f, ...)
	if not RN.isTracked(player) or not guarded("drowsiness", RN.drowsy, player) then return f(...) end
	local pills = player:getSleepingTabletEffect();
	player:setSleepingTabletEffect(2000);
	local ok, result = pcall(f, ...);
	player:setSleepingTabletEffect(pills);
	if not ok then error(result) end
	return result;
end

-- The blur of a Short Sighted character without glasses, or of anyone with the wrong ones. The game only looks at that trait and at the
-- glasses, so the trait is set to whatever blurs for the moment that it looks. That way no glasses help.
function RN.blur(player)
	local traits, trait = player:getCharacterTraits(), CharacterTrait.SHORT_SIGHTED;
	local own, needed = traits:get(trait), not player:isWearingGlasses();
	if own ~= needed then traits:set(trait, needed) end
	player:updateVisionEffects();
	if own ~= needed then traits:set(trait, own) end
end

-- Health runs out between the last level and death: all of it over that distance, for someone who was unhurt.
function RN.dehydrate(player, before, after)
	if after <= before or player:isGodMod() then return end
	local from, body = T.dryLevels[4], player:getBodyDamage();
	local lost = (after - math.max(before, from)) / (T.dryDeath - from) * 100;
	if after >= T.dryDeath then lost = 1000 end
	if lost > 0 then body:ReduceGeneralHealth(lost) end
end

---------------------------------------------------------------- scurvy
local SAY = { "IGUI_RN_ScurvySay1", "IGUI_RN_ScurvySay2", "IGUI_RN_ScurvySay3", "IGUI_RN_ScurvySay4" };

function RN.applyScurvy(player, l, d, hours)
	local level = player:isGodMod() and 0 or RN.scurvyLevel(d);
	l.scurvy = level;
	local body, pain = player:getBodyDamage(), T.scurvyPain[level] or 0;
	for _, name in ipairs({ "LowerLeg_L", "LowerLeg_R" }) do   -- wears off by itself once this stops
		local part = body:getBodyPart(BodyPartType[name]);
		if part:getAdditionalPain() < pain then part:setAdditionalPain(pain) end
	end
	-- The game rounds health too coarsely for the tiny loss of one update, so it is saved up.
	l.drain = level == 4 and (l.drain or 0) + 100 / (T.scurvyDays * 24) * hours or 0;
	if l.drain >= 0.1 then body:ReduceGeneralHealth(l.drain); l.drain = 0 end
	-- Each level is announced once. It counts as over when the reserve is a bit above its line, so that one fruit a day doesn't repeat it.
	local said = math.min(d.scurvySaid or 0, 4);
	while said > level and d.vitaminC > (T.scurvy[said] + 0.02) * T.vitaminC.full do said = said - 1 end
	if level > said and not player:isAsleep() then
		player:Say(getText(SAY[level]));
		said = level;
	end
	d.scurvySaid = said;
end

---------------------------------------------------------------- drinking
-- Litres to drink now: what is missing, as far as it fits in the stomach.
function RN.wanted(player, full, least)
	local l, d = RN.live(player), RN.get(player);
	return math.max(0, math.min(d.dry - d.water, math.max(least or 0, full * l.body.capacity - (T.nutritionOn and d.solid or 0) - d.liquid)));
end

-- Automatic drinking. The game does none itself once something listens for it, and its own takes twice the thirst value in litres.
function RN.autoDrink(player)
	local ours = RN.isTracked(player) and T.thirstOn;
	local thirst = ours and RN.toDrink(RN.get(player), RN.live(player).body) or player:getStats():get(CharacterStat.THIRST);
	if thirst <= 0.1 or ISTimedActionQueue.hasActionType(player, "ISTransferWaterAction") then return end   -- not from a bottle that is being poured
	local source = player:getWaterSource(player:getInventory():getItems());
	local container = source and source:getFluidContainer();
	local there = container and container:getAmount() or 0;
	if there <= 0 then return end
	local litres = thirst * 2;
	if ours then
		litres = RN.wanted(player, T.autoDrinkTo);
		if litres < math.min(0.1, there) then return end   -- no endless tiny sips when the stomach is full
	end
	player:DrinkFluid(source, math.min(litres, there) / there, false);
end

-- The game's drinking menus and actions read the thirst value as half the litres to drink. For them it is, for a moment.
function RN.asLitres(player, litres, f, ...)
	local stats = player:getStats();
	local thirst = stats:get(CharacterStat.THIRST);
	stats:set(CharacterStat.THIRST, clamp(litres / 2, 0, 1));
	local ok, result = pcall(f, ...);
	stats:set(CharacterStat.THIRST, thirst);
	if not ok then error(result) end
	return result;
end

-- Nobody dies from hunger, and thirst takes health our own way: at the last level of either the game takes health and reports it here, before
-- it looks whether the player is dead. The same amount goes back to the same body parts. At that level wounds still don't heal.
function RN.onDamage(player, kind, amount)
	if kind == "LOWWEIGHT" and RN.isTracked(player) then RN.live(player).lowWeight = true end
	if not (kind == "HUNGRY" and T.nutritionOn or kind == "THIRST" and T.thirstOn) or not RN.isTracked(player) then return end
	guarded("hunger and thirst damage", function()
		local parts = player:getBodyDamage():getBodyParts();
		for i = 0, parts:size() - 1 do parts:get(i):AddHealth(amount / parts:size() / BodyPartType.getDamageModifyer(i)) end
	end);
end

---------------------------------------------------------------- healing
-- How fast health points come back and wounds close, 1 = the game's own speed.
function RN.healing(nutrition, scurvy)
	local bonus, sick = RN.curve(T.healing, nutrition), T.scurvyEffects[scurvy or 0];
	if not sick then return bonus, bonus end
	return scurvy == 4 and 0 or 1, sick.wounds;
end

-- The game heals 8.5 times faster with its "food eaten" moodle. That is off: the moodle shows a full stomach, and healing follows nutrition.
function RN.applyHealing(player, l)
	local body, points, wounds = player:getBodyDamage(), RN.healing(l.nutrition, l.scurvy);
	l.healing = l.healing or { food = body:getHealthFromFood(), awake = body:getStandardHealthAddition(), asleep = body:getSleepingHealthAddition(), reduced = body:getReducedHealthAddition(), severe = body:getSeverlyReducedHealthAddition() };
	body:setHealthFromFood(0);
	body:setStandardHealthAddition(l.healing.awake * points);
	body:setSleepingHealthAddition(l.healing.asleep * points);
	-- The slower speeds the game uses when hungry, thirsty or sick have no bonus, but at the last level of scurvy nothing heals.
	body:setReducedHealthAddition(l.healing.reduced * math.min(1, points));
	body:setSeverlyReducedHealthAddition(l.healing.severe * math.min(1, points));
	RN.healWounds(body:getBodyParts(), l, wounds);
end

local WOUNDS = { "BiteTime", "BurnTime", "ScratchTime", "CutTime", "DeepWoundTime", "FractureTime" };   -- run down to 0

-- Looks at how far each wound has healed since the last time and adds to it, or with scurvy takes some or all of it back. Only what the game heals by itself is sped up:
-- a wound that is waiting for something, such as glass to come out, keeps waiting.
function RN.healWounds(parts, l, factor)
	local last = l.wounds or {};
	l.wounds = {};
	if factor == 1 then return end
	for i = 0, parts:size() - 1 do
		local part, before, now = parts:get(i), last[i] or {}, {};
		for _, name in ipairs(WOUNDS) do
			local time = part["get" .. name](part);
			if time > 0 then
				local healed = (before[name] or 0) - time;
				if healed > 0 and healed < 4 then   -- more is a treatment or a new wound
					part["set" .. name](part, math.max(0.0001, time - healed * (factor - 1)));   -- the last bit is the game's, which then closes the wound
					time = part["get" .. name](part);
				end
				now[name] = time;
			end
		end
		local stitch = part:getStitchTime();   -- counts up to 50
		if stitch > 0 and stitch < 50 then
			local healed = before.stitch and stitch - before.stitch or 0;
			if healed > 0 and healed < 6 then
				part:setStitchTime(math.min(50, stitch + healed * (factor - 1)));
				stitch = part:getStitchTime();
			end
			now.stitch = stitch;
		end
		l.wounds[i] = now;
	end
end

---------------------------------------------------------------- body weight
-- Weight = calories eaten minus calories burned. The game's calorie reserve is kept as a small buffer that evens out meals, inside
-- the range where the game leaves the weight alone. What goes over or under that range becomes body weight.
-- Carbs and fat can only make a day's gain or loss a bit bigger, never cause one: they count once a day, on that day's balance.
function RN.macroWeight(l, d, now)
	local today = math.floor(now / 24);
	local counted = d.macroDay;
	d.macroDay = today;
	local b = d.days[#d.days - 1];
	if counted ~= today - 1 or not b or b.day ~= counted then return 0 end
	local net = b.k - b.out;
	return net / T.kcalPerKg * T.macroWeight * (net > 0 and (l.surplus or 0) or (l.shortage or 0));
end

function RN.applyBurn(player, l, d, burned, now)
	local nutrition = player:getNutrition();
	local reserve = nutrition:getCalories();
	if not l.calories then l.weight = nil end
	-- No change: the game isn't counting (god mode, nutrition switched off). -2200 is the game's floor, where a starved save can start.
	if l.calories and (reserve ~= l.calories or reserve <= -2200) then
		local change = reserve - l.calories;
		-- A rise or a big jump is not the game's burn but something else, such as another mod: keep it.
		reserve = ((change < 0 and change > -100) and l.calories or reserve) - burned + (l.extra or 0);
		RN.applyWeight(nutrition, l, d, reserve, now);
	end
	l.extra, l.lowWeight = nil, nil;
	l.calories, l.weight = nutrition:getCalories(), nutrition:getWeight();
	nutrition:setIncWeight(d.kIn > d.kOut * (1 + T.arrow)); nutrition:setDecWeight(d.kIn < d.kOut * (1 - T.arrow));
end

function RN.applyWeight(nutrition, l, d, reserve, now)
	local weight, kg = nutrition:getWeight(), RN.macroWeight(l, d, now);
	-- Take back what the game's own formula just did. A bigger change comes from somewhere else, such as the admin panel.
	if l.weight and math.abs(weight - l.weight) < 0.01 then weight = l.weight end
	local low = math.min(0, (weight - 70) * 30) + 20;
	local high = math.max(low, 680 + (weight - 80) * 40);
	if reserve > high then
		kg = kg + (reserve - high) / T.kcalPerKg;
		reserve = high;
	elseif reserve < low then
		kg = kg + (reserve - low) / T.kcalPerKg;
		reserve = low;
	end
	nutrition:setCalories(reserve);
	-- Below 35 kg the game keeps 35 and takes health instead, once per update.
	if weight + kg >= 35 or not l.lowWeight then nutrition:setWeight(weight + kg) end
end

---------------------------------------------------------------- Strength and Fitness experience
-- What earned experience is multiplied by: Strength, Fitness.
function RN.experience(nutrition, protein)
	local x = RN.curve(T.experience, nutrition);
	local strength = x * T.proteinStrength * clamp(protein, 0, 1);
	return 1 + (strength - 1) * T.trainingXp, 1 + (x - 1) * T.trainingXp;
end

-- The game's own multiplier on every Strength change, from its protein reserve. Ours replaces it.
function RN.gameProtein(player)
	local p = player:getNutrition():getProteins();
	if p > 50 and p < 300 then return 1.5 elseif p < -300 then return 0.7 end
	return 1;
end

-- Experience at the start and at the end of the level that xp belongs to, and that level. No end at level 10.
local function levelLines(perk, xp)
	local info, low = PerkFactory.getPerk(perk), 0;
	for level = 1, 10 do
		local line = info:getTotalXpForLevel(level);
		if xp < line then return low, line, level - 1 end
		low = line;
	end
	return low, nil, 10;
end

-- The game blocks every Fitness change, up or down, from level 6 with one of these traits (Overweight: from level 9). Our ceiling by body
-- weight replaces that for thin characters, and a loss must always go through. So the traits are off for the moment experience is added.
local THIN, ANY = { "VERY_UNDERWEIGHT", "EMACIATED" }, { "VERY_UNDERWEIGHT", "EMACIATED", "OVERWEIGHT", "OBESE" };
function RN.unblocked(player, names, f, ...)
	local traits, off = player:getCharacterTraits(), {};
	for _, name in ipairs(names) do
		if traits:get(CharacterTrait[name]) then traits:set(CharacterTrait[name], false); table.insert(off, name) end
	end
	local ok, result = pcall(f, ...);
	for _, name in ipairs(off) do traits:set(CharacterTrait[name], true) end
	if not ok then error(result) end
	return result;
end

local correcting = false;
local function moveXp(player, perk, change, game)
	if math.abs(change) < 0.005 then return end
	correcting = true;   -- our own correction reports itself as experience too
	local ok, err = pcall(function()
		local function add() player:getXp():AddXP(perk, change / game, true, false, false) end
		if perk == Perks.Fitness then RN.unblocked(player, change < 0 and ANY or THIN, add) else add() end
	end);
	correcting = false;
	if not ok then error(err) end
end

-- The game has just added this amount, of which only a part (or a bit more) was really earned.
-- When that is less, a gain could cross a level and drop back, with the level-up sound each time. So close to the next level
-- part of the experience is held back (d.held), and paid out when the level is really earned.
-- Below 0, d.held is what faded away without costing the level yet (see RN.faded): gains make up for that first.
-- cap: the most experience the body weight allows, if it sets a limit. Returns what was really gained.
local function settleXp(player, perk, key, amount, earned, game, cap)
	local d = RN.get(player);
	d.held = d.held or { S = 0, F = 0 };
	local now, held = player:getXp():getXP(perk), d.held[key] or 0;
	local before = now - amount;
	local want = before + held + earned;
	local capped = cap ~= nil and want > cap;
	if capped then want = math.max(cap, before + held) end
	local target, crossed = want, false;
	local low, high, level = levelLines(perk, before);
	if held < 0 and want < low + 0.1 then
		target = low + 0.1;   -- not on the line itself, where rounding could cost the level
	elseif (earned < amount or capped) and high and want < high then
		target = math.min(want, math.max(low, high - 3 * amount));
		crossed = now >= high;
	end
	moveXp(player, perk, target - now, game);
	if crossed then RN.keepBook(player, perk, key, level) end
	d.held[key] = want - target;
	return want - before - held;
end

function RN.correctXp(player, perk, key, amount)
	local l = RN.live(player);
	if not l.nutrition then return end
	local strength, fitness = RN.experience(l.nutrition, l.protein);
	local game = key == "S" and RN.gameProtein(player) or 1;
	local earned = amount / game * (key == "S" and strength or fitness);
	local d, new = RN.get(player), RN.get(player).training == nil;
	local t, before = RN.training(player, d)[key], player:getXp():getXP(perk) - amount;
	t.at = RN.now();
	t.best = new and before or math.max(t.best, before);
	if not RN.underfed(l.nutrition) then earned = RN.recover(before + (d.held and d.held[key] or 0), earned, t.best) end
	earned = settleXp(player, perk, key, amount, earned, game, RN.capXp(perk, RN.ceilingNow(player, d)));
	t.best = math.max(t.best, player:getXp():getXP(perk));
	return earned;
end

---------------------------------------------------------------- Strength and Fitness: loss, ceiling and recovery
local SKILLS = { S = "Strength", F = "Fitness" };

-- Saved per skill: the most experience ever reached, and when it was last trained. Any experience earned in it counts as training.
function RN.training(player, d)
	if not d.training then
		d.training = {};
		for key, name in pairs(SKILLS) do d.training[key] = { best = player:getXp():getXP(Perks[name]), at = RN.now() } end
	end
	return d.training;
end

function RN.underfed(nutrition) return nutrition < T.effectsBelow end

-- The share of the experience that is lost per day. idle: hours since the last training.
function RN.fading(key, level, nutrition, protein, idle)
	local underfed, untrained = RN.underfed(nutrition), idle >= T.trainingDays * 24;
	if level < 1 or not (underfed or untrained) then return 0, underfed, untrained end
	local rate = ((underfed and untrained) and T.fadeBoth or T.fadeOne) * level / 100;
	if key == "S" and underfed then rate = rate * RN.curve(T.fadeProtein, protein) end   -- studies show no clear effect on someone who eats enough but is idle
	return rate, underfed, untrained;
end

-- What is left of the experience after some hours, and the level that goes with it. A level is lost when a whole level's worth is gone: level 6
-- goes at the experience where level 5 starts. New characters start right on the line of their level, and level 10 can't hold more than its
-- line, so otherwise one bad hour would cost them a level. Level 1 is never lost.
function RN.faded(key, perk, level, have, hours, nutrition, protein, idle)
	local info, rate, underfed, untrained = PerkFactory.getPerk(perk), RN.fading(key, level, nutrition, protein, idle);
	if rate == 0 then return have, level end
	have = math.max(math.min(have, info:getTotalXpForLevel(1)), have * math.exp(-rate * hours / 24));
	while level > 1 and have <= info:getTotalXpForLevel(level - 1) do level = level - 1 end
	return have, level, underfed, untrained;
end

-- Experience earned below the best ever reached counts ten times, up to that best.
function RN.recover(have, earned, best)
	local room = best - have;
	if room <= 0 then return earned end
	if earned * T.recovery <= room then return earned * T.recovery end
	return room + earned - room / T.recovery;
end

-- The highest level at a body weight. last: the one before, so that the way back up takes a bit more weight.
function RN.ceiling(weight, last)
	if not T.weightLimit then return 10 end
	local function at(kg) return clamp(T.ceilingLevel + math.floor((kg - T.ceilingWeight) / T.ceilingStep), 1, 10) end
	local level = at(weight);
	if last and level > last then return math.max(last, at(weight - T.ceilingMargin)) end
	return level;
end

function RN.ceilingNow(player, d)
	d.ceiling = RN.ceiling(player:getNutrition():getWeight(), d.ceiling);
	return d.ceiling;
end

function RN.capXp(perk, ceiling)
	return ceiling < 10 and PerkFactory.getPerk(perk):getTotalXpForLevel(ceiling + 1) - T.ceilingGap or nil;
end

-- Once an hour. The game changes no experience during sleep, so a night is counted on waking up.
function RN.applyTraining(player, l, d, hours)
	l.fading = (l.fading or 0) + hours;
	if l.fading < 1 or player:isAsleep() then return end
	local passed, training, ceiling, now = l.fading, RN.training(player, d), RN.ceilingNow(player, d), RN.now();
	l.fading = 0;
	local saved = player:getModData();   -- the game's own loss starts when these reach 20,000
	saved.strengthUpTimer, saved.fitnessUpTimer = -50000, -50000;
	for key, name in pairs(SKILLS) do
		local perk, t = Perks[name], training[key];
		local xp, level = player:getXp():getXP(perk), player:getPerkLevel(perk);
		t.best = math.max(t.best, xp);
		if not player:isGodMod() then
			local info = PerkFactory.getPerk(perk);
			local held = d.held and d.held[key] or 0;
			if held < 0 then held = math.max(held, info:getTotalXpForLevel(level - 1) + 1 - xp) end   -- the level was changed by something else
			local left, stays, underfed, untrained = RN.faded(key, perk, level, xp + held, passed, l.nutrition, l.protein, now - t.at);
			local light = stays > ceiling;
			local target = light and math.min(left, RN.capXp(perk, ceiling)) or math.min(xp, math.max(left, info:getTotalXpForLevel(stays) + 0.1));
			if light or left < xp + held then
				d.held = d.held or { S = 0, F = 0 };
				d.held[key] = light and 0 or left - target;
				moveXp(player, perk, target - xp, key == "S" and RN.gameProtein(player) or 1);
				if player:getPerkLevel(perk) < level then
					local why = light and "IGUI_RN_TooLight" or (underfed and untrained) and "IGUI_RN_UnderfedUntrained" or underfed and "IGUI_RN_Underfed" or "IGUI_RN_Untrained";
					HaloTextHelper.addBadText(player, getText("IGUI_RN_LevelLost", getText("IGUI_perks_" .. name), tostring(player:getPerkLevel(perk)), getText(why)));
				end
			end
		end
	end
end

-- For the panel. nextWeight: the body weight that allows one level more, if it is the weight that limits this skill now.
-- lost: days until the level is lost, going on like this.
function RN.trainingState(player, key, nutrition, protein)
	local d, perk = RN.get(player), Perks[SKILLS[key]];
	local info, t, xp, level, ceiling = PerkFactory.getPerk(perk), RN.training(player, d)[key], player:getXp():getXP(perk), player:getPerkLevel(perk), RN.ceilingNow(player, d);
	local low, high = levelLines(perk, xp);
	local _, _, best = levelLines(perk, t.best);
	local have, idle = xp + (d.held and d.held[key] or 0), RN.now() - t.at;
	local rate, underfed, untrained = RN.fading(key, level, nutrition, protein, idle);
	if have <= info:getTotalXpForLevel(1) then rate = 0 end
	local limited = ceiling < 10 and math.max(level, best) >= ceiling;
	local part, lost = high and (xp - low) / (high - low) or 1, nil;
	if level > 1 then
		local below = info:getTotalXpForLevel(level - 1);
		if rate > 0 then lost = math.max(0, math.log(have / below) / rate) end
		if have < low then part = (have - below) / (low - below) end   -- how much of the level is left
	end
	return { level = level, best = best, part = part, rate = rate, underfed = underfed, untrained = untrained, ceiling = ceiling, lost = lost,
		nextWeight = limited and T.ceilingWeight + (ceiling + 1 - T.ceilingLevel) * T.ceilingStep + T.ceilingMargin or nil,
		recovering = not underfed and t.best - have > 1 and level <= ceiling and have < (RN.capXp(perk, ceiling) or t.best) - 1,
		days = math.max(0, T.trainingDays - idle / 24) };
end

-- All other skills: focus.
function RN.focusXp(player, perk, amount)
	local l, d, id = RN.live(player), RN.get(player), perk:getId();
	if not l.nutrition then return end
	local _, _, level = levelLines(perk, player:getXp():getXP(perk) - amount);
	local share = RN.xpShare(RN.focus(player), id, level);
	if share ~= 1 or (d.held and (d.held[id] or 0) > 0) then
		settleXp(player, perk, id, amount, amount * share, 1);
		if d.held[id] < 0.001 then d.held[id] = nil end
	end
	return amount * share;
end

local crafted;   -- what a craft gives, while the game completes it
function RN.onXp(player, perk, amount)
	if correcting or not amount or amount <= 0 then return end
	local earned;
	if RN.isTracked(player) then
		local key = perk == Perks.Strength and "S" or perk == Perks.Fitness and "F" or nil;
		if key then
			if T.nutritionOn then earned = guarded("experience", RN.correctXp, player, perk, key, amount) end
		elseif T.focusOn then
			earned = guarded("focus and experience", RN.focusXp, player, perk, amount);
		end
	end
	if crafted then table.insert(crafted, { player = player, perk = perk, earned = earned or amount }) end
end

-- Crafting and building show their experience above the character's head before a mod hears of it. So the game's text is switched off
-- while it completes the craft, and the same text is shown right after, with the experience really earned.
function RN.craftingText(class)
	local perform = class.performCurrentRecipe;
	class.performCurrentRecipe = function(self)
		local core = getCore();
		if crafted or not core:getOptionShowCraftingXP() then return perform(self) end
		crafted = {};
		core:setOptionShowCraftingXP(false);
		local ok, result = pcall(perform, self);
		core:setOptionShowCraftingXP(true);
		local gains = crafted;
		crafted = nil;
		guarded("crafting text", function()
			for _, g in ipairs(gains) do
				local shown = math.floor(g.earned * 10 + 0.5) / 10;
				if shown > 0 then HaloTextHelper.addGoodText(g.player, string.format("%s XP: %.1f", PerkFactory.getPerk(g.perk):getName(), shown), "[br/]") end
			end
		end);
		if not ok then error(result) end
		return result;
	end
end

---------------------------------------------------------------- skill books and false levels
-- The game drops a skill book's multiplier when the book's last level is reached. If that level is taken back, the book goes on working.
-- Books cover two levels each: 1-2, 3-4... and only the one for the next level can be read.
function RN.rememberBooks(player, l)
	local xp = player:getXp();
	l.books = {};
	for i = 0, PerkFactory.PerkList:size() - 1 do
		local perk = PerkFactory.PerkList:get(i):getType();
		local times = xp:getMultiplier(perk);
		if times > 0 then l.books[perk:getId()] = times end
	end
end

function RN.keepBook(player, perk, id, level)
	local l, xp = RN.live(player), player:getXp();
	local last = 2 * math.floor(level / 2) + 2;
	if l.books and l.books[id] and xp:getMultiplier(perk) == 0 and player:getPerkLevel(perk) < last then
		xp:addXpMultiplier(perk, l.books[id], last - 1, last);
	end
end

---------------------------------------------------------------- focus
-- value: 0 to 100. inAction: the same without panic and pain. causes: what lowers it, worst first.
function RN.focus(player)
	local moodles, lost, nerves, causes = player:getMoodles(), 0, 0, {};
	for _, m in ipairs(T.focusMoodles) do
		local points = math.floor(m.weight * (T.focusCost[moodles:getMoodleLevel(MoodleType[m.name])] or 0) * T.focusShare + 0.5);
		if points > 0 then
			lost = lost + points;
			if m.name == "PANIC" or m.name == "PAIN" then nerves = nerves + points end
			local at = 1;
			while causes[at] and causes[at].points >= points do at = at + 1 end
			table.insert(causes, at, { name = m.name, points = points });
		end
	end
	return { value = math.max(0, 100 - lost), inAction = math.max(0, 100 - lost + nerves), causes = causes };
end

local CAUSE = { PANIC = "IGUI_RN_Panic", TIRED = "IGUI_RN_Tired", PAIN = "IGUI_RN_Pain", UNHAPPY = "IGUI_RN_Sad", STRESS = "IGUI_RN_Stress" };
function RN.focusCauses(focus)
	local names = {};
	for _, c in ipairs(focus.causes) do table.insert(names, string.format("%s -%d", getText(CAUSE[c.name]), c.points)) end
	return table.concat(names, ", ");
end

function RN.readingSpeed(focus)
	if focus.value >= 100 then return 1 + T.focusBonus end
	return math.max(focus.value, T.focusLearn) / 100;
end

-- The share of the experience that is earned, for a skill (its id) at a level.
function RN.xpShare(focus, id, level)
	if focus.value >= 100 then return 1 + T.focusBonus end
	local lost = 100 - (T.focusInAction[id] and focus.inAction or focus.value);
	return math.max(0, 1 - lost / 100 * RN.curve(T.focusLoss, level));
end

-- Skill books, recipe magazines and schematics. Comics, novels, newspapers and pictures teach nothing.
function RN.teaches(item)
	if SkillBook[item:getSkillTrained() or ""] then return true end
	local recipes = item:getLearnedRecipes();
	if recipes and not recipes:isEmpty() then return true end
	return item:hasModData() and item:getModData().learnedRecipe ~= nil;
end

function RN.canLearn(player) return not T.focusOn or not RN.isTracked(player) or RN.focus(player).value >= T.focusLearn end

-- Reading and research take their normal time divided by the focus, and follow it while they last.
function RN.focusAction(class, learning)
	local adjust, update, valid = class.adjustMaxTime, class.update, class.isValid;
	class.adjustMaxTime = function(self, time)
		local normal = adjust(self, time);
		self.realNutritionTime = nil;
		if time <= 1 or not T.focusOn or not RN.isTracked(self.character) then return normal end
		return guarded("reading speed", function()
			-- The game makes every action 25% longer per level of sadness. Focus counts sadness already.
			normal = normal / (1 + self.character:getMoodles():getMoodleLevel(MoodleType.UNHAPPY) / 4);
			local speed = RN.readingSpeed(RN.focus(self.character));
			self.realNutritionTime, self.realNutritionSpeed = normal, speed;
			return normal / speed;
		end) or normal;
	end
	class.update = function(self)
		update(self);
		if not self.realNutritionTime or not T.focusOn then return end
		guarded("reading speed", function()
			local speed = RN.readingSpeed(RN.focus(self.character));
			if speed == self.realNutritionSpeed then return end
			local done = self:getJobDelta();
			self.realNutritionSpeed = speed;
			self.maxTime = self.realNutritionTime / speed;
			self.action:setTime(self.maxTime);
			self:setCurrentTime(self.maxTime * done);   -- the pages read stay read
		end);
	end
	class.isValid = function(self)
		if not valid(self) then return false end
		if guarded("learning", function() return learning(self) and not RN.canLearn(self.character) end) then
			HaloTextHelper.addBadText(self.character, getText("IGUI_RN_NoFocus"));
			return false;
		end
		return true;
	end
end

-- The menu of an item: what can't be learned now is greyed out, with the reason.
function RN.greyOut(n, context)
	local player, menu = getSpecificPlayer(n), ISInventoryPaneContextMenu;
	if RN.canLearn(player) then return end
	local focus = RN.focus(player);
	for _, option in ipairs(context.options) do
		local learning = option.onSelect ~= nil and option.onSelect == menu.onResearchRecipe;
		if option.onSelect ~= nil and option.onSelect == menu.onLiteratureItems then
			for _, item in ipairs(ISInventoryPane.getActualUniqueItems(option.target)) do learning = learning or RN.teaches(item) end
		end
		if learning and not option.notAvailable then
			option.notAvailable = true;
			option.toolTip = menu.addToolTip();
			option.toolTip.description = getText("IGUI_RN_NoFocusTip", tostring(focus.value), tostring(T.focusLearn)) .. " <LINE> " .. RN.focusCauses(focus);
		end
	end
end

-- Foraging shows the experience it gives above the character's head. This makes it the experience really earned, once.
function RN.foragingText(show)
	return function(player, perk, amount)
		if perk == Perks.PlantScavenging and amount > 0 and T.focusOn and RN.isTracked(player) then
			if correcting then return end
			amount = guarded("foraging text", function() return amount * RN.xpShare(RN.focus(player), perk:getId(), player:getPerkLevel(perk)) end) or amount;
		end
		return show(player, perk, amount);
	end
end

function RN.get(player)
	local md = player:getModData();
	if md.RealNutrition and md.RealNutrition.version == 1 then   -- 0.1 had beans and nuts as one group
		for _, b in ipairs(md.RealNutrition.days) do b.H = T.target.H * 0.5; b.B = nil end
		md.RealNutrition.version = 2;
	end
	if not md.RealNutrition or md.RealNutrition.version ~= 2 then md.RealNutrition = RN.newData(RN.readBody(player), RN.now()) end
	local d = md.RealNutrition;
	d.dry, d.water = d.dry or 0, d.water or 0;   -- saves from before 0.11
	d.vitaminC, d.smokes = d.vitaminC or T.vitaminC.full, d.smokes or {};   -- before 0.15
	return d;
end

function RN.live(player)
	local n = player:getPlayerNum();
	if not live[n] or live[n].player ~= player then
		live[n] = { player = player, last = RN.now(), body = RN.readBody(player), load = player:getInventory():getContentsWeight(), ticks = 0, rate = 0, activity = "stand" };
	end
	return live[n];
end

-- What a part leaves behind when it is switched off during a game goes back to what the game had. Switched on again, nutrition starts like
-- a new character, and thirst with no water missing: what happened in between followed other rules.
function RN.switchParts(player, l, d, now)
	if T.nutritionOn and d.nutritionOff then
		for k, v in pairs(RN.newData(l.body, now)) do if k ~= "dry" and k ~= "water" then d[k] = v end end
		if d.training then for _, t in pairs(d.training) do t.at = now end end
		d.macroDay, d.ceiling, d.nutritionOff, l.calories = nil, nil, nil, nil;
	elseif not T.nutritionOn then
		if l.healing then
			local body, was = player:getBodyDamage(), l.healing;
			body:setHealthFromFood(was.food); body:setStandardHealthAddition(was.awake); body:setSleepingHealthAddition(was.asleep);
			body:setReducedHealthAddition(was.reduced); body:setSeverlyReducedHealthAddition(was.severe);
			body:setHealthFromFoodTimer(0);
		end
		l.healing, l.wounds, l.calories, l.extra, l.scurvy, l.drain, l.fading = nil, nil, nil, nil, 0, 0, 0;
		if d.held then d.held.S, d.held.F = 0, 0 end
		d.boredom, d.scurvySaid, d.nutritionOff = nil, nil, true;
	end
	if not T.thirstOn and l.thirst then   -- end every sign of thirst, but keep the thirst value: the game goes on from there
		local thirst = player:getStats():get(CharacterStat.THIRST);
		d.dry, d.water = 0, 0;
		RN.applyThirst(player, l, d);
		player:getStats():set(CharacterStat.THIRST, thirst);
		l.thirst = nil;
	end
	RN.moodleTexts(T.nutritionOn, T.thirstOn);
end

function RN.onUpdate(player)
	if not RN.isTracked(player) or player:isDead() then return end
	local d, l, now = RN.get(player), RN.live(player), RN.now();
	l.ticks = l.ticks + 1;
	if l.ticks >= 30 or not l.nutrition then
		l.ticks = 0;
		l.ahead = nil;
		l.body = RN.readBody(player);
		guarded("switching", RN.switchParts, player, l, d, now);
		l.load = player:getInventory():getContentsWeight();
		local s = RN.scores(d, l.body, now);
		l.nutrition, l.protein = s.nutrition, s.protein;
		l.surplus, l.shortage = s.surplus, 1 - s.macros;
		if T.nutritionOn then guarded("healing", RN.applyHealing, player, l) end
		guarded("skill books", RN.rememberBooks, player, l);
	end
	guarded("effects", RN.applyEffects, player, l);
	if T.nutritionOn then guarded("hunger", RN.applyHunger, player, l) end
	if T.thirstOn then guarded("thirst", RN.applyThirst, player, l, d) end
	local hours = now - l.last;
	l.last = now;
	guarded("fullness", RN.applyFullness, player, l, d, (hours > 0 and hours <= 12) and hours or 0);
	if T.nutritionOn then guarded("scurvy", RN.applyScurvy, player, l, d, (hours > 0 and hours <= 12) and hours or 0) end
	if hours <= 0 or hours > 12 then l.calories = nil; return end   -- the clock was changed
	local effort, name = RN.effort(player);
	local slept = l.activity == "sleep";
	l.rate, l.activity = RN.kcalPerHour(l.body, effort, l.load), name;
	if not l.pace or slept ~= (name == "sleep") then l.pace = l.rate end
	l.pace = l.pace + (l.rate - l.pace) * math.min(1, hours / T.forecastPace);
	l.heat = player:getBodyDamage():getThermoregulator():getFluidsMultiplier();   -- how much more a hot body sweats
	local dry = RN.dryness(l.body, d.dry);
	RN.step(d, l.body, hours, l.rate, effort == 0, now, l.heat);
	guarded("dehydration", RN.dehydrate, player, dry, RN.dryness(l.body, d.dry));
	if T.nutritionOn then
		guarded("calories", RN.applyBurn, player, l, d, l.rate * hours, now);
		guarded("training", RN.applyTraining, player, l, d, hours);
	end
end

function RN.playerScores(player)
	return RN.scores(RN.get(player), RN.live(player).body, RN.now());
end

---------------------------------------------------------------- hooks
local function measure(player, thing, share)
	if not RN.isTracked(player) then return nil end
	share = share or 1;
	if instanceof(thing, "Food") then return RN.mealFromFood(thing, share) end
	return nil;
end

local function measureFluid(player, thing, share)
	if not RN.isTracked(player) then return nil end
	local container = instanceof(thing, "FluidContainer") and thing or thing:getFluidContainer();
	return container and RN.mealFromFluid(container, clamp(share or 1, 0, 1));
end

-- Smoking is eating for the game. How many cigarettes this is, nothing for real food.
local function smoked(item, share)
	if not instanceof(item, "Food") or item:getOnEat() ~= "RecipeCodeOnEat.consumeNicotine" then return nil end
	return (T.smokes[item:getType()] or 1) * clamp(share or 1, 0, 1);
end

local function store(player, meal)
	RN.addMeal(RN.get(player), meal, RN.now());
	if T.thirstOn then RN.applyThirst(player, RN.live(player), RN.get(player)) end
end

function RN.install()
	if RN.installed then return end
	RN.installed = true;
	local class = __classmetatables[IsoPlayer.class].__index;
	local eat, drink = class.Eat, class.DrinkFluid;
	class.Eat = function(self, item, ...)
		local meal = guarded("eating", measure, self, item, (...));
		local tracked = RN.isTracked(self);
		local smoke = tracked and guarded("smoking", smoked, item, (...));   -- before, because the item may be gone after
		if tracked then guarded("before a meal", RN.beforeMeal, self) end
		local done = eat(self, item, ...);
		if smoke and done then guarded("smoking", function() RN.smoke(RN.get(self), smoke, RN.now()) end) end
		if tracked then guarded("after a meal", RN.afterMeal, self, done and meal) end
		if meal and done then guarded("eating", store, self, meal) end
		return done;
	end
	class.DrinkFluid = function(self, thing, ...)
		local meal = guarded("drinking", measureFluid, self, thing, (...));
		local tracked = RN.isTracked(self);
		if tracked then guarded("before a meal", RN.beforeMeal, self) end
		local done = drink(self, thing, ...);
		if tracked then guarded("after a meal", RN.afterMeal, self, done and meal) end
		if meal and done then guarded("drinking", store, self, meal) end
		return done;
	end
	if ISDrinkFluidAction then   -- the game refuses every drink when full; water and other drinks that don't feed still go down
		local start = ISDrinkFluidAction.isValidStart;
		ISDrinkFluidAction.isValidStart = function(self)
			if start(self) then return true end
			local fluid = self.fluidContainer;
			return T.nutritionOn and RN.isTracked(self.character) and not fluid:isEmpty() and fluid:getProperties():getHungerChange() == 0;
		end
	end
	Hook.AutoDrink.Add(function(player) guarded("automatic drinking", RN.autoDrink, player) end);
	if ISTakeWaterAction then   -- drinking from a tap, a river...
		local new, use = ISTakeWaterAction.new, ISTakeWaterAction.updateUse;
		ISTakeWaterAction.new = function(self, character, item, ...)
			if item or not T.thirstOn or not RN.isTracked(character) then return new(self, character, item, ...) end
			return RN.asLitres(character, RN.wanted(character, T.tapDrinkTo, 0.25), new, self, character, item, ...);
		end
		ISTakeWaterAction.updateUse = function(self, part)
			if self.item or not self.waterUnit or not T.thirstOn or not RN.isTracked(self.character) then return use(self, part) end
			-- It works out how much is drunk already from how far the thirst value has gone down.
			local drunk = self.realNutritionDrunk or 0;
			RN.asLitres(self.character, self.startThirst - drunk, use, self, part);
			self.realNutritionDrunk = math.max(drunk, self.waterUnit * part);
			RN.applyThirst(self.character, RN.live(self.character), RN.get(self.character));
		end
	end
	if ISInventoryPane and ISInventoryPane.doContextualDblClick then   -- drinking by a double click on a bottle
		local click = ISInventoryPane.doContextualDblClick;
		ISInventoryPane.doContextualDblClick = function(self, ...)
			local player = getSpecificPlayer(self.player);
			if not T.thirstOn or not RN.isTracked(player) then return click(self, ...) end
			return RN.asLitres(player, RN.wanted(player, T.tapDrinkTo, 0.25), click, self, ...);
		end
	end
	-- The three places where the game decides about sleep: the bed menu, lying down, and the vehicle menu.
	if ISWorldObjectContextMenu and ISWorldObjectContextMenu.createMenu then
		local menu, sleep = ISWorldObjectContextMenu.createMenu, ISWorldObjectContextMenu.onSleepWalkToComplete;
		ISWorldObjectContextMenu.createMenu = function(player, ...) return RN.asDrowsy(getSpecificPlayer(player), menu, player, ...) end
		ISWorldObjectContextMenu.onSleepWalkToComplete = function(player, ...) return RN.asDrowsy(getSpecificPlayer(player), sleep, player, ...) end
	end
	if ISVehicleMenu and ISVehicleMenu.showRadialMenu then
		local menu = ISVehicleMenu.showRadialMenu;
		ISVehicleMenu.showRadialMenu = function(player, ...) return RN.asDrowsy(player, menu, player, ...) end
	end
	-- Where Fitness comes from: running and fighting (the game's Lua function), and exercise.
	if addXp then
		local add = addXp;
		addXp = function(player, perk, amount)
			if perk ~= Perks.Fitness or not T.nutritionOn or not RN.isTracked(player) then return add(player, perk, amount) end
			return RN.unblocked(player, THIN, add, player, perk, amount);
		end
	end
	if ISFitnessAction then
		local loop = ISFitnessAction.exeLooped;
		ISFitnessAction.exeLooped = function(self)
			if not T.nutritionOn or not RN.isTracked(self.character) then return loop(self) end
			return RN.unblocked(self.character, THIN, loop, self);
		end
	end
	if ISReadABook then RN.focusAction(ISReadABook, function(self) return RN.teaches(self.item) end) end
	if ISResearchRecipe then RN.focusAction(ISResearchRecipe, function() return true end) end
	for _, logic in ipairs({ HandcraftLogic, BuildLogic }) do RN.craftingText(__classmetatables[logic.class].__index) end
	if xpUpdate and xpUpdate.addXp then
		Events.AddXP.Remove(xpUpdate.addXp);
		Events.AddXP.Add(RN.foragingText(xpUpdate.addXp));
	end
	if ISTakePillAction then
		local complete = ISTakePillAction.complete;
		ISTakePillAction.complete = function(self)
			local vitamins = self.item and self.item:getType() == "PillsVitamins";
			local result = complete(self);
			if vitamins and RN.isTracked(self.character) then
				local d = RN.get(self.character);
				d.vitaminsUntil = RN.now() + T.vitaminHours;
				RN.addVitaminC(d, T.vitaminC.pill, RN.now());
			end
			return result;
		end
	end
end

Events.OnGameStart.Add(RN.install);
Events.OnPlayerUpdate.Add(RN.onUpdate);
if Events.OnMainMenuEnter then Events.OnMainMenuEnter.Add(function() guarded("moodle texts", RN.moodleTexts, false, false) end) end   -- the next save may not have this mod
Events.OnPlayerGetDamage.Add(RN.onDamage);
Events.AddXP.Add(RN.onXp);
if Events.OnFillInventoryObjectContextMenu then
	Events.OnFillInventoryObjectContextMenu.Add(function(n, context) guarded("menu", RN.greyOut, n, context) end);
end
