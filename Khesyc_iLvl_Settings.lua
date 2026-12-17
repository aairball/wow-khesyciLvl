--declarations
	local addon = ...;
	local addonTitle = C_AddOns.GetAddOnMetadata(addon, "Title");

--Create the Blizzard addon option frame
	local panel = CreateFrame("Frame", addonTitle .. "BlizzOptions");
	panel.name = addonTitle;
	local category, _ = Settings.RegisterCanvasLayoutCategory(panel, addonTitle);
	Settings.RegisterCategory(category);

	local fs = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge");
	fs:SetPoint("TOPLEFT", 10, -15);
	fs:SetJustifyH("LEFT");
	fs:SetJustifyV("TOP");
	fs:SetText(addonTitle);

	local st = panel:CreateFontString(nil, "OVERLAY", "SystemFont_Outline");
	st:SetPoint("TOPLEFT", 10, -48);
	st:SetPoint("BOTTOMRIGHT", panel, "TOPRIGHT", 10, -80);
	st:SetJustifyH("LEFT");
	st:SetJustifyV("TOP");
	st:SetText("Please consider supporting this and our other projects at www.khesyc.com via Patreon at www.patreon.com/khesyc or Venmo at @Khesyc.");

	function KhesyciLvlAddSetting(style, name, offsetX, offsetY, title, tooltip)
		if (style == "CheckButton") then
			local chkSetting = CreateFrame("CheckButton", name, panel, "ChatConfigCheckButtonTemplate");
			chkSetting:SetPoint("TOPLEFT", offsetX, offsetY);
			chkSetting.tooltip = tooltip;
			local lblSetting = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal");
			lblSetting:SetPoint("TOPLEFT", offsetX + 25, offsetY - 5);
			lblSetting:SetJustifyH("LEFT");
			lblSetting:SetJustifyV("TOP");
			lblSetting:SetText(title);
			return chkSetting;
		end
	end

--settings assets
	local chkShowTooltip = KhesyciLvlAddSetting("CheckButton", "ki_chkShowTooltip", 10, -85, "Add iLvl to tooltips?", "Add item levels to character tooltips?");
	chkShowTooltip:SetScript("OnClick", function(self)
		ki_showTooltip = chkShowTooltip:GetChecked();
	end)

	local chkAddLine = KhesyciLvlAddSetting("CheckButton", "ki_chkAddLine", 35, -110, "Add Blank Line?", "Add a blank line before Khes'yc iLvl details?");
	chkAddLine:SetScript("OnClick", function(self)
		ki_addLine = chkAddLine:GetChecked();
	end)

	local chkShowWeapons = KhesyciLvlAddSetting("CheckButton", "ki_chkShowWeapons", 35, -135, "Show Weapons?", "Show weapon(s) after iLvl?");
	chkShowWeapons:SetScript("OnClick", function(self)
		ki_showWeapons = chkShowWeapons:GetChecked();
	end)

	local chkShowMPlusRating = KhesyciLvlAddSetting("CheckButton", "ki_chkShowMPlus", 10, -165, "Show M+ Rating?", "Add mythic plus rating to tooltips?");
	chkShowMPlusRating:SetScript("OnClick", function(self)
		ki_showMPlusRating = chkShowMPlusRating:GetChecked();
	end)

	local chkShowCharacter = KhesyciLvlAddSetting("CheckButton", "ki_chkShowCharacter", 10, -190, "Show on Character?", "Add item data to character screen?");
	chkShowCharacter:SetScript("OnClick", function(self)
		ki_showCharacter = chkShowCharacter:GetChecked();
	end)

	local chkInclLevel = KhesyciLvlAddSetting("CheckButton", "ki_chkShowLevel", 35, -215, "Include iLvl?", "Include iLvl on character screen?");
	chkInclLevel:SetScript("OnClick", function(self)
		ki_showLevel = chkInclLevel:GetChecked();
	end)

	local chkInclDura = KhesyciLvlAddSetting("CheckButton", "ki_chkShowDura", 35, -240, "Include Durability?", "Include item durability on character screen?");
	chkInclDura:SetScript("OnClick", function(self)
		ki_showDura = chkInclDura:GetChecked();
	end)

	local chkInclGems = KhesyciLvlAddSetting("CheckButton", "ki_chkShowGems", 35, -265, "Include Gems & Enchants?", "Include gems and enchants on character screen?");
	chkInclGems:SetScript("OnClick", function(self)
		ki_showGems = chkInclGems:GetChecked();
	end)

	local chkUseCompareColors = KhesyciLvlAddSetting("CheckButton", "ki_useCompareColors", 10, -295, "Highlight low or high iLvl gear in red/green?", "Indicate 'less than' and 'greater than' iLvl range pieces in red and green?");
	chkUseCompareColors:SetScript("OnClick", function(self)
		ki_useCompareColors = chkUseCompareColors:GetChecked();
	end)

function KhesyciLvlInitSettings()
	if (ki_showTooltip == nil) then ki_showTooltip = true end
	if (ki_addLine == nil) then ki_addLine = true end
	if (ki_showWeapons == nil) then ki_showWeapons = true end
	if (ki_showMPlusRating == nil) then ki_showMPlusRating = true end
	if (ki_showCharacter == nil) then ki_showCharacter = true end
	if (ki_showLevel == nil) then ki_showLevel = true end
	if (ki_showDura == nil) then ki_showDura = true end
	if (ki_showGems == nil) then ki_showGems = true end
	if (ki_useCompareColors == nil) then ki_useCompareColors = true end

	chkShowTooltip:SetChecked(ki_showTooltip);
	chkAddLine:SetChecked(ki_addLine);
	chkShowWeapons:SetChecked(ki_showWeapons);
	chkShowMPlusRating:SetChecked(ki_showMPlusRating);
	chkShowCharacter:SetChecked(ki_showCharacter);
	chkInclLevel:SetChecked(ki_showLevel);
	chkInclDura:SetChecked(ki_showDura);
	chkInclGems:SetChecked(ki_showGems);
	chkUseCompareColors:SetChecked(ki_useCompareColors);
end