-- ****************************************************************************************************
-- Change Log:
-- Version 5.5.261013
-- 
-- 2026-10-13
-- Updated interface number for 12.1.5
-- Updated GetItemInfo references to C_Item.GetItemInfo
--
-- 2026-07-17
-- Updated interface number for 12.0.7
--
-- 2026-03-26
-- Implemented some changes as proposed by gazette2 on CurseForge
--   These most seem like innoculous changes that will have minimal if any impact, but one
--   of the change does slow the wait for inspect from 0.1 seconds to 0.5 seconds which will
--   put less strain on lower powered systems.
-- 
-- 2026-03-25
-- Removed previous update - added better error handling that will actually solve the issue.
-- Updated gem and enchant counts for Midnight.
-- 
-- 2026-03-01
-- Added condition that will stop adding data to the tooltip when in combat
-- Updated interface number for Midnight 12.0.1
--
-- 2026-01-20
-- Updated interface number for Midnight!
--
-- 2025-08-16
-- Removed head enchant tracking
--
-- 2025-08-05
-- Updated interface number for 11.2.0
--
-- 2025-07-28
-- Moved Settings to a new file "Khesyc_iLvl_Settings.lua"
-- Added option to switch iLvl color by comparison to other gear used
-- Corrected name of the "Show M+" checkbox in the options
-- Fixed a reference to a variable that was sometimes returning nil
-- Removed a bunch of old comments from the change log
--
-- 2025-04-19
-- Add option to include Blizzard's internal Mythic Plus Rating
-- 
-- 2025-03-15
-- Updated interface number for 11.1.0 - I know, I'm late...
-- 
-- 2024-10-25
-- Updated interface number for 11.0.5
-- Updated gem and enchant flags for The War Within (finally)
--
-- 2024-08-13
-- Updated interface number for 11.0.2
-- Updated GetAddonMetadata -> C_AddOns.GetAddonMetadata
--
-- 2024-07-28
-- Found a fix to the 11.0 Settings API update thanks to Tealc_1899 on CurseForge.
--
-- 2024-07-25
-- Updated interface number for 11.0.0
-- Disabled Blizzard Options UI to prevent constant errors
--
-- 2024-02-01
-- Added enchants on rings since they were missing
--
-- 2024-01-16
-- Increased version number for new major build (I should have done this on the last build...)
-- Fixed a bug that caused a LUA error on the first time the character pane is opened per toon login
--
-- 2024-01-03
-- Updated interface number for 10.2.5
-- Added ShowWeapons feature with toggle in Interface Options to show weapon(s) iLvl in the tooltip
-- ****************************************************************************************************

--slash commands
local ki_debug = false;
SLASH_KHESYCILVL1 = "/ki";
SlashCmdList["KHESYCILVL"] = function(msg)
	if (msg == "debug") then
		if (ki_debug) then
			print("Khes'yc iLvl - Debug Mode: Disabled");
			ki_debug = false;
		else
			print("Khes'yc iLvl - Debug Mode: Enabled");
			ki_debug = true;
		end

	elseif (msg ~= nil and msg ~= "") then
		print("Khes'yc iLvl - Command Unknown: " .. msg);
	end
end

--activate dev mode - caution: not all features will work fully
local ki_dev = false;

--declarations
local addon = ...;
local addonTitle = C_AddOns.GetAddOnMetadata(addon, "Title");
local addonVersion = C_AddOns.GetAddOnMetadata(addon, "Version");
local isWaiting = false;
local name = "";
local scanName = "";
local realm = "";
local scanRealm = "";
local iLvl = "0";
local weapiLvl = "0";
local mPlusRating = "0";
local gear = {};
local playerGear = {};
local slots = {"MainHand", "SecondaryHand", "Head", "Neck", "Shoulder", "Back", "Chest", "Wrist", "Hands", "Waist", "Legs", "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1"};
local enchants = {};
local gems = {};

--Create event handler frame
local ki_Event = CreateFrame("frame", "ki_Event");
ki_Event:RegisterEvent("VARIABLES_LOADED");
ki_Event:RegisterEvent("PLAYER_EQUIPMENT_CHANGED");

ki_Event:SetScript("OnEvent", function(self, event, ...)
	if (event == "VARIABLES_LOADED") then
		KhesyciLvlInit();
		ki_Event:UnregisterEvent("VARIABLES_LOADED");
		ki_Event:RegisterEvent("UPDATE_MOUSEOVER_UNIT");
	elseif (event == "UPDATE_MOUSEOVER_UNIT") then
		if not isWaiting then
			KhesyciLvlCheckName();
		end
	elseif (event == "INSPECT_READY") then
		KhesyciLvlInspect(...);
		ki_Event:UnregisterEvent("INSPECT_READY");
		ki_Event:RegisterEvent("UPDATE_MOUSEOVER_UNIT");
	elseif (event == "PLAYER_EQUIPMENT_CHANGED") then
		KhesyciLvlScanPlayer();
	end
end);

