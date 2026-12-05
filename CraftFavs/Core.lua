--[[--------------------------------------------------------------------------
    CraftFavs - coeur

    Releve : a l ouverture d un metier a soi (pas un lien, ni la guilde, ni
    un PNJ), on lit les recettes du metier (C_TradeSkillUI.GetAllRecipeIDs,
    sinon GetFilteredRecipeIDs) et on garde celles dont GetRecipeInfo dit
    favorite = true, avec leurs composants ordinaires et l objet fabrique
    (GetRecipeSchematic). On relit quand le jeu signale un favori change,
    une recette apprise ou un autre metier ouvert. Sauvegarde par personnage
    et par metier : la liste reste disponible fenetre fermee (/favs).

    Texte Discord : ns.Build(personnage, options) rend une liste de messages
    d au plus options.limit caracteres (2000 par defaut, la limite d un
    message Discord). Mise en forme :
        ## :hiking_boot: Travail du cuir `300/300`
        :purple_circle: **Heaume en ecailles de dragon noir**
        > **20** Cuir robuste · **40** Ecaille de dragon noir · ...
    - un emoji par metier, choisi par la ligne de competence (pas par le nom
      localise) ; une pastille de la couleur de qualite de l objet fabrique,
      un cadenas pour une recette pas encore apprise ;
    - les composants sur une ligne de citation : une barre par recette, sans
      ligne vide (une ligne sans ">" ferme la citation) ;
    - emojis en codes Discord (:nom:) : la police de WoW ne les affiche pas,
      Discord les convertit a l envoi. Codes verifies dans la table d emojis
      de Discord (paquet discord-emoji 2.5.3) ;
    - une recette (2 lignes) n est jamais coupee ; un message coupe en cours
      de metier reprend son titre avec "(suite)" ; un titre n est jamais
      laisse seul en fin de message.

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
    if type(db.quality) ~= "table" then db.quality = {} end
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
-- Objets : noms et qualite
---------------------------------------------------------------------------

-- objets demandes au serveur cette session : une seule demande par objet
-- (un objet qui ne vient jamais ne relance pas de boucle demande/reponse)
local asked = {}

local function Request(id)
    if asked[id] then return end
    asked[id] = true
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
end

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
        return n
    end
    Request(id)
end

-- qualite d un objet (0 mediocre ... 5 legendaire), ou nil en attendant
function ns.ItemQuality(id)
    if not db or not id then return nil end
    local q = db.quality[id]
    if q then return q end
    if C_Item and C_Item.GetItemQualityByID then
        local ok, v = pcall(C_Item.GetItemQualityByID, id)
        q = ok and num(v) or nil
    end
    if not q and GetItemInfo then
        local ok, _, _, v = pcall(GetItemInfo, id)
        q = ok and num(v) or nil
    end
    if q and q >= 0 then
        db.quality[id] = q
        return q
    end
    Request(id)
end

---------------------------------------------------------------------------
-- Metiers : ligne de competence et emoji
---------------------------------------------------------------------------

-- emoji de chaque ligne de competence (codes Discord verifies)
local PROF_EMOJI = {
    [164] = ":hammer:",       -- forge
    [165] = ":hiking_boot:",  -- travail du cuir
    [197] = ":thread:",       -- couture
    [202] = ":gear:",         -- ingenierie
    [171] = ":alembic:",      -- alchimie
    [333] = ":sparkles:",     -- enchantement
    [185] = ":cooking:",      -- cuisine
    [129] = ":adhesive_bandage:", -- secourisme
    [186] = ":pick:",         -- minage (fonte)
    [182] = ":herb:",         -- herboristerie
    [393] = ":knife:",        -- depecage
    [356] = ":fishing_pole_and_fish:", -- peche
    [755] = ":gem:",          -- joaillerie
    [773] = ":scroll:",       -- calligraphie
    [40]  = ":test_tube:",    -- poisons
}
local PROF_FALLBACK = ":tools:"
ns.PROF_EMOJI = PROF_EMOJI

-- pastille de la recette : qualite de l objet fabrique (5 et plus : orange)
local QUALITY_EMOJI = { [0] = ":black_circle:", [1] = ":white_circle:", [2] = ":green_circle:",
                        [3] = ":blue_circle:", [4] = ":purple_circle:", [5] = ":orange_circle:" }
local NO_ITEM_EMOJI = ":yellow_circle:"     -- enchantement pose, pas d objet
local UNKNOWN_EMOJI = ":radio_button:"      -- qualite pas encore connue
local LOCK_EMOJI = ":lock:"                 -- pas encore apprise
local TOTAL_EMOJI = ":shopping_cart:"

-- ligne de competence d un metier : l identifiant s il est connu, sinon le
-- metier du meme nom dans le livre (GetProfessions, 7e valeur de
-- GetProfessionInfo)
function ns.SkillLine(id, name)
    if id and PROF_EMOJI[id] then return id end
    if not name or type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return nil end
    local res = { pcall(GetProfessions) }
    if not res[1] then return nil end
    for i = 2, 8 do
        local idx = num(res[i])
        if idx then
            local ok, pname, _, _, _, _, _, line = pcall(GetProfessionInfo, idx)
            if ok and str(pname) == name then return num(line) end
        end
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

-- { id, name, learned, qmin, qmax, out (objet fabrique), q (sa qualite),
--   noItem (pas d objet : enchantement pose), unread,
--   reagents = { { item, n } } }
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
    local out = sch.outputItemID
    if out == nil then
        r.noItem = true
    else
        r.out = num(out)
        r.q = r.out and ns.ItemQuality(r.out)
    end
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
    c.profs[profID] = { name = profName, rank = rank, max = max, favs = favs, at = time(),
                        line = ns.SkillLine(profID, profName) }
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

-- nom propre pour Discord : codes de WoW retires (|c |r |H), aucun "|",
-- aucun caractere de controle, mise en forme de Discord echappee
local function esc(s)
    s = tostring(s or "?")
    s = s:gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", "")
    s = s:gsub("%c", " ")
    return (s:gsub("([\\%*_~`])", "\\%1"))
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

-- emoji d un metier enregistre (ligne relue si l ancien releve ne l a pas)
function ns.ProfEmoji(key, p)
    if not p.line then p.line = ns.SkillLine(key, p.name) end
    return PROF_EMOJI[p.line or key] or PROF_EMOJI[key] or PROF_FALLBACK
end

local function itemText(n, item)
    local name = ns.ItemName(item)
    return ("**%d** %s"):format(n, name and esc(name) or ("*item:" .. item .. "*"))
end

-- pastille de la recette
local function dot(r)
    if r.learned == false then return LOCK_EMOJI end
    if r.noItem then return NO_ITEM_EMOJI end
    if r.out then
        if not r.q then r.q = ns.ItemQuality(r.out) end
        if r.q then return QUALITY_EMOJI[math.min(r.q, 5)] or UNKNOWN_EMOJI end
    end
    return UNKNOWN_EMOJI
end

-- recette : nom (pastille, rendement, apprise ?) puis ligne de composants
local function recipeText(r)
    local t = dot(r) .. " **" .. esc(r.name) .. "**"
    local qmin = r.qmin or 1
    local qmax = math.max(r.qmax or qmin, qmin)
    if qmax > qmin then
        t = t .. (" ×%d-%d"):format(qmin, qmax)
    elseif qmax > 1 then
        t = t .. (" ×%d"):format(qmax)
    end
    if r.learned == false then t = t .. " · *" .. L.UNLEARNED .. "*" end
    local parts = {}
    for _, g in ipairs(r.reagents or {}) do parts[#parts + 1] = itemText(g.n, g.item) end
    local line
    if #parts > 0 then
        line = "> " .. table.concat(parts, " · ")
        if r.unread then line = line .. " · *" .. L.INCOMPLETE .. "*" end
    else
        line = "> *" .. (r.unread and L.INCOMPLETE or L.NO_REAGENTS) .. "*"
    end
    return t .. "\n" .. line
end

-- blocs -> messages d au plus limit caracteres. Un bloc n est jamais coupe ;
-- les titres ("head") en fin de message passent au message suivant ; un
-- message qui reprend un metier commence par le titre de suite (b.cont).
local function Split(blocks, limit)
    local msgs, cur, len = {}, {}, 0
    local function add(kind, text)
        cur[#cur + 1] = { kind = kind, text = text }
        len = len + ns.ULen(text) + (#cur > 1 and 1 or 0)
    end
    local function restart(entries)
        cur, len = {}, 0
        for _, e in ipairs(entries) do add(e.kind, e.text) end
    end
    local function flush()
        local parts = {}
        for i, e in ipairs(cur) do parts[i] = e.text end
        msgs[#msgs + 1] = table.concat(parts, "\n")
    end
    for _, b in ipairs(blocks) do
        if #cur > 0 and len + 1 + ns.ULen(b.text) > limit then
            local carry = {}
            while #cur > 0 and cur[#cur].kind == "head" do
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

-- longueur visee d une ligne du total (Discord la replie de toute facon)
local TOTAL_LINE = 300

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

    for _, e in ipairs(profs) do
        local p = e.p
        local title = "## " .. ns.ProfEmoji(e.key, p) .. " " .. esc(p.name)
        local head = title
        if p.rank and p.max and p.max > 0 then head = head .. (" `%d/%d`"):format(p.rank, p.max) end
        local cont = title .. " *(" .. L.CONTINUED .. ")*"
        blocks[#blocks + 1] = { kind = "head", text = head }
        for _, r in ipairs(p.favs) do
            blocks[#blocks + 1] = { kind = "recipe", text = recipeText(r), cont = cont }
            for _, g in ipairs(r.reagents or {}) do
                totals[g.item] = (totals[g.item] or 0) + g.n
            end
        end
    end

    if opts.total and next(totals) then
        local title = "## " .. TOTAL_EMOJI .. " " .. L.TOTAL
        local cont = title .. " *(" .. L.CONTINUED .. ")*"
        blocks[#blocks + 1] = { kind = "head", text = title }
        local items = {}
        for item in pairs(totals) do items[#items + 1] = item end
        table.sort(items, function(a, b)
            local x, y = ns.ItemName(a) or "", ns.ItemName(b) or ""
            if x ~= y then return before(x, y) end
            return a < b
        end)
        -- lignes de citation consecutives : une seule barre
        local line
        for _, item in ipairs(items) do
            local part = itemText(totals[item], item)
            if line and ns.ULen(line) + 3 + ns.ULen(part) > TOTAL_LINE then
                blocks[#blocks + 1] = { kind = "total", text = line, cont = cont }
                line = nil
            end
            line = line and (line .. " · " .. part) or ("> " .. part)
        end
        blocks[#blocks + 1] = { kind = "total", text = line, cont = cont }
    end

    return Split(blocks, opts.limit or 2000)
end

---------------------------------------------------------------------------
-- Evenements
---------------------------------------------------------------------------

local ev = CreateFrame("Frame")
local refreshQueued

-- objets recus : la fenetre se refait (une fois pour la salve)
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
        if a1 and asked[a1] then
            ns.ItemName(a1)
            ns.ItemQuality(a1)
            QueueRefresh()
        end
    end
end)

for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE",
    "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED", "TRADE_SKILL_FAVORITES_CHANGED",
    "NEW_RECIPE_LEARNED", "GET_ITEM_INFO_RECEIVED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
