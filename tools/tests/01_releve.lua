-- Releve des favoris a l ouverture d un metier
LOCALE = "frFR"
local before = {}
for k in pairs(_G) do before[k] = true end

local ns = LoadAddon("CraftFavs")
FireEvent("ADDON_LOADED", "CraftFavs")
FireEvent("PLAYER_LOGIN")
check(type(CraftFavsDB) == "table", "CraftFavsDB cree")
eq(CraftFavsDB.opts.prof, "all", "option metier par defaut")
eq(CraftFavsDB.opts.limit, 2000, "limite par defaut")

ITEMS[2319], ITEMS[2321], ITEMS[4305], ITEMS[4234], ITEMS[4232] =
    "Cuir moyen", "Bobine de fil raffiné", "Bois simple", "Cuir épais", "Peau robuste"

FAKE.prof = { id = 165, name = "Travail du cuir", rank = 300, max = 300 }
FAKE.recipes = {
    { id = 1001, name = "Râtelier de tannage", favorite = true, reagents = { { 2319, 5 }, { 2321, 3 }, { 4305, 2 } } },
    { id = 1002, name = "Tente du camp", favorite = false, reagents = { { 2319, 10 } } },
    { id = 1003, name = "Peau robuste traitée", favorite = true, qmin = 2, reagents = { { 4232, 1 } } },
    { id = 1004, name = "Cape de givre", favorite = true, learned = false, reagents = { { 4234, 2 } } },
    { id = 1005, name = "Écharpe", favorite = true, reagents = {} },
    -- emplacement optionnel : ignore
    { id = 1006, name = "Gants", favorite = true, reagents = { { 2319, 4 }, { 9999, 1, type = 2 } } },
}

FireEvent("TRADE_SKILL_SHOW")
RunTimers()
local c = CraftFavsDB.chars["Élandre-Royaume"]
check(c ~= nil, "personnage enregistre sous Nom-Royaume")
eq(c and c.name, "Élandre", "nom affiche")
local p = c and c.profs[165]
check(p ~= nil, "metier 165 releve")
eq(p and #p.favs, 5, "5 favoris")
local names = {}
for i, r in ipairs(p and p.favs or {}) do names[i] = r.name end
eq(table.concat(names, " | "), "Cape de givre | Écharpe | Gants | Peau robuste traitée | Râtelier de tannage",
    "tri par nom sans accents")
eq(p.rank, 300, "rang")
eq(p.max, 300, "rang max")
local gants = p.favs[3]
eq(#gants.reagents, 1, "composant optionnel ignore")
eq(p.favs[1].learned, false, "recette pas apprise notee")
eq(p.favs[4].qmin, 2, "quantite produite")

-- un favori retire
FAKE.recipes[1].favorite = false
FireEvent("TRADE_SKILL_FAVORITES_CHANGED", false, 1001)
RunTimers()
eq(#CraftFavsDB.chars["Élandre-Royaume"].profs[165].favs, 4, "favori retire")
FAKE.recipes[1].favorite = true
FireEvent("TRADE_SKILL_FAVORITES_CHANGED", true, 1001)
RunTimers()
eq(#CraftFavsDB.chars["Élandre-Royaume"].profs[165].favs, 5, "favori remis")

-- TRADE_SKILL_LIST_UPDATE sans changement : pas de releve
local scans = 0
local orig = C_TradeSkillUI.GetAllRecipeIDs
C_TradeSkillUI.GetAllRecipeIDs = function() scans = scans + 1 return orig() end
FireEvent("TRADE_SKILL_LIST_UPDATE")
RunTimers()
eq(scans, 0, "pas de releve inutile sur LIST_UPDATE")

-- metier d un autre joueur (lien) : rien n est enregistre
FAKE.linked = true
FAKE.recipes[1].favorite = false
FireEvent("TRADE_SKILL_FAVORITES_CHANGED", false, 1001)
RunTimers()
eq(#CraftFavsDB.chars["Élandre-Royaume"].profs[165].favs, 5, "lien ignore")
FAKE.linked = false
FAKE.recipes[1].favorite = true

-- liste pas prete : l ancien releve reste
C_TradeSkillUI.GetAllRecipeIDs = function() scans = scans + 1 return {} end
C_TradeSkillUI.GetFilteredRecipeIDs = function() return {} end
FireEvent("TRADE_SKILL_SHOW")
RunTimers()
eq(#CraftFavsDB.chars["Élandre-Royaume"].profs[165].favs, 5, "liste vide : releve garde")
C_TradeSkillUI.GetAllRecipeIDs = orig

-- un autre metier ouvert (changement d onglet)
FAKE.prof = { id = 197, name = "Couture", rank = 150, max = 300 }
ITEMS[2589], ITEMS[2320] = "Étoffe de lin", "Fil grossier"
FAKE.recipes = {
    { id = 2001, name = "Chemise en lin", favorite = true, reagents = { { 2589, 2 }, { 2320, 1 } } },
}
FireEvent("TRADE_SKILL_LIST_UPDATE")
RunTimers()
check(CraftFavsDB.chars["Élandre-Royaume"].profs[197] ~= nil, "nouveau metier releve sur LIST_UPDATE")
check(CraftFavsDB.chars["Élandre-Royaume"].profs[165] ~= nil, "ancien metier garde")

-- valeurs secretes : ni plantage, ni faux favori
FAKE.recipes = {
    { id = 3001, name = "Secret fav", favorite = SECRET, reagents = { { 2589, 1 } } },
    { id = 3002, name = "Slot secret", favorite = true, reagents = { { 2589, 1 }, SECRET } },
    { id = 3003, name = "Tout secret", favorite = true, secretSlots = true },
}
FireEvent("TRADE_SKILL_FAVORITES_CHANGED", true, 3002)
local ok, err = pcall(RunTimers)
check(ok, "releve avec valeurs secretes : " .. tostring(err))
local favs = CraftFavsDB.chars["Élandre-Royaume"].profs[197].favs
eq(#favs, 2, "favori secret ignore")
eq(favs[1].name, "Slot secret", "tri")
eq(favs[1].unread, true, "emplacement secret signale")
eq(#favs[1].reagents, 1, "composant lisible garde")
eq(favs[2].unread, true, "liste secrete signalee")

-- globales creees par l addon
local extra = {}
for k in pairs(_G) do
    if not before[k] then extra[#extra + 1] = k end
end
table.sort(extra)
eq(table.concat(extra, ","), "CraftFavsDB,SLASH_CRAFTFAVS1,SLASH_CRAFTFAVS2", "globales de l addon")