--Initialize
function KhesyciLvlInit()
	KhesyciLvlInitSettings();

	--set slots that have enchants/gems --note: this will have to be updated by patch
	enchants[1] = 1; --head
	gems[1] = 1;
	gems[2] = 1; --neck
	enchants[3] = 1; --shoulder
	enchants[15] = 0; --cloak
	enchants[5] = 1; --chest
	enchants[9] = 0; --bracers
	gems[9] = 1;
	enchants[6] = 0; --belt
	gems[6] = 1;
	enchants[7] = 1; --legs
	enchants[8] = 1; --boots
	gems[11] = 1; --ring 1
	enchants[11] = 1;
	gems[12] = 1; --ring 2
	enchants[12] = 1;
	enchants[16] = 1; --weapon
	enchants[17] = 1; --off hand

	--begin loop to keep the mouseover event registered if there's a failure in the event registration logic
	KhesyciLvlRegisterMouseover();
end

function KhesyciLvlRegisterMouseover()
	ki_Event:RegisterEvent("UPDATE_MOUSEOVER_UNIT");
	C_Timer.After(5, function() KhesyciLvlRegisterMouseover() end);
end

function KhesyciLvlGetMouseoverName()
	local mouseName, mouseRealm = UnitName("mouseover");
	if (mouseRealm == nil or mouseRealm == '') then
		mouseRealm = GetRealmName();
	end
	return mouseName, mouseRealm;
end

function KhesyciLvlVerifyScanned(scannedName, scannedRealm)
	--if (ki_debug) then print("Khes'yc iLvl VerifyScanned()") end
	if (scannedName == scanName and scannedRealm == scanRealm) then
		--scanned target is the same, validation passes
		return true;
	else
		--target has changed, snapshot the new target and reset any scanned data
		scanName = scannedName;
		scanRealm = scannedRealm;

		name = "";
		realm = "";
		iLvl = "0";
		weapiLvl = "0";
		gear = {};

		return false;
	end
end

function KhesyciLvlSetWaiting()
	isWaiting = true;
	C_Timer.After(0.5, function() KhesyciLvlClearWaiting() end);
end

function KhesyciLvlClearWaiting()
	isWaiting = false;
	KhesyciLvlCheckName();
end

function KhesyciLvlCheckName()
	if (UnitIsPlayer("mouseover") and UnitIsFriend("player", "mouseover") and isWaiting == false) then
		local newName, newRealm = KhesyciLvlGetMouseoverName();
		if not KhesyciLvlVerifyScanned(newName, newRealm) then
			--target is a new player - initiate wait to verify if cursor is just "passing over" target
			if (ki_debug) then print("Khes'yc iLvl: Check Name - New Target") end
			KhesyciLvlSetWaiting();
		else
			--we still have the same target - initiate inspect and get spec and item level information
			if (scanName ~= name or scanRealm ~= realm) then
				if (ki_debug) then print("Khes'yc iLvl: Check Name - New Inspect") end
				--submit for inspect and register for return
				NotifyInspect("mouseover");
				ki_Event:RegisterEvent("INSPECT_READY");
				ki_Event:UnregisterEvent("UPDATE_MOUSEOVER_UNIT");
			else
				if (ki_debug) then print("Khes'yc iLvl: Check Name - Existing Inspect") end
			end
		end
	end
end

