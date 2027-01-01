-- Two icons that come with the game but that it doesn't use, below its own moodles. Dizzy says that the Drunk moodle comes from thirst: the
-- effects are the game's own. Concentrating shows while Focus is at 100. How to stand in line with other mods' moodles was learned from
-- Moodle Framework; the code is our own, and that mod isn't needed.
require "ISUI/ISUIElement"
require "RealNutrition_Core"
local RN = RealNutrition;

RealNutritionMoodles = ISUIElement:derive("RealNutritionMoodles");
local Icons = RealNutritionMoodles;
local DIZZY, FOCUS = "RealNutrition_Dizzy", "RealNutrition_Focus";   -- ours in Moodle Framework's list
local all = {};

-- How many moodles the game shows. It leaves out the first two levels of Food Eaten.
function Icons.shown(player)
	local moodles, types, n = player:getMoodles(), Registries.MOODLE_TYPE:values(), 0;
	for i = 0, types:size() - 1 do
		local kind = types:get(i);
		local level = moodles:getMoodleLevel(kind);
		if level > 0 and (kind ~= MoodleType.FOOD_EATEN or level >= 3) then n = n + 1 end
	end
	return n;
end

function Icons.isDizzy(player)
	return RN.T.thirstOn and RN.live(player).thirst == 4 and player:getMoodles():getMoodleLevel(MoodleType.DRUNK) > 0;
end

function Icons.isFocused(player)
	return RN.T.focusOn and RN.T.focusBonus > 0 and not player:isAsleep() and RN.focus(player).value >= 100;
end

-- Moodle Framework's moodles stand below the game's, sorted by name. With ours in their list they make room for it.
function Icons.framework(player, dizzy, focused)
	local list = MF and MF.ISMoodle and player:getModData().Moodles;
	if type(list) ~= "table" then return 0 end
	list[DIZZY] = { Level = dizzy and 4 or 0, GoodBadNeutral = dizzy and 2 or 0, Value = dizzy and 0 or 0.5 };
	list[FOCUS] = { Level = focused and 1 or 0, GoodBadNeutral = focused and 1 or 0, Value = focused and 1 or 0.5 };
	local n = 0;
	for name, m in pairs(list) do
		if name < DIZZY and type(m) == "table" and (m.Level or 0) ~= 0 then n = n + 1 end
	end
	return n;
end

function Icons:new(n, player)
	local o = ISUIElement.new(self, 0, 0, 1, 1);   -- no bigger: it only draws, the mouse goes to what is under it
	o.n, o.player, o.frames, o.at = n, player, 0, {};
	return o;
end

function Icons:check()
	local player = self.player;
	self.dizzy = Icons.isDizzy(player);
	self.focused = not (RN.options and RN.options.focusIcon and not RN.options.focusIcon:getValue()) and Icons.isFocused(player);
	self.others = Icons.framework(player, self.dizzy, self.focused);
end

-- Slides to its place the way the game's moodles do: from below, a part of the way every frame.
function Icons:place(what, wanted)
	local y = self.at[what] or wanted + 500;
	if math.abs(wanted - y) > 0.8 then y = y + (wanted - y) * 0.15 else y = wanted end
	self.at[what] = y;
	return math.floor(y);
end

function Icons:icon(name, y, color)
	local size, folder = self.size, "media/ui/Moodles/" .. string.format("%d", self.size) .. "/";
	self:drawTextureScaled(getTexture(folder .. "_Moodles_BGsolid.png"), 0, y, size, size, 1, color:getR(), color:getG(), color:getB());
	self:drawTextureScaled(getTexture(folder .. "_Moodles_BGoutline.png"), 0, y, size, size, 1, 1, 1, 1);
	self:drawTextureScaled(getTexture(folder .. name .. ".png"), 0, y, size, size, 1, 1, 1, 1);
end

-- Like the game's: title and text on black, to the left of the icon.
function Icons:tip(y, title, text)
	local x, my = getMouseX() - self:getAbsoluteX(), getMouseY() - self:getAbsoluteY();
	if x < 0 or x >= self.size or my < y or my >= y + self.size then return end
	local manager, font = getTextManager(), UIFont.Small;
	local line = manager:getFontHeight(font);
	local wide = math.max(manager:MeasureStringX(font, title), manager:MeasureStringX(font, text));
	local top = y + 1 + math.max(0, math.floor((self.size - (2 + line) * 2) / 2));
	self:drawRect(-16 - wide, top - 2, wide + 12, (2 + line) * 2, 0.6, 0, 0, 0);
	self:drawTextRight(title, -10, top, 1, 1, 1, 1, font);
	self:drawTextRight(text, -10, top + line, 0.8, 0.8, 0.8, 1, font);
end

function Icons:draw()
	local ui = UIManager.getMoodleUI(self.n);
	if not ui or not ui:isVisible() or self.player:isDead() then return end
	if self.frames % 15 == 0 then self:check() end
	self.frames = self.frames + 1;
	self.size = math.floor(ui:getWidth());
	self:setX(ui:getAbsoluteX()); self:setY(ui:getAbsoluteY());
	local slot = Icons.shown(self.player) + self.others;
	local function show(on, what, picture, color, title, text)
		if not on then self.at[what] = nil; return end
		local y = self:place(what, slot * (self.size + 10));
		slot = slot + 1;
		self:icon(picture, y, color);
		self:tip(y, title, text);
	end
	show(self.dizzy, "dizzy", "Mood_Dizzy", getCore():getBadHighlitedColor(), getText("IGUI_RN_Dizzy"), getText("IGUI_RN_DizzyTip"));
	show(self.focused, "focus", "Mood_Concentrating", getCore():getGoodHighlitedColor(), getText("IGUI_RN_Concentrating"),
		getText("IGUI_RN_ConcentratingTip", string.format("%d%%", math.floor(RN.T.focusBonus * 100 + 0.5))));
end

-- One failure must not fill the log on every frame.
function Icons:render()
	if self.failed then return end
	local ok, err = pcall(self.draw, self);
	if not ok then self.failed = true; print("[RealNutrition] moodles: " .. tostring(err)) end
end

function Icons.create(n, player)
	if not RN.isTracked(player) then return end
	if all[n] then all[n]:removeFromUIManager() end
	local o = Icons:new(n, player);
	o:initialise();
	o:addToUIManager();
	if o.javaObject then o.javaObject:setConsumeMouseEvents(false) end
	all[n] = o;
	return o;
end

Events.OnCreatePlayer.Add(Icons.create);
