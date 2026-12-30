-- Cutting a whole chicken or turkey. The game rescales the pieces by hunger values, which loses 21 to 25% of the calories.
-- Here the pieces together hold exactly what the bird held. The fat and protein that the pieces are short of (skin, trimmings)
-- are shared out in proportion, and the calories follow from them. Hunger stays as the game works it out.
RealWeightsNutrition = RealWeightsNutrition or {};

local ENERGY = { Carbohydrates = 4, Lipids = 9, Proteins = 4 };   -- kcal per gram

local function foods(items)
	local found = {};
	for i = 0, items:size() - 1 do
		if instanceof(items:get(i), "Food") then table.insert(found, items:get(i)); end;
	end;
	return found;
end

function RealWeightsNutrition.shareOut(whole, pieces)
	local calories = {};
	for i, piece in ipairs(pieces) do calories[i] = piece:getCalories(); end;
	for key, energy in pairs(ENERGY) do
		local total, sum = whole["get" .. key](whole), 0;
		for _, piece in ipairs(pieces) do sum = sum + piece["get" .. key](piece); end;
		for i, piece in ipairs(pieces) do
			local before = piece["get" .. key](piece);
			local after = sum > 0 and before * total / sum or total / #pieces;
			piece["set" .. key](piece, after);
			calories[i] = calories[i] + (after - before) * energy;
		end;
	end;
	local sum = 0;
	for _, x in ipairs(calories) do sum = sum + x; end;
	for i, piece in ipairs(pieces) do piece:setCalories(sum > 0 and calories[i] * whole:getCalories() / sum or whole:getCalories() / #pieces); end;
end

function RealWeightsNutrition.onCutPoultry(craftRecipeData, character)
	RecipeCodeOnCreate.cutChicken(craftRecipeData, character);
	local whole, pieces = foods(craftRecipeData:getAllConsumedItems())[1], foods(craftRecipeData:getAllCreatedItems());
	if not whole or #pieces == 0 then return; end;
	RealWeightsNutrition.shareOut(whole, pieces);
	-- The game also fixes the weight of each piece at 90%, and it would stay the same after eating half of it.
	-- Without that, a piece weighs what its item says, times the share of it that is left.
	for _, piece in ipairs(pieces) do piece:setCustomWeight(false); end;
end
