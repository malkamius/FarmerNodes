local AddonName, FarmerNodes = ...
LibStub("AceAddon-3.0"):NewAddon(FarmerNodes, AddonName, "AceConsole-3.0", "AceEvent-3.0")
_G.FarmerNodes = FarmerNodes

-- Keybindings strings
_G["BINDING_HEADER_FARMERNODES"] = "FarmerNodes"
_G["BINDING_NAME_FARMERNODES_TOGGLE_MINIMAP"] = "FarmerNodes: Toggle Minimap Icons"
_G["BINDING_NAME_FARMERNODES_TOGGLE_WORLDMAP"] = "FarmerNodes: Toggle World Map Icons"

FarmerNodes.HBD = LibStub("HereBeDragons-2.0")

local interfaceVersion = select(4, GetBuildInfo())
local isForever = (WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT) or (interfaceVersion >= 16000 and interfaceVersion < 17000)

-- Default settings profiles
local defaults = {
	profile = {
		showMinimap = true,
		showWorldMap = true,
		nodeDisplayMode = "likely",
		minimapScale = isForever and 1.2 or 1.0,
		minimapCircleScale = 1.0,
		minimapCircleAlpha = isForever and 0.4 or 0.6,
		minimapCircleSmartAlpha = true,
		minimapAlpha = isForever and 0.2 or 0.6,
		worldmapScale = 1.0,
		worldmapAlpha = isForever and 0.3 or 1.0,
		trackDistance = isForever and 105 or 15,
		minimapTooltips = true,
		showLootHistory = true,
		worldMapIconsInteractive = true,
		enableGrouping = false,
		disableMinimapCluster = true,
		groupingRange = 30,
		clusterSeparation = 50,
		clusterSameTypeOnly = false,
		showClusterRadius = true,
		clusterCircleAlpha = 0.15,
		showSubNodesOnHover = true,
		showConnectionLines = true,
		dbLocks = {
			["Mining"] = false,
			["Herb Gathering"] = false,
			["Fishing"] = false,
			["Extract Gas"] = false,
			["Treasure"] = false,
		},
		showCategories = {
			["Mining"] = "always", -- options: "always", "active", "never"
			["Herb Gathering"] = "always",
			["Fishing"] = "always",
			["Extract Gas"] = "always",
			["Treasure"] = "always",
		},
		circleColors = {
			["Mining"] = { r = 1, g = 0, b = 0, a = 1 },
			["Herb Gathering"] = { r = 1, g = 0, b = 0, a = 1 },
			["Fishing"] = { r = 1, g = 0, b = 0, a = 1 },
			["Extract Gas"] = { r = 1, g = 0, b = 0, a = 1 },
			["Treasure"] = { r = 1, g = 0, b = 0, a = 1 },
		},
		filters = {
			["Mining"] = {},
			["Herb Gathering"] = {},
			["Fishing"] = {},
			["Extract Gas"] = {},
			["Treasure"] = {},
		},
		minimapButton = {
			hide = false,
			showBorder = true,
			minimapPos = 45,
		}
	}
}

