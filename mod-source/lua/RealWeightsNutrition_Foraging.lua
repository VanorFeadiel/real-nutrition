-- Vanilla foraging shrinks wild food to a random part of the item, as little as 10%. The game works out a
-- food's weight from its hunger value, so a 100 g handful of berries turns into 10 to 15 g.
-- This puts wild food back to full size: hunger, weight, calories, carbohydrates, fat and protein.
require "Foraging/forageSystem";

local function restoreFullSize(_character, _inventory, _itemDef, _items)
	for i = 0, _items:size() - 1 do
		local item = _items:get(i);
		if instanceof(item, "Food") then
			local full = instanceItem(item:getFullType());
			if full then
				item:setBaseHunger(full:getBaseHunger());
				item:setHungChange(full:getHungChange());
				item:setCalories(full:getCalories());
				item:setCarbohydrates(full:getCarbohydrates());
				item:setLipids(full:getLipids());
				item:setProteins(full:getProteins());
			end;
		end;
	end;
	return _items;
end

-- Adds the step right after the vanilla one, for every item that uses it (other mods' items too).
local function patchForageDefs()
	for _, itemDef in pairs(forageSystem.itemDefs) do
		local found, patched = false, false;
		for _, spawnFunc in ipairs(itemDef.spawnFuncs or {}) do
			if spawnFunc == forageSystem.doWildFoodSpawn then found = true; end;
			if spawnFunc == restoreFullSize then patched = true; end;
		end;
		if found and not patched then
			local spawnFuncs = {};
			for _, spawnFunc in ipairs(itemDef.spawnFuncs) do
				table.insert(spawnFuncs, spawnFunc);
				if spawnFunc == forageSystem.doWildFoodSpawn then table.insert(spawnFuncs, restoreFullSize); end;
			end;
			itemDef.spawnFuncs = spawnFuncs;
		end;
	end;
end

Events.onAddForageDefs.Add(patchForageDefs);