function KhesyciLvlInspect(guid)
	if (ki_debug) then print("Khes'yc iLvl Inspect()") end
	if UnitIsPlayer("mouseover") and UnitIsFriend("player", "mouseover") then
		--get the current mouseover target
		local newName, newRealm = KhesyciLvlGetMouseoverName();

		--make sure that our mouseover target still matches our inspect target
		if KhesyciLvlVerifyScanned(newName, newRealm) then
			--snapshot current name, class, spec, iLvl into global variables
			name = newName;
			realm = newRealm;

			_, _, class = UnitClass("mouseover");
			iLvl = C_PaperDollInfo.GetInspectItemLevel("mouseover");
			local mPlusData = C_PlayerInfo.GetPlayerMythicPlusRatingSummary("mouseover");
			if mPlusData and mPlusData.currentSeasonScore then
				mPlusRating = tostring(mPlusData.currentSeasonScore);
			else
				mPlusRating = "0";
			end

			for i = 1, #slots do
				local itemLevel, iqRed, iqGreen, iqBlue;
				local itemLink = GetInventoryItemLink("mouseover", GetInventorySlotInfo(slots[i] .. "Slot"));
				if (itemLink ~= nil ) then
					local itemType = select(9, C_Item.GetItemInfo(itemLink));
					local item = Item:CreateFromItemLink(itemLink);
					item:ContinueOnItemLoad(function()
						itemLevel = item:GetCurrentItemLevel();
						iqRed, iqGreen, iqBlue = item:GetItemQualityColorRGB();
					end)
					local gearItem = {slots[i], itemLink, itemLevel, iqRed, iqGreen, iqBlue, itemLink};
					gear[slots[i]] = gearItem;
				end
			end
			
			if (gear["MainHand"] ~= nil and gear["MainHand"][3] ~= nil) then
				local mainiLvl = tostring(gear["MainHand"][3]);
				if (gear["SecondaryHand"] ~= nil and gear["SecondaryHand"][3] ~= nil) then
					mainiLvl = mainiLvl .. "/" .. tostring(gear["SecondaryHand"][3]);
				end

				weapiLvl =  " (" .. mainiLvl .. ")";
			end
		end
	end
end

function KhesyciLvlScanPlayer()
	if ki_debug then print("Khes'yc iLvl Scan Player()") end
	playerGear = {};
	for i = 1, #slots do
		local itemLevel, iqRed, iqGreen, iqBlue;
		local slotID = GetInventorySlotInfo(slots[i] .. "Slot");
		local itemLink = GetInventoryItemLink("player", slotID);
		if (itemLink ~= nil) then
			local itemType = select(9, C_Item.GetItemInfo(itemLink));
			local item = Item:CreateFromItemLink(itemLink);
			item:ContinueOnItemLoad(function()
				itemLevel = item:GetCurrentItemLevel();
				iqRed, iqGreen, iqBlue = item:GetItemQualityColorRGB();
			end)
			local gearItem = {slots[i], itemLink, itemLevel, iqRed, iqGreen, iqBlue, itemType};
			playerGear[slotID] = gearItem;
		end
	end
end

--start: add inspect item level data to tooltips
GameTooltip:HookScript("OnUpdate", function(self)
	if ki_showTooltip then
		pcall(KhesyciLvlAddLineToTooltip, self);
	end
end);

function KhesyciLvlAddLineToTooltip(self)
	if UnitIsPlayer("mouseover") and UnitIsFriend("player", "mouseover") and iLvl ~= "0" then
		if KhesyciLvlVerifyScanned(KhesyciLvlGetMouseoverName()) then
			local addLine = true;

			for i = 1, self:NumLines(), 1 do
				local line = _G[self:GetName().."TextLeft"..i]:GetText()
				if line == nil then line = "" end
				if strlen(line) > 4 then
					if (strsub(line, 1, 4) == "iLvl") then addLine = false end
				end
			end

			if (addLine == true) then
				if (ki_addLine) then
					self:AddLine(" ");
				end

				if (ki_showWeapons and weapiLvl ~= "0") then
					self:AddLine("iLvl: " .. iLvl .. weapiLvl);
				else
					self:AddLine("iLvl: " .. iLvl);
				end

				if (ki_showMPlusRating and mPlusRating ~= "0") then
					self:AddLine("M+ Score: " .. mPlusRating);
				end
				self:Show();
			end
		end
	end
end
--end: add inspect item level data to tooltips

function KhesyciLvlPrintTable(table)
	for k, v in pairs(table) do
		print(k .. " : " .. v);
	end
end

