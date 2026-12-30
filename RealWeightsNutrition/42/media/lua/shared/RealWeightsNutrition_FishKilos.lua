-- The game knows a fish's weight in kilos, but gives the item 2.2 times that (pounds), calories included.
-- Here 1 weight is 1 kg, so the item gets the kilos. Size, name, length and hunger already come from the kilos.
require "Fishing/fishing_properties";
require "Fishing/Fish";
RealWeightsNutrition = RealWeightsNutrition or {};
local POUNDS = 2.2;
local hooks = {};

local function toKilos(item)
	item:setActualWeight(item:getActualWeight() / POUNDS);
	item:setCalories(item:getCalories() / POUNDS);
	item:setCarbohydrates(item:getCarbohydrates() / POUNDS);
	item:setLipids(item:getLipids() / POUNDS);
	item:setProteins(item:getProteins() / POUNDS);
end

-- Replaces owner[name] once, also when the game's own file is loaded again.
local function hook(owner, name, make)
	if owner[name] ~= hooks[name] then hooks[name] = make(owner[name]); owner[name] = hooks[name]; end;
end

-- Fish found in the world. The game leaves the item alone (no weight of its own) on a client or for an unknown fish.
hook(Fishing, "onCreateFish", function(create) return function(item)
	create(item);
	if item and not isClient() and item:isCustomWeight() then toKilos(item); end;
end; end);

-- Fish on the rod.
hook(Fishing.Fish, "createFish", function(create) return function(self, fishConfig)
	local item = create(self, fishConfig);
	if item then toKilos(item); end;
	return item;
end; end);

-- Fish in a baited net: checkTrap makes the ones it weighs in pounds with instanceItem, and only those.
function RealWeightsNutrition.installNet()
	if not fishingNet then return; end;
	hook(fishingNet, "checkTrap", function(check) return function(...)
		local made, make = {}, instanceItem;
		instanceItem = function(...) local item = make(...); table.insert(made, item); return item; end;
		local ok, err = pcall(check, ...);
		instanceItem = make;
		if not ok then error(err); end;
		for _, item in ipairs(made) do toKilos(item); end;
	end; end);
end

-- The game's limit for filleting is 0.6 in pounds; the same fish as before can be cut.
function RealWeightsNutrition.canCutFish(item, character)
	return not instanceof(item, "Food") or item:getActualWeight() > 0.6 / POUNDS;
end

Events.OnGameStart.Add(RealWeightsNutrition.installNet);
Events.OnServerStarted.Add(RealWeightsNutrition.installNet);
