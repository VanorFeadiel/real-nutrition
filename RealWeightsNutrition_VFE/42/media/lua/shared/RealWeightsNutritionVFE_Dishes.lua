-- Dividing the dishes of Vanilla Foods Expanded into plates, bowls and slices. The main mod does the same for the game's own dishes.
-- The game copies the whole list of ingredients to every piece and counts the full weight of them all each time, so four bowls weighed almost four pots.
-- Here every piece gets its share of the weight. The list moves to the item's own data (RWN_in, names with ";" between them), where Real Nutrition finds it.
RealWeightsNutritionVFE = RealWeightsNutritionVFE or {};

local MORE_CAN_BE_ADDED = { ["VFX.EvolvedBowlGrits"] = true };   -- the game counts the ingredients of this bowl by its list

local function emptyWeight(item)
	local name = item:getReplaceOnUse() and item:getReplaceOnUseFullType();
	local script = name and ScriptManager.instance:getItem(name);
	return script and script:getActualWeight() or 0;
end
RealWeightsNutritionVFE.emptyWeight = emptyWeight;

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

function RealWeightsNutritionVFE.divide(craftRecipeData, character)
	local pieces, dish = foodsIn(craftRecipeData:getAllCreatedItems()), nil;
	for _, item in ipairs(foodsIn(craftRecipeData:getAllConsumedItems())) do
		if item:haveExtraItems() or item:isCustomWeight() then dish = item; end;
	end;
	if not dish or #pieces == 0 then return; end;   -- a dish without ingredients already weighs what is in it
	local names, kg = ingredients(dish), foodWeight(dish, pieces) / #pieces;
	for _, item in ipairs(pieces) do
		if not MORE_CAN_BE_ADDED[item:getFullType()] then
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
	end;
end

-- Food taken out of its pan or jar as other items: together they weigh what it weighed there.
function RealWeightsNutritionVFE.sameWeight(craftRecipeData, character)
	local pieces, dish = foodsIn(craftRecipeData:getAllCreatedItems()), foodsIn(craftRecipeData:getAllConsumedItems())[1];
	if not dish or #pieces == 0 then return; end;
	local kg = math.max(0, dish:getActualWeight() - emptyWeight(dish)) / #pieces;
	for _, item in ipairs(pieces) do
		local weight = kg + emptyWeight(item);
		item:setActualWeight(weight);
		item:setWeight(weight);
		item:setCustomWeight(true);
		if isServer() then sendItemStats(item); end;
	end;
end

-- Functions of Vanilla Foods Expanded, looked up when they are needed: an update of that mod may rename them.
-- Returns false when the function isn't there; the log says so once.
local told = {};
function RealWeightsNutritionVFE.callTheirs(name, craftRecipeData, character)
	local theirs = VFX and VFX[name];
	if theirs then theirs(craftRecipeData, character); return true; end;
	if not told[name] then
		told[name] = true;
		print("[RealWeightsNutritionVFE] Vanilla Foods Expanded has no " .. name .. " any more: using our own values");
	end;
	if VFX and VFX.ReturnReplaceOnUse and string.find(name, "ReturnReplaceOnUse") then VFX.ReturnReplaceOnUse(craftRecipeData, character); end;   -- the empty jar or pan
	return false;
end

-- What that function does for one dish: every piece gets an equal share of its nutrition, and of its hunger if asked.
local function share(craftRecipeData, hungerToo)
	local pieces, foods = foodsIn(craftRecipeData:getAllCreatedItems()), foodsIn(craftRecipeData:getAllConsumedItems());
	local dish = foods[1];
	for _, item in ipairs(foods) do
		if item:haveExtraItems() or item:isCustomWeight() then dish = item; end;
	end;
	if not dish or #pieces == 0 then return; end;
	for _, item in ipairs(pieces) do
		item:setCalories(dish:getCalories() / #pieces);
		item:setCarbohydrates(dish:getCarbohydrates() / #pieces);
		item:setLipids(dish:getLipids() / #pieces);
		item:setProteins(dish:getProteins() / #pieces);
		if hungerToo then
			item:setBaseHunger(dish:getBaseHunger() / #pieces);
			item:setHungChange(dish:getHungChange() / #pieces);
		end;
		if isServer() then sendItemStats(item); end;
	end;
end

-- Cranberry sauce is cut from a jar or from a smaller can.
function RealWeightsNutritionVFE.sliceSauce(craftRecipeData, character)
	if not RealWeightsNutritionVFE.callTheirs("TransferNutritionReturnReplaceOnUse", craftRecipeData, character) then share(craftRecipeData); end;
	RealWeightsNutritionVFE.sameWeight(craftRecipeData, character);
end

-- The recipes that also do something of their own first.
function RealWeightsNutritionVFE.divideBowls(craftRecipeData, character)
	RecipeCodeOnCreate.inheritFoodNameBowl(craftRecipeData, character);
	RealWeightsNutritionVFE.divide(craftRecipeData, character);
end

function RealWeightsNutritionVFE.divideNutrition(craftRecipeData, character)
	if not RealWeightsNutritionVFE.callTheirs("TransferHungerNutrition", craftRecipeData, character) then share(craftRecipeData, true); end;
	RealWeightsNutritionVFE.divide(craftRecipeData, character);
end

-- Vanilla Foods Expanded swaps its home-made bagels, doughnuts, fried fish and so on for the game's own item once they are cooked.
-- It copies the nutrition but not the weight, so a doughnut made with 0.27 kg of flour would weigh 50 g.
-- Here the new item also gets the weight of the one it replaces. Does nothing when that mod is off.

function RealWeightsNutritionVFE.installCooked()
	if RealWeightsNutritionVFE.cookedInstalled or not VFX or not VFX.ReplaceOnCookedTrackingManager or not VFX.CookedNutritionReplaceItems then return; end;
	RealWeightsNutritionVFE.cookedInstalled = true;
	local rawOf = {};
	for raw, cooked in pairs(VFX.CookedNutritionReplaceItems) do
		if string.sub(cooked, 1, 5) == "Base." then rawOf[cooked] = raw; end;   -- its own pots already have the right weight
	end;
	local manage = VFX.ReplaceOnCookedTrackingManager;
	local function manageWithWeight()
		local make = instanceItem;
		instanceItem = function(name, ...)
			local item = make(name, ...);
			local raw = item and rawOf[name] and ScriptManager.instance:getItem(rawOf[name]);
			if raw then
				local kg = raw:getActualWeight();
				item:setActualWeight(kg);
				item:setWeight(kg);
				item:setCustomWeight(true);
			end;
			return item;
		end;
		local ok, err = pcall(manage);
		instanceItem = make;
		if not ok then error(err); end;
	end;
	VFX.ReplaceOnCookedTrackingManager = manageWithWeight;
	if VFX.CookedNutritionManagerRunning then   -- already watching food from the save
		Events.EveryOneMinute.Remove(manage);
		Events.EveryOneMinute.Add(manageWithWeight);
	end;
end

Events.OnGameStart.Add(RealWeightsNutritionVFE.installCooked);
Events.OnServerStarted.Add(RealWeightsNutritionVFE.installCooked);
