-- Studying a tomato teaches the marinara recipe at Cooking 2, or Cooking 1 with the Inventive trait.
-- The game takes 2 levels off for Inventive, which would open it at Cooking 0, so the level is 3 for those characters (3 - 2 = 1).
RealWeightsNutrition = RealWeightsNutrition or {};

function RealWeightsNutrition.setMarinaraResearch(player)
	local recipe = ScriptManager.instance:getCraftRecipe("RWN_MakeMarinara");
	if recipe and player then
		recipe:setResearchSkillLevel(player:isInventive() and 3 or 2);
	end;
end

local function update(playerNum)
	RealWeightsNutrition.setMarinaraResearch(getSpecificPlayer(playerNum));
end

Events.OnCreatePlayer.Add(update);
Events.OnPreFillInventoryObjectContextMenu.Add(update);   -- again for each right-click, so split-screen players each get their own level
