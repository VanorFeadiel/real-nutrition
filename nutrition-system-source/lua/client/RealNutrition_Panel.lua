-- The Real Nutrition panel: a small movable set of bars. Layout and handling follow the idea of the Simple Status mod; the code is our own.
require "ISUI/ISPanel"
require "RealNutrition_Core"
local RN = RealNutrition;

local options = {};
if PZAPI and PZAPI.ModOptions then
	local page = PZAPI.ModOptions:create("RealNutrition", "Real Nutrition");
	options.toggle = page:addKeyBind("toggle", getText("IGUI_RN_KeyToggle"), Keyboard.KEY_F7, nil);
	options.focusIcon = page:addTickBox("focusIcon", getText("IGUI_RN_FocusIcon"), true, getText("IGUI_RN_FocusIconTip"));
	options.frame = page:addTickBox("frame", getText("IGUI_RN_Frame"), true, getText("IGUI_RN_FrameTip"));
	options.clear = page:addSlider("transparency", getText("IGUI_RN_Transparency"), 0, 100, 5, 50);   -- the game shows no help text for a slider
	RN.options = options;   -- RealNutrition_Moodles.lua reads the second one
end

local ACTIVITY = { sleep = "IGUI_RN_Sleep", sit = "IGUI_RN_Sit", stand = "IGUI_RN_Stand", walk = "IGUI_RN_Walk", run = "IGUI_RN_Run", sprint = "IGUI_RN_Sprint", melee = "IGUI_RN_Melee", climb = "IGUI_RN_Climb", work = "IGUI_RN_Work" };
local GROUP = { V = "IGUI_RN_GroupV", F = "IGUI_RN_GroupF", S = "IGUI_RN_GroupS", P = "IGUI_RN_GroupP", H = "IGUI_RN_GroupH", D = "IGUI_RN_GroupD" };
local GROUP_TIP = { P = "IGUI_RN_GroupPTip", H = "IGUI_RN_GroupHTip" };
local pct = function(x) return string.format("%d%%", math.floor(x * 100 + 0.5)) end
local int = function(x) return string.format("%d", math.floor(x + 0.5)) end
local time = function(h) return h < 1 and int(h * 60) .. " min" or h < 9.95 and string.format("%.1f h", h) or int(h) .. " h" end

-- Help texts with numbers or parts that follow the sandbox options.
local number = function(x) return math.abs(x - math.floor(x + 0.5)) < 0.05 and int(x) or string.format("%.1f", x) end
local function skillTip(key)
	return function()
		local parts = {};
		if RN.T.fadeOne > 0 then table.insert(parts, getText(key, int(RN.T.trainingDays))) end
		if RN.T.recovery > 1 then table.insert(parts, getText("IGUI_RN_RecoveryTip", int(RN.T.recovery))) end
		if RN.T.weightLimit then table.insert(parts, getText("IGUI_RN_WeightLimitTip")) end
		return #parts > 0 and table.concat(parts, " ") or getText("IGUI_RN_OffTip");
	end
end
local function vitaminTip()
	local v = RN.T.vitaminC;
	if v.daily == 0 then return getText("IGUI_RN_OffTip") end
	local full = v.daily * v.full / v.taken;
	-- Two texts: the game can't fill in numbers in a text that also has a plain percent sign.
	return getText("IGUI_RN_VitaminCTip", number(v.daily * 100) .. "%", int(full), int(full * RN.T.scurvy[2])) .. " " .. getText("IGUI_RN_VitaminCTip2");
end

-- Strength or Fitness: the level, and what is happening to it.
local function skill(key)
	return function(s, l)
		local t = RN.trainingState(l.player, key, s.nutrition, s.protein);
		local text, good = int(t.level), 1;
		if t.best > t.level then text = text .. "  (" .. getText("IGUI_RN_Best", int(t.best)) .. ")" end
		if t.nextWeight then text, good = text .. "   " .. getText("IGUI_RN_Limit", int(t.ceiling), int(t.nextWeight)), 0.5 end
		if t.rate > 0 then
			local why = (t.underfed and t.untrained) and "IGUI_RN_UnderfedUntrained" or t.underfed and "IGUI_RN_Underfed" or "IGUI_RN_Untrained";
			text, good = text .. string.format("   -%.1f%%%s, ", t.rate * 100, getText("IGUI_RN_PerDay")) .. getText(why), 0.1;
			if t.lost then text = text .. ": " .. getText("IGUI_RN_LevelIn", int(t.level - 1), string.format(t.lost < 10 and "%.1f" or "%.0f", t.lost)) end
		elseif t.recovering and RN.T.recovery > 1 then text = text .. "   " .. getText("IGUI_RN_Recovering", int(RN.T.recovery))
		elseif t.level > 0 and RN.T.fadeOne > 0 then text = text .. "   " .. getText("IGUI_RN_FadesIn", string.format("%.1f", t.days)) end
		return t.part, text, good;
	end