function FarmerNodes:OnInitialize()
	-- Load settings database
	self.db = LibStub("AceDB-3.0"):New("FarmerNodesDB", defaults, "Default")
	self.db.RegisterCallback(self, "OnProfileChanged", "OnConfigChanged")
	self.db.RegisterCallback(self, "OnProfileCopied", "OnConfigChanged")
	self.db.RegisterCallback(self, "OnProfileReset", "OnConfigChanged")

	-- Load raw nodes database (persistent globally, not bound to UI profiles)
	FarmerNodesDB = FarmerNodesDB or {}
	FarmerNodesDB.nodes = FarmerNodesDB.nodes or {}
	FarmerNodesDB.clustered = FarmerNodesDB.clustered or {}
	FarmerNodesDB.clusterCounts = FarmerNodesDB.clusterCounts or {}
	FarmerNodesDB.clusterRadii = FarmerNodesDB.clusterRadii or {}
	FarmerNodesDB.clusterSubNodes = FarmerNodesDB.clusterSubNodes or {}
	FarmerNodesDB.lootHistory = FarmerNodesDB.lootHistory or {}
	
	-- Categories are initialized in Database.lua, but we check/set them here safely
	local categories = {
		["Herb Gathering"] = true,
		["Mining"] = true,
		["Fishing"] = true,
		["Extract Gas"] = true,
		["Treasure"] = true,
	}
	for category in pairs(categories) do
		FarmerNodesDB.nodes[category] = FarmerNodesDB.nodes[category] or {}
		FarmerNodesDB.clustered[category] = FarmerNodesDB.clustered[category] or {}
		FarmerNodesDB.clusterCounts[category] = FarmerNodesDB.clusterCounts[category] or {}
		FarmerNodesDB.clusterRadii[category] = FarmerNodesDB.clusterRadii[category] or {}
		FarmerNodesDB.clusterSubNodes[category] = FarmerNodesDB.clusterSubNodes[category] or {}
		FarmerNodesDB.lootHistory[category] = FarmerNodesDB.lootHistory[category] or {}
	end

	self:RegisterEvent("PLAYER_ENTERING_WORLD")
end

function FarmerNodes:PLAYER_ENTERING_WORLD()
	self:SendMessage("FarmerNodes_DataChanged")
end

function FarmerNodes:OnConfigChanged()
	self:SendMessage("FarmerNodes_ConfigChanged")
	self:UpdateMinimapButtonState()
end

function FarmerNodes:ToggleMinimapIcons()
	local profile = self.db.profile
	profile.showMinimap = not profile.showMinimap
	self:OnConfigChanged()
	self:Print("Minimap icons: " .. (profile.showMinimap and "|cff00ff00Enabled|r" or "|cffff0000Disabled|r"))
end

function FarmerNodes:ToggleWorldMapIcons()
	local profile = self.db.profile
	profile.showWorldMap = not profile.showWorldMap
	self:OnConfigChanged()
	self:Print("World map icons: " .. (profile.showWorldMap and "|cff00ff00Enabled|r" or "|cffff0000Disabled|r"))
end

function FarmerNodes:ToggleBothIcons()
	local profile = self.db.profile
	local enable = not (profile.showMinimap or profile.showWorldMap)
	profile.showMinimap = enable
	profile.showWorldMap = enable
	self:OnConfigChanged()
	self:Print("All map icons: " .. (enable and "|cff00ff00Enabled|r" or "|cffff0000Disabled|r"))
end

function FarmerNodes:OpenKeybindingsMenu()
	if InCombatLockdown and InCombatLockdown() then
		self:Print("Cannot open Keybindings during combat.")
		return
	end
	local AceConfigDialog = LibStub and LibStub("AceConfigDialog-3.0", true)
	if AceConfigDialog and AceConfigDialog.OpenFrames["FarmerNodes"] then
		AceConfigDialog:Close("FarmerNodes")
	end
	if Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
		Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID)
	elseif SettingsPanel and SettingsPanel.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
		SettingsPanel:OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID)
	elseif KeyBindingFrame_LoadUI then
		KeyBindingFrame_LoadUI()
		ShowUIPanel(KeyBindingFrame)
	elseif KeyBindingFrame then
		ShowUIPanel(KeyBindingFrame)
	end
end

function FarmerNodes:UpdateMinimapButtonState()
	local DBIcon = LibStub("LibDBIcon-1.0", true)
	local button = DBIcon and DBIcon:GetMinimapButton("FarmerNodes")
	if button and button.icon then
		local profile = self.db.profile
		if profile.showMinimap or profile.showWorldMap then
			button.icon:SetVertexColor(1, 1, 1, 1)
		else
			button.icon:SetVertexColor(0.4, 0.4, 0.4, 1)
		end
	end
end

