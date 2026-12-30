-- Fish fillets. The game keeps the calories right, but makes each of the two fillets weigh only 5% of the fish.
-- Here the two weigh what can be eaten of the fish. FISH_SHARES (in RealWeightsNutrition_FishShares.lua) comes from the same table as the calories.
require "RealWeightsNutrition_FishShares";
RealWeightsNutrition = RealWeightsNutrition or {};

local function firstFood(items)
	for i = 0, items:size() - 1 do
		if instanceof(items:get(i), "Food") then return items:get(i); end;
	end;
end

local function fixWeight(item, kg)
	item:setActualWeight(kg);
	item:setWeight(kg);
	item:setCustomWeight(true);
end

function RealWeightsNutrition.onCutFish(craftRecipeData, character)
	RecipeCodeOnCreate.cutFish(craftRecipeData, character);
	local fish, fillets = firstFood(craftRecipeData:getAllConsumedItems()), craftRecipeData:getAllCreatedItems();
	if not fish or fillets:size() == 0 then return; end;
	local share = RealWeightsNutrition.FISH_SHARES[fish:getType()] or RealWeightsNutrition.FISH_SHARES.other;
	for i = 0, fillets:size() - 1 do fixWeight(fillets:get(i), fish:getActualWeight() * share / fillets:size()); end;
end

-- The game halves the weight too, but then goes by the standard fillet again.
function RealWeightsNutrition.onHalveFillet(craftRecipeData, character)
	local fillet, halves = firstFood(craftRecipeData:getAllConsumedItems()), craftRecipeData:getAllCreatedItems();
	if not fillet then return; end;
	for i = 0, halves:size() - 1 do fixWeight(halves:get(i), fillet:getActualWeight() / halves:size()); end;
end

-- A food with its own weight (fillets, caught fish, roe, small game) kept all of it after a part was eaten.
-- Other dishes and foods in a container already weigh what is left of them.
function RealWeightsNutrition.installEating()
	if RealWeightsNutrition.eatingInstalled then return; end;
	RealWeightsNutrition.eatingInstalled = true;
	local class = __classmetatables[IsoPlayer.class].__index;
	local eat = class.Eat;
	class.Eat = function(self, item, ...)
		local own = item and instanceof(item, "Food") and item:isCustomWeight() and not item:haveExtraItems();
		local hunger, kg = own and item:getHungChange() or 0, own and item:getActualWeight() or 0;
		local done = eat(self, item, ...);
		if own and hunger ~= 0 and item:getHungChange() ~= 0 then
			local empty = math.min(kg, RealWeightsNutrition.emptyWeight(item));   -- the bowl or plate stays
			item:setActualWeight(empty + (kg - empty) * math.min(1, item:getHungChange() / hunger));
		end;
		return done;
	end;
end

Events.OnGameStart.Add(RealWeightsNutrition.installEating);
