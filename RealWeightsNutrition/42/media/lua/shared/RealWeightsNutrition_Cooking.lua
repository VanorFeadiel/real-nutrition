-- Adding food to a dish (soup, stew, stir-fry, salad, sandwich, pie...). Vanilla multiplies the calories,
-- carbohydrates, fat and protein by up to 1.67 with Cooking skill, and drops leftovers too small to keep.
-- Here the dish gains exactly what the ingredient loses. Hunger and the other skill bonuses stay as they are.
-- An ingredient with its own weight (fillets, butchered meat) also loses the weight of the part that was used.
require "TimedActions/ISAddItemInRecipe";

local KEYS = { "Calories", "Carbohydrates", "Lipids", "Proteins" };

local function read(item)
	local isFood = item and instanceof(item, "Food");
	local values = {};
	for i, key in ipairs(KEYS) do values[i] = isFood and item["get" .. key](item) or 0; end;
	return values;
end

local vanillaComplete = ISAddItemInRecipe.complete;

function ISAddItemInRecipe:complete()
	local ingredient = self.usedItem;
	local dishBefore, ingredientBefore = read(self.baseItem), read(ingredient);
	local own = ingredient and instanceof(ingredient, "Food") and ingredient:isCustomWeight() and not ingredient:haveExtraItems();
	local hunger, kg = own and ingredient:getHungChange() or 0, own and ingredient:getActualWeight() or 0;
	local result = vanillaComplete(self);
	local dish = self.baseItem;
	if dish and instanceof(dish, "Food") and ingredient and instanceof(ingredient, "Food") then
		local usedUp = ingredient:getContainer() == nil;
		local ingredientAfter = read(ingredient);
		for i, key in ipairs(KEYS) do
			local left = usedUp and 0 or ingredientAfter[i];
			dish["set" .. key](dish, dishBefore[i] + ingredientBefore[i] - left);
		end;
		if own and not usedUp and hunger ~= 0 and ingredient:getHungChange() ~= 0 then
			local empty = math.min(kg, RealWeightsNutrition.emptyWeight(ingredient));
			ingredient:setActualWeight(empty + (kg - empty) * math.min(1, ingredient:getHungChange() / hunger));
			if isServer() then sendItemStats(ingredient); end;
		end;
		if isServer() then sendItemStats(dish); end;
	end;
	return result;
end