-- Coordinate encoding (returns 10-digit integer coordinate representation)
function FarmerNodes:EncodeLoc(x, y)
	if x > 0.9999 then x = 0.9999 end
	if y > 0.9999 then y = 0.9999 end
	return math.floor(x * 10000 + 0.5) * 1000000 + math.floor(y * 10000 + 0.5) * 100
end

-- Coordinate decoding
function FarmerNodes:DecodeLoc(encoded)
	if not encoded then return 0, 0 end
	local x = math.floor(encoded / 1000000) / 10000
	local y = math.floor((encoded % 1000000) / 100) / 10000
	return x, y
end

local function GetSpellDetails(spellID)
	if C_Spell and C_Spell.GetSpellInfo then
		local info = C_Spell.GetSpellInfo(spellID)
		if info then
			return info.name, info.originalIconID or info.iconID
		end
	elseif GetSpellInfo then
		local name, _, icon = GetSpellInfo(spellID)
		return name, icon
	end
	return nil, nil
end

function FarmerNodes:IsTrackingActive(category)
	local spellIDs = {
		["Mining"] = 2580,
		["Herb Gathering"] = 2383,
		["Fishing"] = 43308,
		["Extract Gas"] = 30645,
		["Treasure"] = 2481,
	}
	local targetSpellID = spellIDs[category]
	if not targetSpellID then return false end

	local localizedName, targetTexture = GetSpellDetails(targetSpellID)

	-- 1. Check C_Minimap if available
	if C_Minimap and C_Minimap.GetNumTrackingTypes then
		local count = C_Minimap.GetNumTrackingTypes()
		for id = 1, count do
			local info = C_Minimap.GetTrackingInfo(id)
			if info and info.active then
				if info.spellID and info.spellID == targetSpellID then
					return true
				end
				if localizedName and info.name == localizedName then
					return true
				end
				if targetTexture and (info.texture == targetTexture or tostring(info.texture):find(tostring(targetTexture))) then
					return true
				end
				-- Check for DefaultCategoryIcons matching (string path)
				local categoryTexture = self.DefaultCategoryIcons and self.DefaultCategoryIcons[category]
				if categoryTexture and type(info.texture) == "string" then
					local normInfoTex = info.texture:lower():gsub("\\", "/"):gsub("%.blp$", "")
					local normCatTex = categoryTexture:lower():gsub("\\", "/"):gsub("%.blp$", "")
					if normInfoTex == normCatTex or normInfoTex:find(normCatTex, 1, true) or normCatTex:find(normInfoTex, 1, true) then
						return true
					end
				end
			end
		end
	end

	-- 2. Fallback to GetTrackingTexture()
	local activeTexture = GetTrackingTexture and GetTrackingTexture()
	if activeTexture then
		if targetTexture and (activeTexture == targetTexture or tostring(activeTexture):find(tostring(targetTexture))) then
			return true
		end
		-- Check for DefaultCategoryIcons matching (string path)
		local categoryTexture = self.DefaultCategoryIcons and self.DefaultCategoryIcons[category]
		if categoryTexture and type(activeTexture) == "string" then
			local normActive = activeTexture:lower():gsub("\\", "/"):gsub("%.blp$", "")
			local normCat = categoryTexture:lower():gsub("\\", "/"):gsub("%.blp$", "")
			if normActive == normCat or normActive:find(normCat, 1, true) or normCat:find(normActive, 1, true) then
				return true
			end
		end

		local activeStr = tostring(activeTexture):lower()
		if category == "Mining" then
			if activeStr:find("ore") or activeStr:find("mineral") or activeStr:find("earthquake") then
				return true
			end
		elseif category == "Herb Gathering" then
			if activeStr:find("flower") or activeStr:find("herbalism") then
				return true
			end
		elseif category == "Fishing" then
			if activeStr:find("fish") then
				return true
			end
		elseif category == "Extract Gas" then
			if activeStr:find("ammonia") or activeStr:find("gas") or activeStr:find("mote") or activeStr:find("detectinvisibility") then
				return true
			end
		elseif category == "Treasure" then
			if activeStr:find("treasure") or activeStr:find("chest") then
				return true
			end
		end
	end

	return false
