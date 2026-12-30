-- Dividing a dish: the game's bowls of soup, stew, pasta and rice, its slices of bread, cake, pie and pizza, and its muffins.
-- The recipes are connected at the end of this file. The game copies the whole list of ingredients
-- to every piece and counts the full weight of them all each time, so four bowls weighed almost four pots.
-- Here every piece gets its share of the weight. The list moves to the item's own data (RWN_in, names with ";" between them):
-- the game saves the total weight and would add the list to it again each time a save is loaded.
RealWeightsNutrition = RealWeightsNutrition or {};

local function emptyWeight(item)
	local name = item:getReplaceOnUse() and item:getReplaceOnUseFullType();
	local script = name and ScriptManager.instance:getItem(name);
	return script and script:getActualWeight() or 0;
end
RealWeightsNutrition.emptyWeight = emptyWeight;

local function foodsIn(list)
	local foods = {};
	for i = 0, (list and list:size() or 0) - 1 do
		if instanceof(list:get(i), "Food") then table.insert(foods, list:get(i)); end;
	end;
	return foods;
end

local function ingredients(dish)
	if not dish:haveExtraItems() then return dish:hasModData() and dish:getModData().RWN_in or nil; end;
	local names, list = {}, dish:getExtraItems();
	for i = 0, list:size() - 1 do table.insert(names, tostring(list:get(i))); end;
	return table.concat(names, ";");
end

-- Pasta and rice are drained: the pot weighs 3 kg with its water, a bowl of it doesn't. The names of their bowls:
local DRAINED = { "Rice", "Pasta", "Macaroni", "Fettuccine", "Penne", "Gnocchi", "Ravioli", "Tortellini" };

-- What the whole dish weighs without its pot, and without the cooking water if there is any.
local function foodWeight(dish, pieces)
	local kg = math.max(0, dish:getActualWeight() - emptyWeight(dish));
	local pot = dish:getScriptItem();
	if not dish:haveExtraItems() or dish:getBaseHunger() == 0 or pot:getActualWeight() - emptyWeight(dish) < 2 then return kg; end;
	for _, bowl in ipairs(pieces) do
		local name, script = bowl:getType(), bowl:getScriptItem();
		for _, word in ipairs(DRAINED) do
			if string.find(name, "Bowl") and string.find(name, word) and script:getHungerChange() ~= 0 then
				-- the bowls the plain pot would give, and what was added
				local plain = (script:getActualWeight() - emptyWeight(bowl)) * pot:getHungerChange() / script:getHungerChange();
				return math.min(kg, (plain + dish:getExtraItemsWeight()) * dish:getHungChange() / dish:getBaseHunger());
			end;
		end;
	end;
	return kg;
end

function RealWeightsNutrition.divide(craftRecipeData, character)
	local pieces, dish = foodsIn(craftRecipeData:getAllCreatedItems()), nil;
	for _, item in ipairs(foodsIn(craftRecipeData:getAllConsumedItems())) do
		if item:haveExtraItems() or item:isCustomWeight() then dish = item; end;
	end;
	if not dish or #pieces == 0 then return; end;   -- a dish without ingredients already weighs what is in it
	local names, kg = ingredients(dish), foodWeight(dish, pieces) / #pieces;
	for _, item in ipairs(pieces) do
		if item:getExtraItems() then item:getExtraItems():clear(); end;
		if names then
			item:getModData().RWN_in = names;
			item:getModData().RWN_from = dish:getType();   -- the game has one slice for sweet and meat pies
		end;
		local weight = kg + emptyWeight(item);
		item:setActualWeight(weight);
		item:setWeight(weight);
		item:setCustomWeight(true);
		if isServer() then sendItemStats(item); end;
	end;
end

-- The recipes that also do something of their own first.
function RealWeightsNutrition.divideBowls(craftRecipeData, character)
	RecipeCodeOnCreate.inheritFoodNameBowl(craftRecipeData, character);
	RealWeightsNutrition.divide(craftRecipeData, character);
end

function RealWeightsNutrition.divideCakeOrPie(craftRecipeData, character)
	RecipeCodeOnCreate.inheritFoodDisplayName(craftRecipeData, character);
	RealWeightsNutrition.divide(craftRecipeData, character);
end

function RealWeightsNutrition.divideMuffins(craftRecipeData, character)
	RecipeCodeOnCreate.name_muffins(craftRecipeData, character);
	RealWeightsNutrition.divide(craftRecipeData, character);
end

local GAME_RECIPES = { Make2Bowls = "divideBowls", Make4Bowls = "divideBowls", SliceBread = "divide", SlicePizza = "divide", SliceCakeOrPie = "divideCakeOrPie", Get6Muffins = "divideMuffins" };
for name, code in pairs(GAME_RECIPES) do
	local recipe = ScriptManager.instance:getCraftRecipe(name);
	if recipe then recipe:Load(name, "{ OnCreate = RealWeightsNutrition." .. code .. ", }"); end;
end;
