-- Fenetre /favs et bouton sur la fenetre des metiers
LOCALE = "frFR"
local ns = LoadAddon("CraftFavs")
FireEvent("ADDON_LOADED", "CraftFavs")
FireEvent("PLAYER_LOGIN")

-- fenetre vide
SlashCmdList.CRAFTFAVS("")
local win = CraftFavsFrame
check(win and win:IsShown(), "/favs ouvre la fenetre")
eq(win.edit:GetText(), "", "aucun texte sans favori")
check(win.empty:IsShown(), "message 'aucun favori'")
eq(win.empty:GetText(), "Aucun favori enregistré. Ouvre un métier et mets des recettes en favori (étoile).", "texte vide")
SlashCmdList.CRAFTFAVS("")
check(not win:IsShown(), "/favs referme")

-- deux metiers, le second assez long pour deux messages
ITEMS[2319], ITEMS[2589] = "Cuir moyen", "Étoffe de lin"
FAKE.prof = { id = 165, name = "Travail du cuir", rank = 300, max = 300 }
FAKE.recipes = {}
for i = 1, 40 do
    FAKE.recipes[i] = { id = 1000 + i, name = ("Objet de cuir numéro %02d"):format(i), favorite = true,
                        reagents = { { 2319, i }, { 2589, 2 } } }
end

-- la fenetre des metiers de Blizzard s ouvre (chargee a la demande)
FireEvent("TRADE_SKILL_SHOW")
ProfessionsFrame = CreateFrame("Frame", "ProfessionsFrame", UIParent)
ProfessionsFrame:SetFrameStrata("MEDIUM")
FireEvent("ADDON_LOADED", "Blizzard_Professions")
RunTimers()

-- notre bouton : le seul enfant d UIParent ancre sur ProfessionsFrame
local btn = ns._pfButton
check(btn ~= nil, "bouton cree")
if btn then
    check(btn:IsShown(), "bouton montre a TRADE_SKILL_SHOW")
    eq(btn:GetFrameStrata(), "HIGH", "strate juste au-dessus de la fenetre de Blizzard")
    eq(btn.__parent, UIParent, "bouton enfant d UIParent")
    eq(btn.__points[1][2], ProfessionsFrame, "bouton ancre sur ProfessionsFrame")
    btn:Click()
    check(win:IsShown(), "le bouton ouvre la fenetre")
end

local c = CraftFavsDB.chars["Élandre-Royaume"]
eq(#c.profs[165].favs, 40, "releve fait")
check(win.edit:HasFocus(), "texte pret a copier (focus)")
check(win.edit.__highlight, "texte selectionne")
check(win.page:GetText():find("^Message 1/%d$"), "pagination : " .. tostring(win.page:GetText()))
check(win.prev:IsShown() and not win.prev:IsEnabled(), "precedent grise sur le message 1")
check(win.next:IsEnabled(), "suivant actif")
local first = win.edit:GetText()
check(first:find("^## :hiking_boot: Travail du cuir `300/300`\n"), "message 1 affiche")
check(win.count:GetText():find("^%d+ / 2000 caractères$"), "compteur : " .. tostring(win.count:GetText()))

win.next:Click()
local second = win.edit:GetText()
check(second ~= first and second:find("^## :hiking_boot: Travail du cuir %*%(suite%)%*\n"), "message 2 affiche")
check(win.prev:IsEnabled(), "precedent actif sur le message 2")
win.prev:Click()
eq(win.edit:GetText(), first, "retour au message 1")

-- lecture seule
win.edit:Type("abc")
eq(win.edit:GetText(), first, "la frappe est annulee")

-- un second metier, puis choix dans la liste deroulante
FAKE.prof = { id = 197, name = "Couture", rank = 150, max = 300 }
FAKE.recipes = { { id = 2001, name = "Chemise en lin", favorite = true, reagents = { { 2589, 2 } } } }
FireEvent("TRADE_SKILL_LIST_UPDATE")
RunTimers()
local items = win.drop.items
eq(#items, 3, "liste : tous + 2 metiers")
eq(items[1].text, "Tous les métiers", "entree 'tous'")
eq(items[2].text, "Couture (1)", "entree Couture")
eq(items[3].text, "Travail du cuir (40)", "entree Travail du cuir")
win.drop:Click()
check(win.drop.list:IsShown(), "liste ouverte")
win.drop.list.rows[2]:Click()
check(not win.drop.list:IsShown(), "liste refermee")
eq(CraftFavsDB.opts.prof, 197, "metier choisi garde")
eq(win.drop.text:GetText(), "Couture (1)", "libelle de la liste")
eq(win.edit:GetText(), "## :thread: Couture `150/300`\n:white_circle: **Chemise en lin**\n> **2** Étoffe de lin",
    "texte de Couture")
check(not win.prev:IsShown() and not win.next:IsShown(), "pas de pagination pour un message")

win.total:Click()
eq(CraftFavsDB.opts.total, true, "case total")
check(win.edit:GetText():find("\n## :shopping_cart: Total des composants\n> %*%*2%*%* Étoffe de lin$"), "total affiche")
win.total:Click()
eq(CraftFavsDB.opts.total, false, "case total decochee")

-- un favori change pendant que la fenetre est ouverte
FAKE.recipes[2] = { id = 2002, name = "Bottes", favorite = true, reagents = { { 2589, 3 } } }
FireEvent("TRADE_SKILL_FAVORITES_CHANGED", true, 2002)
RunTimers()
check(win.edit:GetText():find("**Bottes**", 1, true), "fenetre mise a jour")
eq(win.drop.text:GetText(), "Couture (2)", "compte mis a jour")

-- Echap ferme
Fire(win.edit, "OnEscapePressed")
check(not win:IsShown(), "Echap ferme la fenetre")
check(not win.edit:HasFocus(), "focus rendu")

-- fermeture du metier : le bouton se cache
FireEvent("TRADE_SKILL_CLOSE")
check(not btn:IsShown(), "bouton cache a TRADE_SKILL_CLOSE")
FireEvent("TRADE_SKILL_SHOW")
RunTimers()
check(btn:IsShown(), "bouton remontre")
ProfessionsFrame:Hide()
Fire(btn, "OnUpdate", 0.3)
check(not btn:IsShown(), "bouton cache quand la fenetre de Blizzard disparait")
