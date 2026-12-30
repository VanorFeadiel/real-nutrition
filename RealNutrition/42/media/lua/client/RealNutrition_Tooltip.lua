-- Food tooltips: the game's hunger and thirst numbers mean nothing with this mod, so they make way for how much a food fills the stomach, its water, its vitamin C and its food groups.
require "RealNutrition_Core"
local RN = RealNutrition;
local Tips = {};
RN.Tips = Tips;

local GROUPS = { { "V", "IGUI_RN_GroupV" }, { "F", "IGUI_RN_GroupF" }, { "S", "IGUI_RN_GroupS" }, { "P", "IGUI_RN_GroupP" }, { "D", "IGUI_RN_GroupD" }, { "H", "IGUI_RN_GroupH" }, { "J", "IGUI_RN_Junk" } };
local LEAST = 0.15;   -- a dish shows the groups that make up at least this share of it

-- Share of the stomach that this share of the food fills, its groups in words, its water in litres and its vitamin C in mg. Nothing for what isn't a meal, such as cigarettes.
-- With nutrition or thirst switched off its values are nothing too, and the game's own number stays.
function Tips.read(player, food, share)
	player = player or getSpecificPlayer(0);
	if not RN.isTracked(player) or not instanceof(food, "Food") then return nil end
	local meal = RN.mealFromFood(food, share or 1);
	if not meal then return nil end
	local names = {};
	for _, g in ipairs(GROUPS) do
		if (meal.mix[g[1]] or 0) >= LEAST then table.insert(names, getText(g[2])) end
	end
	local groups = #names > 0 and table.concat(names, ", ") or nil;
	if meal.spoiled then groups = getText("IGUI_RN_NoGroup") end
	local water = RN.T.thirstOn and meal.water or nil;
	if not RN.T.nutritionOn then return nil, nil, water end
	return meal.kg / RN.live(player).body.capacity, groups, water, meal.vitaminC;
end

-- Nothing below half a milligram.
function Tips.milligrams(mg)
	if (mg or 0) >= 0.5 then return string.format("%d mg", math.floor(mg + 0.5)) end
end

function Tips.percent(fill)
	if fill > 0 and fill < 0.01 then return "< 1%" end
	return string.format("%d%%", math.floor(fill * 100 + 0.5));
end

-- One failure must not leave the player without tooltips.
local reported = false;
local function safely(f, ...)
	local ok, a, b, c, d = pcall(f, ...);
	if ok then return a, b, c, d end
	if not reported then reported = true; print("[RealNutrition] tooltip: " .. tostring(a)) end
end

-- The item tooltip. The game has a tag for foods whose hunger isn't shown: put it on for as long as the tooltip is drawn.
function Tips.addRows(tooltip, fill, groups, water, vitaminC)
	local side = getTextManager():MeasureStringX(tooltip:getFont(), "0");
	local below = math.floor(side / 2);   -- the game's own margins
	local layout = tooltip:beginLayout();
	layout:setMinLabelWidth(80);
	local row;
	if fill then
		row = layout:addItem();
		row:setLabel(getText("IGUI_RN_Fills") .. ":", 1, 1, 0.8, 1);
		row:setValue(Tips.percent(fill), 1, 1, 1, 1);
	end
	if water then
		row = layout:addItem();
		row:setLabel(getText("IGUI_RN_Water") .. ":", 1, 1, 0.8, 1);
		row:setValue(string.format("%.2f L", water), 1, 1, 1, 1);
	end
	if Tips.milligrams(vitaminC) then
		row = layout:addItem();
		row:setLabel(getText("IGUI_RN_VitaminC") .. ":", 1, 1, 0.8, 1);
		row:setValue(Tips.milligrams(vitaminC), 1, 1, 1, 1);
	end
	if groups then
		row = layout:addItem();
		row:setLabel(getText("IGUI_RN_GroupsShort") .. ":", 1, 1, 0.8, 1);
		row:setValue(groups, 1, 1, 1, 1);
	end
	local bottom = layout:render(side, tooltip:getHeight() - below, tooltip);
	tooltip:setHeight(bottom + below);
	tooltip:endLayout(layout);
end

