local addonName, T = ...;
local hhtd = LibStub("AceAddon-3.0"):NewAddon("HealersHaveToDie", "AceConsole-3.0", "AceEvent-3.0");
hhtd.EnemyHealers = {};

local CLASS_ICONS = {
    ["PRIEST"]  = "Interface\\AddOns\\HealersHaveToDie\\media\\priest",
    ["PALADIN"] = "Interface\\AddOns\\HealersHaveToDie\\media\\paladin",
    ["DRUID"]   = "Interface\\AddOns\\HealersHaveToDie\\media\\druid",
    ["SHAMAN"]  = "Interface\\AddOns\\HealersHaveToDie\\media\\shaman",
    ["DEFAULT"] = "Interface\\AddOns\\HealersHaveToDie\\media\\default",
}

local defaults = {
    global = {
        HFT = 60, Enabled = true, iconSize = 30, minHeal = 100,
        offsetX = 0, offsetY = 15, iconAlpha = 1.0,
        minimap = { hide = false },
    }
};

local options = {
    name = "Healers Have To Die",
    type = 'group',
    args = {
        info = {
            type = "description",
            name = "\n|cffffd100Healers Have To Die [Classic+] (Версия только для Elvui 7.26)|r\n" ..
                   "|cffFF4500Аддон отслеживает враждебных игроков, которые исцеляют своих союзников.|r\n" ..
                   "|cffFF4500Аддон перелопатил и адаптировал|r |cfff48cbaPinkpower|r|cffFF4500, а помогала с иконками |r|cff2359ffSpiritshield|r|cffFF4500.|r\n",
            fontSize = "medium",
            order = 0,
        },
        testMode = {
            type = "execute",
            name = "|cff00FFFFТест режим / Test mode|r",
            desc = "Показывает иконку над вами или целью для настройки",
            func = function()
                local name = UnitName("target") or UnitName("player")
                local guid = UnitGUID("target") or UnitGUID("player")
                local _, class = UnitClass(UnitIsUnit("target", "player") and "player" or "target")
                if not guid then return end
                hhtd.EnemyHealers[guid] = { lastHeal = GetTime() + 30, name = name, class = class or "PRIEST" }
                hhtd:Print("Тест запущен: " .. name .. " (Класс: " .. (class or "PRIEST") .. ")")
            end,
            order = 1,
        },
        iconSize = {
            type = "range", name = "|cffFF4500Размер иконки|r |cffffd100/|r |cffFF4500Icon size|r", min = 10, max = 150, step = 1,
            set = function(_, v) hhtd.db.global.iconSize = v end,
            get = function(_) return hhtd.db.global.iconSize end,
            order = 2,
        },
        iconAlpha = {
            type = "range", name = "|cffFF4500Прозрачность|r |cffffd100/|r |cffFF4500Alpha|r", min = 0.1, max = 1.0, step = 0.05,
            set = function(_, v) hhtd.db.global.iconAlpha = v end,
            get = function(_) return hhtd.db.global.iconAlpha end,
            order = 3,
        },
        offsetX = {
            type = "range", name = "|cffFF4500Смещение X|r |cffffd100/|r |cffFF4500X offset|r", min = -100, max = 100, step = 1,
            set = function(_, v) hhtd.db.global.offsetX = v end,
            get = function(_) return hhtd.db.global.offsetX end,
            order = 4,
        },
        offsetY = {
            type = "range", name = "|cffFF4500Смещение Y|r |cffffd100/|r |cffFF4500Y offset|r", min = -100, max = 100, step = 1,
            set = function(_, v) hhtd.db.global.offsetY = v end,
            get = function(_) return hhtd.db.global.offsetY end,
            order = 5,
        },
        minHeal = {
            type = "range", name = "|cffFF4500Порог исцеления|r |cffffd100/|r |cffFF4500Healing trigger|r", min = 0, max = 5000, step = 50,
            set = function(_, v) hhtd.db.global.minHeal = v end,
            get = function(_) return hhtd.db.global.minHeal end,
            order = 6,
        },
        hft = { 
            type = "range", name = "|cffFF4500Таймер памяти|r |cffffd100/|r |cffFF4500Memory timer|r", min = 10, max = 600, step = 5,
            set = function(_, v) hhtd.db.global.HFT = v end,
            get = function(_) return hhtd.db.global.HFT end,
            order = 7,
        },
    },
}

