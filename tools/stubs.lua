-- Bouchons de WoW pour le banc de CraftFavs (fengari, Lua 5.3).
-- Cadres factices : une methode inconnue (nom en majuscule) ne fait rien et
-- est notee dans UNKNOWN_METHODS ; un champ en minuscules vaut nil, comme
-- dans WoW.

---------------------------------------------------------------- assertions
local fails, passes = 0, 0
function check(cond, msg)
    if cond then
        passes = passes + 1
    else
        fails = fails + 1
        print("  ECHEC : " .. tostring(msg))
    end
end
function eq(a, b, msg)
    check(a == b, (msg or "egalite") .. " : attendu [" .. tostring(b) .. "], obtenu [" .. tostring(a) .. "]")
end
function Report()
    local unknown = {}
    for k in pairs(UNKNOWN_METHODS) do unknown[#unknown + 1] = k end
    table.sort(unknown)
    if #unknown > 0 then print("  methodes non simulees : " .. table.concat(unknown, ", ")) end
    print(("  %d verifications, %d echec(s)"):format(passes + fails, fails))
    return fails
end

---------------------------------------------------------------- valeurs secretes
SECRET = setmetatable({}, {
    __add = function() error("attempt to perform arithmetic on a secret value") end,
    __sub = function() error("attempt to perform arithmetic on a secret value") end,
    __lt = function() error("attempt to compare a secret value") end,
    __le = function() error("attempt to compare a secret value") end,
    __concat = function() error("attempt to concatenate a secret value") end,
    __len = function() error("attempt to get length of a secret value") end,
    __index = function() error("attempt to index a secret value") end,
    __tostring = function() return "<secret>" end,
})
function issecretvalue(v) return rawequal(v, SECRET) end

---------------------------------------------------------------- minuterie
local timers = {}
C_Timer = {
    After = function(d, fn)
        assert(type(d) == "number" and type(fn) == "function", "C_Timer.After(d, fn)")
        timers[#timers + 1] = fn
    end,
}
function RunTimers()
    local n = 0
    while #timers > 0 do
        local list = timers
        timers = {}
        for _, fn in ipairs(list) do fn() end
        n = n + 1
        assert(n < 50, "minuterie sans fin")
    end
end

---------------------------------------------------------------- cadres
UNKNOWN_METHODS = {}
local M = {}
local FrameMT = {
    __index = function(_, k)
        local m = M[k]
        if m then return m end
        if type(k) == "string" and k:match("^%u") then
            UNKNOWN_METHODS[k] = true
            return function() end
        end
        return nil
    end,
}
local POINTS = { TOPLEFT = 1, TOP = 1, TOPRIGHT = 1, LEFT = 1, CENTER = 1, RIGHT = 1,
                 BOTTOMLEFT = 1, BOTTOM = 1, BOTTOMRIGHT = 1 }
local STRATA = { BACKGROUND = 1, LOW = 1, MEDIUM = 1, HIGH = 1, DIALOG = 1, FULLSCREEN = 1,
                 FULLSCREEN_DIALOG = 1, TOOLTIP = 1 }
local FONTS = { GameFontNormal = 1, GameFontNormalSmall = 1, GameFontHighlight = 1,
                GameFontHighlightSmall = 1, GameFontDisable = 1 }
local SCRIPTS = { OnEvent = 1, OnClick = 1, OnEnter = 1, OnLeave = 1, OnShow = 1, OnHide = 1,
    OnUpdate = 1, OnDragStart = 1, OnDragStop = 1, OnMouseWheel = 1, OnSizeChanged = 1,
    OnCursorChanged = 1, OnTextChanged = 1, OnEditFocusGained = 1, OnEditFocusLost = 1,
    OnMouseUp = 1, OnMouseDown = 1, OnEscapePressed = 1, OnEnterPressed = 1, OnEnable = 1, OnDisable = 1 }
local FRAME_TYPES = { Frame = 1, Button = 1, EditBox = 1, ScrollFrame = 1, GameTooltip = 1, Slider = 1 }
local events = {}
local focused

local function newObject(kind, name, parent)
    local f = setmetatable({ __kind = kind, __shown = true, __scripts = {}, __points = {},
        __text = "", __parent = parent, __w = 0, __h = 0, __enabled = true, __events = {} }, FrameMT)
    if name then _G[name] = f end
    return f
end

function CreateFrame(kind, name, parent, template)
    assert(FRAME_TYPES[kind], "CreateFrame : type inconnu " .. tostring(kind))
    return newObject(kind, name, parent)
end

function Fire(f, script, ...)
    local fn = f.__scripts[script]
    if fn then return fn(f, ...) end
end
function FireEvent(event, ...)
    for f in pairs(events[event] or {}) do Fire(f, "OnEvent", event, ...) end
end

function M:GetObjectType() return self.__kind end
function M:SetScript(s, fn)
    assert(SCRIPTS[s], "SetScript : script inconnu " .. tostring(s))
    if s == "OnClick" and self.__kind ~= "Button" then error("OnClick sur un " .. self.__kind) end
    self.__scripts[s] = fn
end
function M:GetScript(s) return self.__scripts[s] end
function M:HookScript() error("HookScript interdit (taint)") end
function M:RegisterEvent(e)
    assert(type(e) == "string" and e:match("^[A-Z_]+$"), "RegisterEvent " .. tostring(e))
    events[e] = events[e] or {}
    events[e][self] = true
end
function M:Show()
    if not self.__shown then
        self.__shown = true
        if self:IsVisible() then Fire(self, "OnShow") end
    end
end
function M:Hide()
    if self.__shown then
        local was = self:IsVisible()
        self.__shown = false
        if was then Fire(self, "OnHide") end
        if focused and not focused:IsVisible() then focused:ClearFocus() end
    end
end
function M:SetShown(v) if v then self:Show() else self:Hide() end end
function M:IsShown() return self.__shown end
function M:IsVisible()
    if not self.__shown then return false end
    local p = self.__parent
    if p == nil or p == UIParent then return true end
    return p:IsVisible()
end
function M:GetParent() return self.__parent end
function M:SetSize(w, h) self.__w, self.__h = w, h end
function M:SetWidth(w) self.__w = w end
function M:SetHeight(h) self.__h = h end
function M:GetWidth() return self.__w end
function M:GetHeight() return self.__h end
function M:SetPoint(p, a, b, c, d)
    assert(POINTS[p], "SetPoint : point inconnu " .. tostring(p))
    if type(b) == "string" then assert(POINTS[b], "SetPoint : point relatif inconnu " .. b) end
    if type(a) == "table" then assert(getmetatable(a) == FrameMT, "SetPoint : relatif pas un cadre") end
    self.__points[#self.__points + 1] = { p, a, b, c, d }
end
function M:ClearAllPoints() self.__points = {} end
function M:GetPoint(i)
    local pt = self.__points[i or 1]
    if not pt then return nil end
    return pt[1], UIParent, pt[1], 10, 20
end
function M:SetFrameStrata(s) assert(STRATA[s], "strate inconnue " .. tostring(s)) self.__strata = s end
function M:GetFrameStrata() return self.__strata or "MEDIUM" end
function M:CreateTexture() return newObject("Texture", nil, self) end
function M:CreateFontString(name, layer, font)
    assert(font == nil or FONTS[font], "police inconnue " .. tostring(font))
    local fs = newObject("FontString", name, self)
    fs.__font = font
    return fs
end
function M:SetFontObject(o) assert(o ~= nil, "SetFontObject(nil)") self.__font = o end
function M:SetText(t)
    if self.__kind == "FontString" then assert(self.__font, "Font not set") end
    t = t == nil and "" or t
    assert(type(t) == "string" or type(t) == "number", "SetText : " .. type(t))
    local old = self.__text
    self.__text = tostring(t)
    if self.__kind == "EditBox" and old ~= self.__text then Fire(self, "OnTextChanged", false) end
end
function M:GetText() return self.__text end
function M:GetStringWidth() return #self.__text * 6 end
function M:SetTextColor(r, g, b) self.__color = { r, g, b } end
function M:SetColorTexture() end
function M:SetTexture(t) self.__texture = t end
function M:SetAtlas(a) self.__atlas = a end
function M:SetEnabled(v)
    v = v and true or false
    if v ~= self.__enabled then
        self.__enabled = v
        Fire(self, v and "OnEnable" or "OnDisable")
    end
end
function M:Enable() self:SetEnabled(true) end
function M:Disable() self:SetEnabled(false) end
function M:IsEnabled() return self.__enabled end
function M:Click(button)
    assert(self.__kind == "Button", "Click sur " .. self.__kind)
    if self.__enabled and self:IsVisible() then Fire(self, "OnClick", button or "LeftButton", false) end
end
-- zone de saisie
function M:SetFocus()
    if focused == self then return end
    if focused then focused:ClearFocus() end
    focused = self
    Fire(self, "OnEditFocusGained")
end
function M:ClearFocus()
    if focused == self then
        focused = nil
        Fire(self, "OnEditFocusLost")
    end
end
function M:HasFocus() return focused == self end
function M:HighlightText() self.__highlight = true end
function M:SetCursorPosition(n) self.__cursor = n end
function M:Type(text)
    -- frappe de l utilisateur
    self.__text = self.__text .. text
    Fire(self, "OnTextChanged", true)
end
-- defilement
function M:GetVerticalScroll() return self.__scroll or 0 end
function M:SetVerticalScroll(v) self.__scroll = v end
function M:GetVerticalScrollRange() return 100 end
function M:SetScrollChild(c) self.__child = c end

UIParent = newObject("Frame", "UIParent")
GameTooltip = newObject("GameTooltip", "GameTooltip", UIParent)
GameTooltip.__shown = false
ChatFontNormal = {}
SlashCmdList = {}

---------------------------------------------------------------- API diverses
LOCALE = LOCALE or "frFR"
function GetLocale() return LOCALE end
function UnitName(u) return "Élandre", "Testeur" end
function GetRealmName() return "Royaume" end
function InCombatLockdown() return false end
time = os.time
Enum = { CraftingReagentType = { Modifying = 0, Basic = 1, Finishing = 2, Automatic = 3 } }
C_Texture = { GetAtlasInfo = function() return nil end }

-- objets : ITEMS = nom connu ; UNCACHED = pas encore recu du serveur
-- QUALITY = qualite connue (1 commun par defaut) ; REQUESTED = nombre de demandes
ITEMS, UNCACHED, REQUESTED, QUALITY = {}, {}, {}, {}
C_Item = {
    GetItemNameByID = function(id)
        if UNCACHED[id] then return nil end
        return ITEMS[id]
    end,
    GetItemQualityByID = function(id)
        if UNCACHED[id] then return nil end
        return QUALITY[id] or 1
    end,
    RequestLoadItemDataByID = function(id) REQUESTED[id] = (REQUESTED[id] or 0) + 1 end,
}

-- livre des metiers : FAKE.book = { { name, line } }
function GetProfessions()
    local b = FAKE.book or {}
    return b[1] and 1 or nil, b[2] and 2 or nil, nil, b[3] and 3 or nil
end
function GetProfessionInfo(i)
    local p = (FAKE.book or {})[i == 3 and 3 or i]
    if not p then return nil end
    return p.name, 134400, 1, 300, 10, 0, p.line
end

---------------------------------------------------------------- metiers
-- FAKE.prof = { id, name, rank, max } ; FAKE.recipes = liste
-- { id, name, favorite, learned, qmin, qmax, reagents = { { item, n } }, ... }
FAKE = { prof = nil, recipes = {}, linked = false }
local function recipe(id)
    for _, r in ipairs(FAKE.recipes) do if r.id == id then return r end end
end
C_TradeSkillUI = {
    IsTradeSkillLinked = function() return FAKE.linked end,
    IsTradeSkillGuild = function() return false end,
    IsNPCCrafting = function() return false end,
    GetChildProfessionInfo = function()
        local p = FAKE.prof
        if not p then return { professionID = 0, professionName = "", skillLevel = 0, maxSkillLevel = 0 } end
        return { professionID = p.id, professionName = p.name, skillLevel = p.rank, maxSkillLevel = p.max }
    end,
    GetBaseProfessionInfo = function()
        local p = FAKE.prof
        if not p then return { professionID = 0, professionName = "" } end
        return { professionID = p.id, professionName = p.name, skillLevel = p.rank, maxSkillLevel = p.max }
    end,
    GetAllRecipeIDs = function()
        if not FAKE.prof then return {} end
        local ids = {}
        for _, r in ipairs(FAKE.recipes) do ids[#ids + 1] = r.id end
        return ids
    end,
    GetRecipeInfo = function(id)
        local r = recipe(id)
        if not r then return nil end
        return { recipeID = id, name = r.name, favorite = r.favorite or false,
                 learned = r.learned ~= false, categoryID = 1 }
    end,
    GetRecipeSchematic = function(id, isRecraft)
        assert(isRecraft == false, "GetRecipeSchematic : isRecraft doit etre un booleen")
        local r = recipe(id)
        if not r then return nil end
        local slots = {}
        if r.secretSlots then
            slots = SECRET
        else
            for i, g in ipairs(r.reagents or {}) do
                if g == SECRET then
                    slots[i] = SECRET
                else
                    slots[i] = { reagentType = g.type or Enum.CraftingReagentType.Basic,
                                 quantityRequired = g[2], required = true,
                                 reagents = { { itemID = g[1] } } }
                end
            end
        end
        local out = nil
        if not r.noItem then out = r.out or (r.id + 50000) end
        return { recipeID = id, name = r.schName or r.name, quantityMin = r.qmin or 1, outputItemID = out,
                 quantityMax = r.qmax or r.qmin or 1, reagentSlotSchematics = slots, isRecraft = false }
    end,
}

---------------------------------------------------------------- chargement
function LoadAddon(name)
    local toc = readfile(name .. "/" .. name .. ".toc")
    local ns = {}
    for line in toc:gmatch("[^\r\n]+") do
        line = line:match("^%s*(.-)%s*$")
        if line ~= "" and not line:match("^#") then
            local path = name .. "/" .. line:gsub("\\", "/")
            local chunk = assert(load(readfile(path), "@" .. path))
            chunk(name, ns)
        end
    end
    return ns
end