--start: hook to the character pane opening
local ki_title;
local ki_ilvl = {};
local ki_top = {};
local ki_bottom = {};
hooksecurefunc("PaperDollItemSlotButton_Update", function(button)
	--verify that we have had a successful player scan
	if #playerGear == 0 then KhesyciLvlScanPlayer() end

	--this section of code adds a label to the center point of the character above the weapons
	--local charLabel = CreateFrame("Frame");
	--charLabel:SetScript("OnUpdate", function(self)
	--	if not self.note then
	--		self.note = CharacterModelScene:CreateFontString(nil, "OVERLAY");
	--		self.note:SetPoint("BOTTOM", 0, 20);
	--		self.note:SetFontObject(NumberFontNormal);
	--		self.note:SetFormattedText("test");
	--	end
	--end)

	--this section of code adds a labels to each equipment slot
	if (button:GetID() <= 19) then
		local hasTop, hasBottom;
		if playerGear[button:GetID()] and ki_showCharacter then
			--this section adds the ilvl label
			if (not ki_ilvl[button:GetID()]) then ki_ilvl[button:GetID()] = button:CreateFontString(nil, "OVERLAY") end
			ki_ilvl[button:GetID()]:SetFontObject(NumberFontNormal);
			ki_ilvl[button:GetID()]:SetPoint("TOP", 0, -3);
			if (not playerGear[button:GetID()][3]) then KhesyciLvlScanPlayer() end
			ki_ilvl[button:GetID()]:SetFormattedText(playerGear[button:GetID()][3] or "");
			ki_ilvl[button:GetID()]:SetTextColor(playerGear[button:GetID()][4], playerGear[button:GetID()][5], playerGear[button:GetID()][6]);
			if (ki_useCompareColors) then
				local _, target = GetAverageItemLevel();
				if playerGear[button:GetID()][3] > target + 6.5 then
					ki_ilvl[button:GetID()]:SetTextColor(0.12, 1.00, 0.00);
				elseif playerGear[button:GetID()][3] < target - 6.5 then
					ki_ilvl[button:GetID()]:SetTextColor(1.00, 0.00, 0.00);
				end
			end
			if ki_showLevel then
				ki_ilvl[button:GetID()]:Show();
			else
				ki_ilvl[button:GetID()]:Hide();
			end

			--this section adds the gem and enchant labels
			if (not ki_top[button:GetID()]) then ki_top[button:GetID()] = {button:CreateFontString(nil, "OVERLAY"), button:CreateFontString(nil, "OVERLAY"), button:CreateFontString(nil, "OVERLAY")} end
			for i = 1, #ki_top[button:GetID()] do
				ki_top[button:GetID()][i]:SetFontObject(NumberFontNormalSmall);
			end
			local ench = enchants[button:GetID()] or 0;
			if ench and (playerGear[button:GetID()][7] == "INVTYPE_SHIELD" or playerGear[button:GetID()][7] == "INVTYPE_HOLDABLE") then ench = ench - 1 end
			local gem = gems[button:GetID()] or 0;
			local emb = ench + gem;

			local stats = C_Item.GetItemStats(GetInventoryItemLink("player", button:GetID()));
			local emptySlots = 0;
			local slots = 0;
			local enchants = 0;
			for label, stat in pairs(stats) do
				if label:match("EMPTY_SOCKET_") then
					emptySlots = emptySlots + stat;
				end
			end

			local gem1, gem2, gem3, gem4 = select(5, strsplit(":", GetInventoryItemLink("player", button:GetID())));
			slots = (gem1 ~= "" and 1 or 0) + (gem2 ~= "" and 1 or 0) + (gem3 ~= "" and 1 or 0);

			local tip = CreateFrame("GameTooltip", "scanTip", UIParent, "GameTooltipTemplate");
			tip:ClearLines();
			tip:SetOwner(UIParent,"ANCHOR_NONE");
			tip:SetHyperlink(GetInventoryItemLink("player", button:GetID()));
			local enchant = select(4, strsplit(":", GetInventoryItemLink("player", button:GetID())));
			enchants = (enchant ~= "" and 1 or 0);

			if (emb >= 1) then
				if ench == 1 then
					ki_top[button:GetID()][1]:SetFormattedText("E");
					if (enchants == 1) then
						ki_top[button:GetID()][1]:SetTextColor(0.12, 1.00, 0.00);
					else
						ki_top[button:GetID()][1]:SetTextColor(1.00, 0.00, 0.00);
					end
				else
					ki_top[button:GetID()][1]:SetFormattedText("G");
					if (slots >= 1) then
						ki_top[button:GetID()][1]:SetTextColor(0.12, 1.00, 0.00);
					elseif (emptySlots >= 1) then
						ki_top[button:GetID()][1]:SetTextColor(1.00, 0.00, 0.00);
					else
						ki_top[button:GetID()][1]:SetTextColor(0.62, 0.62, 0.62);
					end
				end
				if ki_showGems then
					ki_top[button:GetID()][1]:Show();
				else
					ki_top[button:GetID()][1]:Hide();
				end
				hasTop = ki_showGems;
			else
				ki_top[button:GetID()][1]:Hide();
				hasTop = false;
			end
			if (emb >= 2) then
				ki_top[button:GetID()][2]:SetFormattedText("G");
				if (slots >= 2 or (slots == 1 and ench == 1)) then
					ki_top[button:GetID()][2]:SetTextColor(0.12, 1.00, 0.00);
				elseif ((emptySlots >= 1 and ench == 1) or emptySlots >= 2) then
					ki_top[button:GetID()][2]:SetTextColor(1.00, 0.00, 0.00);
				else
					ki_top[button:GetID()][2]:SetTextColor(0.62, 0.62, 0.62);
				end
				if ki_showGems then
					ki_top[button:GetID()][2]:Show();
				else
					ki_top[button:GetID()][2]:Hide();
				end
			else
				ki_top[button:GetID()][2]:Hide();
			end
			if (emb == 3) then
				ki_top[button:GetID()][3]:SetFormattedText("G");
				if (slots == 3 or (slots ==2 and ench ==1)) then
					ki_top[button:GetID()][3]:SetTextColor(0.12, 1.00, 0.00);
				elseif ((emptySlots >= 2 and ench == 1) or emptySlots >= 3) then
					ki_top[button:GetID()][3]:SetTextColor(1.00, 0.00, 0.00);
				else
					ki_top[button:GetID()][3]:SetTextColor(0.62, 0.62, 0.62);
				end
				if ki_showGems then
					ki_top[button:GetID()][3]:Show();
				else
					ki_top[button:GetID()][3]:Hide();
				end
			else
				ki_top[button:GetID()][3]:Hide();
			end

			local curr, max = GetInventoryItemDurability(button:GetID());
			if (max ~= nil) then
				if (not ki_bottom[button:GetID()]) then ki_bottom[button:GetID()] = button:CreateFontString(nil, "OVERLAY") end
				ki_bottom[button:GetID()]:SetFontObject(NumberFontNormal);
				ki_bottom[button:GetID()]:SetFormattedText(string.format("%.0f", curr / max * 100) .. "%%");
				ki_bottom[button:GetID()]:SetTextColor(playerGear[button:GetID()][4], playerGear[button:GetID()][5], playerGear[button:GetID()][6]);
				if ki_showDura then
					ki_bottom[button:GetID()]:Show();
				else
					ki_bottom[button:GetID()]:Hide();
				end
				hasBottom = ki_showDura;
			else
				if ki_bottom[button:GetID()] then ki_bottom[button:GetID()]:Hide() end
				hasBottom = false;
			end

			if hasTop and hasBottom then
				--align both rows
				if button.IsLeftSide or (button:GetID() == 17) then
					if ki_bottom[button:GetID()] then ki_bottom[button:GetID()]:SetPoint("BOTTOMRIGHT", 40, 3) end
					if (ki_top[button:GetID()] ~= nil) then
						for i = 1, #ki_top[button:GetID()] do
							ki_top[button:GetID()][i]:SetPoint("TOPRIGHT", 20 + ((i - 1) * 12), -3);
						end
					end
				else
					if ki_bottom[button:GetID()] then ki_bottom[button:GetID()]:SetPoint("BOTTOMLEFT", -40, 3) end
					if (ki_top[button:GetID()] ~= nil) then
						for i = 1, #ki_top[button:GetID()] do
							ki_top[button:GetID()][i]:SetPoint("TOPLEFT", -(20 + ((i - 1) * 12)), -3);
						end
					end
				end
			else
				--align a single row
				if button.IsLeftSide or (button:GetID() == 17) then
					if ki_bottom[button:GetID()] then ki_bottom[button:GetID()]:SetPoint("RIGHT", 40, 0) end
					if (ki_top[button:GetID()] ~= nil) then
						for i = 1, #ki_top[button:GetID()] do
							ki_top[button:GetID()][i]:SetPoint("RIGHT", 20 + ((i - 1) * 12), 0);
						end
					end
				else
					if (button:GetID() == 1) then print("Is right side") end
					if ki_bottom[button:GetID()] then ki_bottom[button:GetID()]:SetPoint("LEFT", -40, 0) end
					if (ki_top[button:GetID()] ~= nil) then
						for i = 1, #ki_top[button:GetID()] do
							ki_top[button:GetID()][i]:SetPoint("LEFT", -(20 + ((i - 1) * 12)), 0);
						end
					end
				end
			end
		else
			if ki_ilvl[button:GetID()] then ki_ilvl[button:GetID()]:Hide() end
			if ki_bottom[button:GetID()] then ki_bottom[button:GetID()]:Hide() end
			if (ki_top[button:GetID()] ~= nil) then
				for i = 1, #ki_top[button:GetID()] do
					if ki_top[button:GetID()][i] then ki_top[button:GetID()][i]:Hide() end
				end
			end
		end
	end

	--still need to find the inspect paper doll frame...
end)
--end: hook to the character pane opening