function hhtd:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New("HealersHaveToDieDB", defaults);
    local LDB = LibStub("LibDataBroker-1.1"):NewDataObject("HHTD", {
        type = "launcher", icon = CLASS_ICONS["PALADIN"],
        OnClick = function() 
            InterfaceOptionsFrame_OpenToCategory("Healers Have To Die")
            InterfaceOptionsFrame_OpenToCategory("Healers Have To Die")
        end,
    })
    LibStub("LibDBIcon-1.0"):Register("HHTD", LDB, self.db.global.minimap)
    LibStub("AceConfig-3.0"):RegisterOptionsTable("Healers Have To Die", options)
    LibStub("AceConfigDialog-3.0"):AddToBlizOptions("Healers Have To Die")
    self:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED");
    self:RegisterEvent("PLAYER_TARGET_CHANGED", "TestUnit");
end

function hhtd:COMBAT_LOG_EVENT_UNFILTERED(_, timestamp, event, sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, ...)
    if bit.band(sourceFlags, 0x00000040) == 0 or bit.band(sourceFlags, 0x00000400) == 0 then return end
    if event == "SPELL_HEAL" or event == "SPELL_PERIODIC_HEAL" then
        local amount = select(4, ...) 
        if sourceGUID ~= destGUID and (amount or 0) >= (hhtd.db.global.minHeal or 0) then
            local _, class = GetPlayerInfoByGUID(sourceGUID)
            if not class then _, class = UnitClass(sourceName) end
            hhtd.EnemyHealers[sourceGUID] = { lastHeal = GetTime(), name = sourceName, class = class or "DEFAULT" }
        end
    end
end

function hhtd:TestUnit()
    local guid = UnitGUID("target")
    if guid and hhtd.EnemyHealers[guid] then
        if (GetTime() - hhtd.EnemyHealers[guid].lastHeal) < self.db.global.HFT then
            PlaySoundFile("Sound\\interface\\AlarmClockWarning3.wav");
        end
    end
end

local function UpdatePlate(frame)
    if not frame:IsVisible() then return end
    local plateName = frame.UnitName or (frame.unit and UnitName(frame.unit))
    if not plateName then
        local regions = {frame:GetRegions()}
        for i=1, #regions do
            if regions[i]:GetObjectType() == "FontString" then
                local txt = regions[i]:GetText()
                if txt and txt:len() > 1 then plateName = txt; break end
            end
        end
    end
    if plateName then
        local now = GetTime()
        local healerData = nil
        for guid, data in pairs(hhtd.EnemyHealers) do
            if data.name == plateName then
                if (now - data.lastHeal) < hhtd.db.global.HFT then
                    healerData = data
                    break
                end
            end
        end

        if healerData then
            if not frame.hhtdIcon then
                frame.hhtdIcon = frame:CreateTexture(nil, "OVERLAY", nil, 7)
            end
            
            local iconPath = CLASS_ICONS[healerData.class] or CLASS_ICONS["DEFAULT"]
            frame.hhtdIcon:SetTexture(iconPath)
            frame.hhtdIcon:SetAlpha(hhtd.db.global.iconAlpha)
            frame.hhtdIcon:SetSize(hhtd.db.global.iconSize, hhtd.db.global.iconSize)
            frame.hhtdIcon:SetPoint("BOTTOM", frame, "TOP", hhtd.db.global.offsetX, hhtd.db.global.offsetY)
            frame.hhtdIcon:Show()
        elseif frame.hhtdIcon then
            frame.hhtdIcon:Hide()
        end
    end
end

local scanner = CreateFrame("Frame")
scanner:SetScript("OnUpdate", function(self, elapsed)
    self.timer = (self.timer or 0) + elapsed
    if self.timer < 0.2 then return end 
    self.timer = 0
    local children = {WorldFrame:GetChildren()}
    for i = 1, #children do
        local frame = children[i]
        local name = frame:GetName()
        if frame:IsVisible() and (not name or name:find("Elv") or name:find("NamePlate")) then
            if frame.Health or frame.healthBar or frame.health then
                UpdatePlate(frame)
            end
        end
    end
end)


--------    АДAПТИРОВАЛ PINKRPOWER СЕРВЕР BRONZEBEARD!
--------    ВОПРОСЫ?
--------    ОТВЕТЫ?