end

function FarmerNodes:IsNodeFiltered(category, nodeID)
	if not category or not nodeID then return false end
	local filters = self.db and self.db.profile and self.db.profile.filters
	local catFilters = filters and filters[category]
	return catFilters ~= nil and catFilters[nodeID] == true
end

function FarmerNodes:SetNodeFiltered(category, nodeID, isFiltered)
	if not category or not nodeID or not self.db or not self.db.profile then return end
	self.db.profile.filters = self.db.profile.filters or {}
	self.db.profile.filters[category] = self.db.profile.filters[category] or {}
	self.db.profile.filters[category][nodeID] = isFiltered and true or nil
end

function FarmerNodes:IsNodeVisible(category, nodeID, zoneID)
	if not category or not nodeID then return true end
	local displayID = self:GetDisplayNode(category, nodeID, zoneID)
	if self:IsNodeFiltered(category, displayID) then
		return false
	end
	if displayID ~= nodeID and self:IsNodeFiltered(category, nodeID) then
		return false
	end
	return true
end

function FarmerNodes:AddLootHistoryToTooltip(tooltip, category, zoneID, coords)
	if not tooltip or not category or not zoneID or not coords then return end
	if not self.db or not self.db.profile or self.db.profile.showLootHistory == false then return end
	if not self.Database or not self.Database.GetNodeLoot then return end

	local aggregated = {}
	local hasItems = false
	if type(coords) == "table" then
		for _, encoded in ipairs(coords) do
			local loot = self.Database:GetNodeLoot(zoneID, category, encoded)
			if loot then
				for itemID, count in pairs(loot) do
					if type(itemID) == "number" and type(count) == "number" and count > 0 then
						aggregated[itemID] = (aggregated[itemID] or 0) + count
						hasItems = true
					end
				end
			end
		end
	else
		local loot = self.Database:GetNodeLoot(zoneID, category, coords)
		if loot then
			for itemID, count in pairs(loot) do
				if type(itemID) == "number" and type(count) == "number" and count > 0 then
					aggregated[itemID] = count
					hasItems = true
				end
			end
		end
	end

	if not hasItems then return end

	local items = {}
	for itemID, count in pairs(aggregated) do
		table.insert(items, { itemID = itemID, count = count })
	end
	table.sort(items, function(a, b)
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.itemID < b.itemID
	end)

	tooltip:AddLine("Loot History", 1, 0.82, 0)

	local maxDisplay = math.min(#items, 8)
	for i = 1, maxDisplay do
		local item = items[i]
		local name, _, quality, _, _, _, _, _, _, icon
		if C_Item and C_Item.GetItemInfo then
			name, _, quality, _, _, _, _, _, _, icon = C_Item.GetItemInfo(item.itemID)
		elseif GetItemInfo then
			name, _, quality, _, _, _, _, _, _, icon = GetItemInfo(item.itemID)
		end

		if not name then
			if C_Item and C_Item.GetItemNameByID then
				name = C_Item.GetItemNameByID(item.itemID)
			end
			if C_Item and C_Item.RequestLoadItemDataByID then
				C_Item.RequestLoadItemDataByID(item.itemID)
			end
			name = name or ("Item #" .. tostring(item.itemID))
		end

		local r, g, b = 1, 1, 1
		if quality ~= nil then
			if C_Item and C_Item.GetItemQualityColor then
				r, g, b = C_Item.GetItemQualityColor(quality)
			elseif GetItemQualityColor then
				r, g, b = GetItemQualityColor(quality)
			end
		end

		local leftText = icon and string.format("|T%s:14:14:0:0:64:64:4:60:4:60|t %s", icon, name) or name
		tooltip:AddDoubleLine(leftText, "x" .. tostring(item.count), r, g, b, 0.85, 0.85, 0.85)
	end

	if #items > maxDisplay then
		tooltip:AddLine(string.format("... and %d more", #items - maxDisplay), 0.7, 0.7, 0.7)
	end
end
