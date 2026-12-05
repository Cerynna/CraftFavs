--[[--------------------------------------------------------------------------
    CraftFavs - coeur

    Releve : a l ouverture d un metier a soi (pas un lien, ni la guilde, ni
    un PNJ), on lit les recettes du metier (C_TradeSkillUI.GetAllRecipeIDs,
    sinon GetFilteredRecipeIDs) et on garde celles dont GetRecipeInfo dit
    favorite = true, avec leurs composants ordinaires (GetRecipeSchematic).
    On relit quand le jeu signale un favori change, une recette apprise ou
    un autre metier ouvert. Sauvegarde par personnage et par metier : la
    liste reste disponible fenetre fermee (/favs).

    Texte Discord : ns.Build(personnage, options) rend une liste de messages
    d au plus options.limit caracteres (2000 par defaut, la limite d un
    message Discord). Un message coupe en cours de metier reprend son titre
    avec "(suite)" ; un titre n est jamais laisse seul en fin de message.

    Regles de ce client : aucun crochet ni champ ecrit chez Blizzard ; toute
    valeur lue passe par pcall / issecretvalue.
----------------------------------------------------------------------------]]

local ADDON, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- Valeurs lues dans le jeu
---------------------------------------------------------------------------

local issecret = issecretvalue or function() return false end

local function plain(v)
    if issecret(v) then return nil end
    return v
end
local function num(v)
    v = plain(v)
    if type(v) == "number" then return v end
end
local function str(v)
    v = plain(v)
    if type(v) == "string" and v ~= "" then return v end
end
local function yes(v)
    if issecret(v) then return false end
    return v == true
end
-- appel protege a C_TradeSkillUI (premier retour)
local function TS(fn, ...)
    local api = C_TradeSkillUI
    local f = api and api[fn]
    if type(f) ~= "function" then return nil end
    local ok, a = pcall(f, ...)
    if ok and not issecret(a) then return a end
end
ns.plain, ns.num, ns.str, ns.yes = plain, num, str, yes

-- nombre de caracteres d une chaine UTF-8 (ce que compte Discord)
function ns.ULen(s)
    local _, n = string.gsub(s or "", "[^\128-\191]", "")
    return n
end

---------------------------------------------------------------------------
-- Sauvegarde
---------------------------------------------------------------------------

local db

local function InitDB()
    if type(CraftFavsDB) ~= "table" then CraftFavsDB = {} end
    db = CraftFavsDB
    db.v = 1
    if type(db.chars) ~= "table" then db.chars = {} end
    if type(db.opts) ~= "table" then db.opts = {} end
    -- noms d objets : refaits si la langue du jeu change
    local loc = GetLocale and GetLocale() or "enUS"
    if type(db.items) ~= "table" or db.itemsLocale ~= loc then db.items = {} end
    db.itemsLocale = loc
    local o = db.opts
    if o.prof == nil then o.prof = "all" end
    if o.total == nil then o.total = false end
    if type(o.limit) ~= "number" or o.limit < 200 then o.limit = 2000 end
end

function ns.DB() return db end
function ns.Opts() return db and db.opts end

-- personnage : cle de sauvegarde "Nom-Royaume" et nom affiche
local function Me()
    local ok, name = pcall(UnitName, "player")
    name = ok and str(name) or "?"
    local realm = ""
    if GetRealmName then
        local ok2, r = pcall(GetRealmName)
        realm = ok2 and str(r) or ""
    end
    return name .. "-" .. realm, name
end

function ns.Char()
    if not db then return nil end
    local key, name = Me()
    local c = db.chars[key]
    if type(c) ~= "table" then
        c = {}
        db.chars[key] = c
    end
    c.name = name
    if type(c.profs) ~= "table" then c.profs = {} end
    return c
end

---------------------------------------------------------------------------
-- Tri par nom (accents ignores)
---------------------------------------------------------------------------

local FOLD = {}
do
    local groups = {
        a = "àáâãäåÀÁÂÃÄÅ", c = "çÇ", e = "èéêëÈÉÊË", i = "ìíîïÌÍÎÏ", n = "ñÑ",
        o = "òóôõöøÒÓÔÕÖØ", u = "ùúûüÙÚÛÜ", y = "ýÿÝ",
    }
    for letter, chars in pairs(groups) do
        for ch in chars:gmatch("[\192-\223][\128-\191]") do FOLD[ch] = letter end
    end
    FOLD["æ"], FOLD["Æ"], FOLD["œ"], FOLD["Œ"], FOLD["ß"] = "ae", "ae", "oe", "oe", "ss"