local function wrapTooltip()
	local class = __classmetatables[Food.class].__index;
	local draw = class.DoTooltip;
	class.DoTooltip = function(self, tooltip, layout)
		if layout then return draw(self, tooltip, layout) end
		local fill, groups, water, vitaminC = safely(Tips.read, tooltip:getCharacter(), self);
		local tags = (fill or water) and self:getTags();
		if not tags or tags:contains(ItemTag.HIDE_HUNGER_CHANGE) then return draw(self, tooltip) end   -- the game hides it itself, for sealed jars
		local thirst = self:getThirstChangeUnmodified();   -- at 0 it isn't shown
		if fill then tags:add(ItemTag.HIDE_HUNGER_CHANGE) end
		if water then self:setThirstChange(0) end
		local ok, err = pcall(draw, self, tooltip);
		if fill then tags:remove(ItemTag.HIDE_HUNGER_CHANGE) end
		if water then self:setThirstChange(thirst) end
		if not ok then error(err) end
		safely(Tips.addRows, tooltip, fill, groups, water, vitaminC);
	end
end

-- The tooltip of Eat all, half, a quarter.
function Tips.changeEatText(text, food, percent)
	local fill, _, water, vitaminC = Tips.read(nil, food, percent);
	if not fill and not water then return text end
	if string.find(text, getText("IGUI_RN_Water") .. ": <SETX:", 1, true) then return text end   -- done already
	local before, after = string.find(text, " <RGB:1,1,1> " .. getText("Tooltip_food_Thirst") .. ": <SETX:", 1, true);
	if before and water then
		local _, stop = string.find(text, " <LINE> ", after, true);
		if stop then text = string.sub(text, 1, before - 1) .. string.sub(text, stop + 1) end
	end
	local label = getText("Tooltip_food_Hunger") .. ": <SETX:";
	local from = string.find(text, label, 1, true);
	if not from then return text end
	local last = string.find(text, " <LINE> ", from, true);
	local setx = tonumber(string.match(text, "^(%d+)", from + #label));
	if not last or not setx then return text end
	local name, wet, column = getText("IGUI_RN_Fills"), getText("IGUI_RN_Water"), ": <SETX:" .. string.format("%d", setx) .. "> <RGB:1,1,1> +";
	local mg, extra = Tips.milligrams(vitaminC), "";
	if mg then extra = " <LINE>  <RGB:1,1,1> " .. getText("IGUI_RN_VitaminC") .. column .. mg end
	if water then extra = " <LINE>  <RGB:1,1,1> " .. wet .. column .. string.format("%.2f L", water) .. extra end
	local first = fill and name .. column .. Tips.percent(fill) or string.sub(text, from, last - 1);   -- the game's hunger, if that counts
	text = string.sub(text, 1, from - 1) .. first .. extra .. string.sub(text, last);
	local font = ISToolTip.GetFont();
	local need = math.max(getTextManager():MeasureStringX(font, name), getTextManager():MeasureStringX(font, wet), mg and getTextManager():MeasureStringX(font, getText("IGUI_RN_VitaminC")) or 0) + 10;
	if need > setx then text = string.gsub(text, "<SETX:%d+>", string.format("<SETX:%d>", need)) end
	return text;
end

local function wrapEatOptions()
	local add = ISInventoryPaneContextMenu.addEatTooltip;
	ISInventoryPaneContextMenu.addEatTooltip = function(option, items, percent)
		add(option, items, percent);
		local tip = option and option.toolTip;
		if tip and tip.description then tip.description = safely(Tips.changeEatText, tip.description, items[1], percent) or tip.description end
	end
end

-- The small bar in the opened rows of the inventory list.
local function wrapInventoryBar()
	local details, bar = ISInventoryPane.drawItemDetails, ISInventoryPane.drawTextAndProgressBar;
	ISInventoryPane.drawItemDetails = function(self, item, ...)
		self.realNutritionFill = item and safely(Tips.read, getSpecificPlayer(self.player), item) or nil;
		details(self, item, ...);
		self.realNutritionFill = nil;
	end
	ISInventoryPane.drawTextAndProgressBar = function(self, text, fraction, ...)
		if self.realNutritionFill and text == getText("IGUI_invpanel_Nutrition") .. ":" then
			text, fraction = getText("IGUI_RN_Fills") .. ":", math.min(1, self.realNutritionFill);
		end
		return bar(self, text, fraction, ...);
	end
end

function Tips.install()
	if Tips.installed then return end
	Tips.installed = true;
	safely(wrapTooltip);
	safely(wrapEatOptions);
	safely(wrapInventoryBar);
end

Events.OnGameStart.Add(Tips.install);