end

-- key, title, help text (or a function that gives it), then a function giving: bar length 0-1, text, goodness 0-1 for the color (nil = blue)
local ROWS = {
	{ "fullness", "IGUI_RN_Fullness", "IGUI_RN_FullnessTip", function(s, l)
		local drink = s.drink >= 0.005 and ", " .. getText("IGUI_RN_Drinks", pct(s.drink)) or "";
		return s.fullness, string.format("%s  (%.2f / %.2f kg", pct(s.fullness), s.food, l.body.capacity) .. drink .. ")", s.fullness * 2 end },
	{ "water", "IGUI_RN_Hydration", "IGUI_RN_HydrationTip", function(s, l)
		local dry = RN.dryness(l.body, s.dry);
		local text = s.dry < 0.05 and "100%" or string.format("-%.1f L", s.dry);
		if math.abs(s.water) >= 0.05 then text = text .. string.format("  (%s%.1f L)", s.water > 0 and "+" or "-", math.abs(s.water)) end
		return 1 - dry / RN.T.dryDeath, text .. string.format("   %.2f L/h", RN.waterPerHour(l.body, l.rate, l.heat)), 1 - dry / RN.T.dryLevels[3] end },
	{ "nutrition", "IGUI_RN_Nutrition", "IGUI_RN_NutritionTip", function(s)
		return s.nutrition, int(s.nutrition * 100) .. " / 100" .. (s.needsProduce and "  " .. getText("IGUI_RN_NeedsProduce") or ""), s.nutrition end },
	{ "effects", "IGUI_RN_Effects", "IGUI_RN_EffectsTip", function(s, l)
		local e, strength, fitness = RN.effects(s.nutrition, l.thirst, l.scurvy), RN.experience(s.nutrition, s.protein);
		local text = RN.T.nutritionOn and string.format("%s x%.2f / x%.2f", getText("IGUI_RN_EffectsXp"), strength, fitness) or "";
		if e.strength > 0 then text = string.format("+%s / +%s / -%s   ", pct(e.tiredness - 1), pct(e.loss - 1), pct(1 - e.gain)) .. text end
		local _, healing = RN.healing(s.nutrition, l.scurvy);
		if text == "" then text = "-" end
		if RN.T.nutritionOn and healing ~= 1 then text = text .. string.format("   %s x%.2f", getText("IGUI_RN_Healing"), healing) end
		return e.strength, text, e.strength > 0 and 0.5 - e.strength * 0.5 or 1 end },
	{ "focus", "IGUI_RN_Focus", function() return getText(RN.T.focusShare > 0 and "IGUI_RN_FocusTip" or "IGUI_RN_OffTip") end, function(s, l)
		local focus = RN.focus(l.player);
		return focus.value / 100, int(focus.value) .. " / 100" .. (#focus.causes > 0 and "   " .. RN.focusCauses(focus) or ""), focus.value / 100 end },
	{ "ahead", "IGUI_RN_Ahead", "IGUI_RN_AheadTip", function(s, l)
		local ahead, texts = RN.ahead(l.player), {};
		for _, a in ipairs(ahead) do table.insert(texts, getText(a.key) .. " " .. time(a.hours)) end
		if #ahead == 0 then return 1, "> " .. RN.T.forecastHours .. " h", 1 end
		return ahead[1].hours / 24, table.concat(texts, "   "), ahead[1].hours / 12 end },
	{ "strength", "IGUI_perks_Strength", skillTip("IGUI_RN_StrengthTip"), skill("S") },
	{ "fitness", "IGUI_perks_Fitness", skillTip("IGUI_RN_FitnessTip"), skill("F") },
	{ "energy", "IGUI_RN_Energy", "IGUI_RN_EnergyTip", function(s) return s.energy, pct(s.energyRatio), s.energy end },
	{ "protein", "IGUI_RN_Protein", "IGUI_RN_ProteinTip", function(s) return s.protein, string.format("%s  (%s / %s g)", pct(s.protein), int(s.proteinToday), int(s.proteinNeed)), s.protein end },
	{ "macros", "IGUI_RN_Macros", "IGUI_RN_MacrosTip", function(s) return s.macros, pct(s.macros), s.macros end },
	{ "quality", "IGUI_RN_Quality", "IGUI_RN_QualityTip", function(s)
		local text = pct(s.quality);
		if s.vitaminHours > 0 then text = text .. "  +" .. getText("IGUI_RN_Vitamins") .. " " .. int(s.vitaminHours) .. " h" end
		return s.quality, text, s.quality end },
	{ "vitaminC", "IGUI_RN_VitaminC", vitaminTip, function(s, l)
		local level, text = l.scurvy or 0, nil;
		if not s.scurvyDays then return s.vitaminC, pct(s.vitaminC), 1 end
		if level < 2 then text = getText("IGUI_RN_ScurvyIn", int(s.scurvyDays))
		elseif level == 2 then text = getText("IGUI_RN_ScurvyNow")
		elseif level == 3 then text = getText("IGUI_RN_ScurvyOpen")
		else text = getText("IGUI_RN_ScurvyDying", string.format("%.1f", l.player:getBodyDamage():getOverallBodyHealth() * RN.T.scurvyDays / 100)) end
		return s.vitaminC, pct(s.vitaminC) .. "   " .. text, s.vitaminC / RN.T.scurvy[1] / 2 end },
	{ "junk", "IGUI_RN_Junk", "IGUI_RN_JunkTip", function(s) return s.junk, pct(s.junk), 1 - s.junk * 2 end },
	{ "burn", "IGUI_RN_Burn", "IGUI_RN_BurnTip", function(s, l) return l.rate / 1200, getText(ACTIVITY[l.activity]) .. "  " .. int(l.rate) .. " kcal/h" end },
	{ "load", "IGUI_RN_Load", "IGUI_RN_LoadTip", function(s, l) return l.load / 50, string.format("%.1f kg", l.load) end },
	{ "today", "IGUI_RN_Today", function() return getText("IGUI_RN_TodayTip", int(RN.T.kcalPerKg)) end, function(s) return s.burnedToday > 0 and s.eatenToday / s.burnedToday or 0, int(s.eatenToday) .. " / " .. int(s.burnedToday) .. " kcal" end },
};
for _, g in ipairs(RN.GROUPS) do
	table.insert(ROWS, { "group" .. g, GROUP[g], GROUP_TIP[g] or "IGUI_RN_GroupTip", function(s)
		local part = s.group[g] / RN.T.target[g];
		return part, int(s.group[g]) .. " / " .. RN.T.target[g] .. " g", part end });
end

-- Which part of the mod a row belongs to; the others belong to nutrition. Rows of a part that is switched off are gone.
local PART = { water = "thirst", focus = "focus", effects = "both", ahead = "both" };
local function available(key)
	local T, part = RN.T, PART[key];
	if part == "thirst" then return T.thirstOn elseif part == "focus" then return T.focusOn end
	return T.nutritionOn or (part == "both" and T.thirstOn);
end
local function nothingOn() return not (RN.T.nutritionOn or RN.T.thirstOn or RN.T.focusOn) end

local FONTS = { Small = UIFont.Small, Medium = UIFont.Medium, Large = UIFont.Large };
local FONT_NAMES = { { "Small", "IGUI_RN_Small" }, { "Medium", "IGUI_RN_Medium" }, { "Large", "IGUI_RN_Large" } };
local width = function(font, text) return getTextManager():MeasureStringX(font, text) end

local function color(good)
	if not good then return 0.25, 0.50, 0.85 end
	good = RN.clamp(good, 0, 1);
	if good < 0.5 then return 0.80, 0.20 + good * 1.0, 0.15 end          -- red to amber
	return 0.80 - (good - 0.5) * 1.2, 0.70, 0.15 + (good - 0.5) * 0.3;   -- amber to green
end

RealNutritionPanel = ISPanel:derive("RealNutritionPanel");
local Panel = RealNutritionPanel;
local panels = {};

function Panel:new(player, config)
	local o = ISPanel.new(self, config.x, config.y, 100, 20);
	o.player = player;
	o.config = config;
	o.moveWithMouse = not config.locked;
	o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.45 };
	o.borderColor = { r = 0, g = 0, b = 0, a = 0.6 };
	o.rows = {};
	o.frames = 0;
	return o;
end

function Panel:refresh()
	local s, l = RN.playerScores(self.player), RN.live(self.player);
	local font = FONTS[self.config.font] or UIFont.Small;
	local titles, values = 0, 0;
	self.rows = {};
	for _, r in ipairs(ROWS) do
		if available(r[1]) and not self.config.hidden[r[1]] then
			local part, text, good = r[4](s, l);
			local r1, g1, b1 = color(good);
			local title = getText(r[2]);
			table.insert(self.rows, { title = title, text = text, part = RN.clamp(part, 0, 1), r = r1, g = g1, b = b1, tip = r[3] });
			titles = math.max(titles, width(font, title));
			values = math.max(values, width(font, text));
		end
	end
	self.font = font;
	self.rowHeight = getTextManager():getFontHeight(font) + 2;
	self.off = nothingOn();
	if self.off then self.wide = 0; self:setWidth(1); self:setHeight(1); return end   -- stays there unseen, to come back when a part is switched on
	-- Fewer rows after a part was switched off: the width starts over.
	local parts = tostring(RN.T.nutritionOn) .. tostring(RN.T.thirstOn) .. tostring(RN.T.focusOn);
	if parts ~= self.parts then self.parts, self.wide = parts, 0 end
	-- Only grows between two menu changes, so the panel doesn't wobble while the numbers change.
	self.wide = math.max(self.wide or 0, titles + values + 30);
	self:setWidth(self.wide + 6);
	self:setHeight(math.max(1, #self.rows) * (self.rowHeight + 2) + 4);
end

function Panel:label(text, x, y)
	self:drawText(text, x + 1, y + 1, 0, 0, 0, 0.8, self.font);
	self:drawText(text, x, y, 1, 1, 1, 1, self.font);
end

-- The transparency slider: at 50 everything is as designed, at 0 solid, at 100 only the text is left.
local function see(alpha)
	local clear = RN.clamp(options.clear and options.clear:getValue() or 50, 0, 100) / 50;
	if clear <= 1 then return 1 - (1 - alpha) * clear end
	return alpha * (2 - clear);
end

function Panel:prerender()
	if self.frames % 15 == 0 then self:refresh() end
	self.frames = self.frames + 1;
	if self.off then return end
	local framed = not options.frame or options.frame:getValue();
	local edge = framed and 0 or 0.4;   -- without the frame: one thin grey line
	self.backgroundColor.a = see(0.45);
	self.borderColor.r, self.borderColor.g, self.borderColor.b, self.borderColor.a = edge, edge, edge, see(framed and 0.9 or 0.6);
	ISPanel.prerender(self);
	if framed then self:drawRectBorder(1, 1, self.width - 2, self.height - 2, see(0.85), 0.72, 0.70, 0.64) end
	if self.openMenu then self.openMenu = false; self:showMenu() end
	local h = self.rowHeight;
	for i, r in ipairs(self.rows) do
		local y = 3 + (i - 1) * (h + 2);
		self:drawRect(3, y, self.wide, h, see(0.35), 0.15, 0.15, 0.15);
		self:drawRect(3, y, math.floor(self.wide * r.part + 0.5), h, see(0.65), r.r, r.g, r.b);
		if framed then self:drawRectBorder(3, y, self.wide, h, see(0.75), 0, 0, 0) end
		self:label(r.title, 8, y + 1);
		self:label(r.text, 3 + self.wide - width(self.font, r.text) - 5, y + 1);
	end
end

function Panel:render()
	if self.off or not self:isMouseOver() or self.moving then return end
	local r = self.rows[math.floor((self:getMouseY() - 3) / (self.rowHeight + 2)) + 1];
	if not r then return end
	local text = type(r.tip) == "function" and r.tip() or getText(r.tip);
	local w, h = width(self.font, text) + 12, self.rowHeight + 6;
	local x, y = 0, -h - 2;
	if self:getAbsoluteY() + y < 0 then y = self.height + 2 end
	x = math.min(0, getCore():getScreenWidth() - self:getAbsoluteX() - w - 4);
	self:drawRect(x, y, w, h, 0.9, 0.05, 0.05, 0.05);
	self:drawRectBorder(x, y, w, h, 0.8, 0.4, 0.4, 0.4);
	self:label(text, x + 6, y + 3);
end

---------------------------------------------------------------- moving and menu
function Panel:savePosition()
	self.config.x, self.config.y = self:getX(), self:getY();
end
function Panel:onMouseUp(x, y)
	ISPanel.onMouseUp(self, x, y);
	self:savePosition();
end
function Panel:onMouseUpOutside(x, y)
	ISPanel.onMouseUpOutside(self, x, y);
	self:savePosition();
end

function Panel:onRightMouseUp(x, y)
	self.menuX, self.menuY = getMouseX() + 5, getMouseY() + 5;
	self:showMenu();
	return true;
end

function Panel:changed(reopen)
	self.wide = 0;
	self:refresh();
	self.openMenu = reopen;
end
function Panel:toggleRow(key)
	self.config.hidden[key] = not self.config.hidden[key];
	self:changed(true);
end
function Panel:toggleGroups()
	local hide = not self.config.hidden.groupV;
	for _, g in ipairs(RN.GROUPS) do self.config.hidden["group" .. g] = hide end
	self:changed(true);
end
function Panel:toggleLock()
	self.config.locked = not self.config.locked;
	self.moveWithMouse = not self.config.locked;
end
function Panel:setFont(name)
	self.config.font = name;
	self:changed(false);
end

function Panel:showMenu()
	local menu = ISContextMenu.get(self.player:getPlayerNum(), self.menuX, self.menuY);
	local o = menu:addOption(getText("IGUI_RN_Lock"), self, self.toggleLock);
	o.checkMark = self.config.locked == true;
	local size = menu:addOption(getText("IGUI_RN_TextSize"), self, nil);
	local sub = ISContextMenu:getNew(menu);
	menu:addSubMenu(size, sub);
	for _, f in ipairs(FONT_NAMES) do
		o = sub:addOption(getText(f[2]), self, self.setFont, f[1]);
		o.checkMark = self.config.font == f[1];
	end
	for _, r in ipairs(ROWS) do
		if available(r[1]) and string.sub(r[1], 1, 5) ~= "group" then
			o = menu:addOption(getText(r[2]), self, self.toggleRow, r[1]);
			o.checkMark = not self.config.hidden[r[1]];
		end
	end
	if RN.T.nutritionOn then
		o = menu:addOption(getText("IGUI_RN_Groups"), self, self.toggleGroups);
		o.checkMark = not self.config.hidden.groupV;
	end
end

---------------------------------------------------------------- showing it
local function remove(n)
	if panels[n] then
		panels[n]:setVisible(false);
		panels[n]:removeFromUIManager();
		panels[n] = nil;
	end
end

function Panel.create(n, player)
	if not RN.isTracked(player) then return end
	remove(n);
	local md = player:getModData();
	md.RealNutritionPanel = md.RealNutritionPanel or { x = 90, y = 200, font = "Small", locked = false, hidden = {} };
	local c = md.RealNutritionPanel;
	c.x = RN.clamp(c.x, 0, math.max(0, getCore():getScreenWidth() - 60));
	c.y = RN.clamp(c.y, 0, math.max(0, getCore():getScreenHeight() - 40));
	local p = Panel:new(player, c);
	p:initialise();
	p:refresh();
	p:addToUIManager();
	p:setVisible(not c.closed);
	panels[n] = p;
	return p;
end

Events.OnCreatePlayer.Add(Panel.create);
Events.OnPlayerDeath.Add(function(player)
	for n, p in pairs(panels) do
		if p.player == player then remove(n); return end
	end
end);
Events.OnKeyPressed.Add(function(key)
	if not options.toggle or key ~= options.toggle:getValue() or nothingOn() then return end
	for _, p in pairs(panels) do
		p.config.closed = not p.config.closed;
		p:setVisible(not p.config.closed);
	end
end);