end
local function fold(s)
    return (string.gsub(s, "[\192-\223][\128-\191]", FOLD):lower())
end

local function before(x, y)
    local fx, fy = fold(x), fold(y)
    if fx ~= fy then return fx < fy end
    return x < y
end
ns.Before = before

---------------------------------------------------------------------------
-- Noms d objets
---------------------------------------------------------------------------

local pending = {}

-- nom d un objet (cache du compte), ou nil en attendant le serveur
function ns.ItemName(id)
    if not db or not id then return nil end
    local n = db.items[id]
    if n then return n end
    if C_Item and C_Item.GetItemNameByID then
        local ok, v = pcall(C_Item.GetItemNameByID, id)
        n = ok and str(v) or nil
    end
    if not n and GetItemInfo then
        local ok, v = pcall(GetItemInfo, id)
        n = ok and str(v) or nil
    end
    if n then
        db.items[id] = n
        pending[id] = nil
        return n
    end
    if not pending[id] then
        pending[id] = true
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
end

---------------------------------------------------------------------------
-- Releve du metier ouvert
---------------------------------------------------------------------------

-- un metier a nous (pas un lien, ni la guilde, ni un PNJ)
local function OwnSkill()
    return not (yes(TS("IsTradeSkillLinked")) or yes(TS("IsTradeSkillGuild")) or yes(TS("IsNPCCrafting"))
        or yes(TS("IsRuneforging")))
end

-- metier ouvert : identifiant (le parent s il y en a un), nom, rang, max
local function CurrentProf()
    local child = TS("GetChildProfessionInfo")
    local base = TS("GetBaseProfessionInfo")
    local info = child
    if type(info) ~= "table" or (num(info.professionID) or 0) == 0 then info = base end
    if type(info) ~= "table" then return nil end
    local id = num(info.parentProfessionID)
    if not id or id == 0 then id = num(info.professionID) end
    if not id or id == 0 then return nil end
    local name = str(info.parentProfessionName) or str(info.professionName)
        or (type(base) == "table" and str(base.professionName)) or "?"
    return id, name, num(info.skillLevel), num(info.maxSkillLevel)
end
ns.CurrentProf = CurrentProf

-- emplacement de composant ordinaire (pas optionnel ni modifiant)
local function BasicSlot(s)
    local t = num(s.reagentType)
    local E = Enum and Enum.CraftingReagentType
    local basic = E and num(E.Basic)
    if t and basic then return t == basic end
    return plain(s.required) ~= false
end

-- { id, name, learned, qmin, qmax, unread, reagents = { { item, n } } }
local function ReadRecipe(id, info)
    local r = { id = id, reagents = {} }
    r.name = str(info.name)
    if plain(info.learned) == false then r.learned = false end
    local sch = TS("GetRecipeSchematic", id, false)
    if type(sch) ~= "table" then
        r.unread = true
        return r.name and r or nil
    end
    r.name = r.name or str(sch.name)
    r.qmin, r.qmax = num(sch.quantityMin), num(sch.quantityMax)
    local slots = sch.reagentSlotSchematics
    if issecret(slots) or type(slots) ~= "table" then
        r.unread = true
    else
        for _, s in ipairs(slots) do
            if issecret(s) then
                r.unread = true
            elseif type(s) == "table" and BasicSlot(s) then
                local list = plain(s.reagents)
                local first = type(list) == "table" and plain(list[1]) or nil
                local item = type(first) == "table" and num(first.itemID) or nil
                local n = num(s.quantityRequired)
                if item and n then
                    if n > 0 then
                        r.reagents[#r.reagents + 1] = { item = item, n = n }
                        ns.ItemName(item)
                    end
                elseif not (type(first) == "table" and num(first.currencyID)) then
                    r.unread = true
                end
            end
        end
    end
    return r.name and r or nil
end

local dirty = true      -- relire au prochain TRADE_SKILL_LIST_UPDATE
local lastProf          -- dernier metier releve (cette session)
local queued

local function Scan()
    queued = false
    if not db or not OwnSkill() then return end
    local profID, profName, rank, max = CurrentProf()
    if not profID then return end
    local ids = TS("GetAllRecipeIDs")
    if type(ids) ~= "table" or #ids == 0 then ids = TS("GetFilteredRecipeIDs") end
    -- liste pas encore prete : on garde l ancien releve
    if type(ids) ~= "table" or #ids == 0 then return end
    local favs, seen = {}, {}
    for _, id in ipairs(ids) do
        id = num(id)
        if id and not seen[id] then
            seen[id] = true
            local info = TS("GetRecipeInfo", id)
            if type(info) == "table" and yes(info.favorite) then
                local r = ReadRecipe(id, info)
                if r then favs[#favs + 1] = r end
            end
        end
    end
    table.sort(favs, function(a, b)
        if a.name ~= b.name then return before(a.name, b.name) end
        return a.id < b.id
    end)
    local c = ns.Char()
    c.profs[profID] = { name = profName, rank = rank, max = max, favs = favs, at = time() }
    dirty, lastProf = false, profID
    if ns.Changed then ns.Changed() end
end
ns.Scan = Scan

function ns.QueueScan(delay)
    dirty = true
    if queued then return end
    queued = true
    C_Timer.After(delay or 0.3, Scan)
end

---------------------------------------------------------------------------
-- Texte Discord
---------------------------------------------------------------------------

-- caracteres de mise en forme de Discord echappes dans les noms
local function esc(s)
    return (string.gsub(s, "([\\%*_~`|])", "\\%1"))
end

-- metiers d un personnage, tries par nom : { { key, p } }
function ns.SortedProfs(c)
    local list = {}
    if type(c) == "table" and type(c.profs) == "table" then
        for key, p in pairs(c.profs) do
            if type(p) == "table" and type(p.favs) == "table" then list[#list + 1] = { key = key, p = p } end
        end
    end
    table.sort(list, function(a, b)
        local x, y = a.p.name or "", b.p.name or ""
        if x ~= y then return before(x, y) end
        return tostring(a.key) < tostring(b.key)
    end)
    return list
end

local function reagentLine(n, item)
    local name = ns.ItemName(item) or ("item:" .. item)
    return ("- %d × %s"):format(n, esc(name))
end

-- separateur avant un bloc selon le bloc d avant
local function sep(kind, prev)
    if not prev then return "" end
    if kind == "recipe" and prev == "recipe" then return "\n\n" end
    if kind == "head" and prev ~= "title" then return "\n\n" end
    return "\n"
end

-- blocs -> messages d au plus limit caracteres
local function Split(blocks, limit)
    local msgs, cur, len = {}, {}, 0
    local function add(kind, text)
        local s = sep(kind, cur[#cur] and cur[#cur].kind) .. text
        cur[#cur + 1] = { kind = kind, text = text, s = s }
        len = len + ns.ULen(s)
    end
    local function restart(entries)
        cur, len = {}, 0
        for _, e in ipairs(entries) do add(e.kind, e.text) end
    end
    local function flush()
        local parts = {}
        for i, e in ipairs(cur) do parts[i] = e.s end
        msgs[#msgs + 1] = table.concat(parts)
    end
    for _, b in ipairs(blocks) do
        local last = cur[#cur]
        local need = ns.ULen(sep(b.kind, last and last.kind) .. b.text)
        if last and len + need > limit then
            -- titres en fin de message : ils passent au message suivant
            local carry = {}
            while #cur > 0 and (cur[#cur].kind == "head" or cur[#cur].kind == "title") do
                table.insert(carry, 1, table.remove(cur))
            end
            if #cur == 0 then
                -- rien que des titres : on garde tout ensemble (bloc trop long)
                restart(carry)
            else
                flush()
                if #carry > 0 then
                    restart(carry)
                else
                    restart({})
                    if b.cont then add("head", b.cont) end
                end
            end
        end
        add(b.kind, b.text)
    end
    if #cur > 0 then flush() end
    return msgs
end

-- messages Discord pour un personnage. opts : prof ("all" ou cle de metier),
-- total (somme des composants), limit (caracteres par message)
function ns.Build(c, opts)
    opts = opts or {}
    local blocks = {}
    local totals = {}
    local profs = {}
    for _, e in ipairs(ns.SortedProfs(c)) do
        if (opts.prof == nil or opts.prof == "all" or opts.prof == e.key) and #e.p.favs > 0 then
            profs[#profs + 1] = e
        end
    end
    if #profs == 0 then return {} end

    blocks[#blocks + 1] = { kind = "title", text = "# " .. L.HEADER:format(esc(c.name or "?")) }
    for _, e in ipairs(profs) do
        local p = e.p
        local name = esc(p.name or "?")
        local head = "## " .. name
        if p.rank and p.max and p.max > 0 then head = head .. (" (%d/%d)"):format(p.rank, p.max) end
        local cont = ("## %s (%s)"):format(name, L.CONTINUED)
        blocks[#blocks + 1] = { kind = "head", text = head }
        for _, r in ipairs(p.favs) do
            local t = "**" .. esc(r.name or "?") .. "**"
            local qmin, qmax = r.qmin or 1, r.qmax or r.qmin or 1
            if qmax > qmin then
                t = t .. (" (×%d-%d)"):format(qmin, qmax)
            elseif qmin > 1 then
                t = t .. (" (×%d)"):format(qmin)
            end
            if r.learned == false then t = t .. " *(" .. L.UNLEARNED .. ")*" end
            if r.unread then t = t .. " *(" .. L.INCOMPLETE .. ")*" end
            local lines = { t }
            for _, g in ipairs(r.reagents or {}) do
                lines[#lines + 1] = reagentLine(g.n, g.item)
                totals[g.item] = (totals[g.item] or 0) + g.n
            end
            if #lines == 1 then lines[2] = "- *" .. L.NO_REAGENTS .. "*" end
            blocks[#blocks + 1] = { kind = "recipe", text = table.concat(lines, "\n"), cont = cont }
        end
    end

    if opts.total and next(totals) then
        local cont = ("## %s (%s)"):format(L.TOTAL, L.CONTINUED)
        blocks[#blocks + 1] = { kind = "head", text = "## " .. L.TOTAL }
        local items = {}
        for item in pairs(totals) do items[#items + 1] = item end
        table.sort(items, function(a, b)
            local x, y = ns.ItemName(a) or "", ns.ItemName(b) or ""
            if x ~= y then return before(x, y) end
            return a < b
        end)
        for _, item in ipairs(items) do
            blocks[#blocks + 1] = { kind = "line", text = reagentLine(totals[item], item), cont = cont }
        end
    end

    return Split(blocks, opts.limit or 2000)
end

---------------------------------------------------------------------------
-- Evenements
---------------------------------------------------------------------------

local ev = CreateFrame("Frame")
local refreshQueued

-- noms d objets recus : la fenetre se refait (une fois pour la salve)
local function QueueRefresh()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0.2, function()
        refreshQueued = false
        if ns.Changed then ns.Changed() end
    end)
end

ev:SetScript("OnEvent", function(_, event, a1)
    if event == "ADDON_LOADED" then
        if a1 == ADDON then InitDB() end
        if ns.OnAddonLoaded then ns.OnAddonLoaded(a1) end
    elseif event == "PLAYER_LOGIN" then
        if not db then InitDB() end
        ns.Char()
    elseif event == "TRADE_SKILL_SHOW" then
        ns.QueueScan(0.5)
        if ns.OnTradeSkillShow then ns.OnTradeSkillShow() end
    elseif event == "TRADE_SKILL_CLOSE" then
        if ns.OnTradeSkillClose then ns.OnTradeSkillClose() end
    elseif event == "TRADE_SKILL_LIST_UPDATE" then
        -- souvent (sacs) : relire seulement si demande ou si le metier a change
        if dirty or CurrentProf() ~= lastProf then ns.QueueScan(0.3) end
    elseif event == "TRADE_SKILL_DATA_SOURCE_CHANGED" or event == "NEW_RECIPE_LEARNED" then
        ns.QueueScan(0.5)
    elseif event == "TRADE_SKILL_FAVORITES_CHANGED" then
        ns.QueueScan(0.1)
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if a1 and pending[a1] and ns.ItemName(a1) then QueueRefresh() end
    end
end)

for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE",
    "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_FAVORITES_CHANGED",
    "NEW_RECIPE_LEARNED", "GET_ITEM_INFO_RECEIVED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
