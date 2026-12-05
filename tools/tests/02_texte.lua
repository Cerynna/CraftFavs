-- Texte Discord : forme exacte, echappement, total, decoupage a 2000 caracteres
LOCALE = "frFR"
local ns = LoadAddon("CraftFavs")
FireEvent("ADDON_LOADED", "CraftFavs")
FireEvent("PLAYER_LOGIN")

ITEMS[2319], ITEMS[2321], ITEMS[4305], ITEMS[4234], ITEMS[4232], ITEMS[2589], ITEMS[2320] =
    "Cuir moyen", "Bobine de fil raffiné", "Bois simple", "Cuir épais", "Peau robuste", "Étoffe de lin", "Fil grossier"

local function open(prof, recipes)
    FAKE.prof, FAKE.recipes = prof, recipes
    FireEvent("TRADE_SKILL_SHOW")
    RunTimers()
end

open({ id = 165, name = "Travail du cuir", rank = 300, max = 300 }, {
    { id = 1001, name = "Râtelier de tannage", favorite = true, reagents = { { 2319, 5 }, { 2321, 3 }, { 4305, 2 } } },
    { id = 1003, name = "Peau robuste traitée", favorite = true, qmin = 2, reagents = { { 4232, 1 } } },
    { id = 1004, name = "Cape de givre", favorite = true, learned = false, reagents = { { 4234, 2 } } },
    { id = 1005, name = "Écharpe", favorite = true, reagents = {} },
    { id = 1007, name = "Ceinture", favorite = true, qmin = 1, qmax = 3, reagents = { { 2319, 2 } } },
})
open({ id = 197, name = "Couture", rank = 150, max = 300 }, {
    { id = 2001, name = "Chemise en lin", favorite = true, reagents = { { 2589, 2 }, { 2320, 1 } } },
})

local c = ns.Char()
local msgs = ns.Build(c, { prof = 165, total = false, limit = 2000 })
eq(#msgs, 1, "un seul message")
local expected = table.concat({
    "# Favoris de Élandre",
    "## Travail du cuir (300/300)",
    "**Cape de givre** *(pas encore apprise)*",
    "- 2 × Cuir épais",
    "",
    "**Ceinture** (×1-3)",
    "- 2 × Cuir moyen",
    "",
    "**Écharpe**",
    "- *aucun composant*",
    "",
    "**Peau robuste traitée** (×2)",
    "- 1 × Peau robuste",
    "",
    "**Râtelier de tannage**",
    "- 5 × Cuir moyen",
    "- 3 × Bobine de fil raffiné",
    "- 2 × Bois simple",
}, "\n")
eq(msgs[1], expected, "texte d un metier")

-- tous les metiers + total
msgs = ns.Build(c, { prof = "all", total = true, limit = 2000 })
eq(#msgs, 1, "tous : un message")
local all = msgs[1]
check(all:find("## Couture (150/300)\n**Chemise en lin**", 1, true), "Couture avant Travail du cuir")
check(all:find("- 3 × Bobine de fil raffiné\n\n## Travail du cuir", 1, true) == nil, "ordre des metiers")
check(all:find("- 1 × Fil grossier\n\n## Travail du cuir (300/300)\n", 1, true), "ligne vide avant un metier")
local total = all:match("## Total des composants\n(.*)$")
check(total ~= nil, "section total")
eq(total, table.concat({
    "- 3 × Bobine de fil raffiné",
    "- 2 × Bois simple",
    "- 2 × Cuir épais",
    "- 7 × Cuir moyen",
    "- 2 × Étoffe de lin",
    "- 1 × Fil grossier",
    "- 1 × Peau robuste",
}, "\n"), "total des composants")
writefile("tools/out/exemple.md", all .. "\n")

-- rien a montrer
eq(#ns.Build(c, { prof = 999, limit = 2000 }), 0, "metier inconnu : aucun message")
eq(#ns.Build({ name = "X", profs = {} }, { prof = "all" }), 0, "aucun favori : aucun message")

-- echappement de la mise en forme Discord
open({ id = 202, name = "Ingé_nierie", rank = 1, max = 0 }, {
    { id = 4001, name = "Bombe *grosse* _x_ ~~y~~ `z`", favorite = true, reagents = { { 2589, 1 } } },
})
msgs = ns.Build(ns.Char(), { prof = 202, limit = 2000 })
check(msgs[1]:find("## Ingé\\_nierie\n", 1, true), "titre echappe, rang 1/0 omis")
check(msgs[1]:find("**Bombe \\*grosse\\* \\_x\\_ \\~\\~y\\~\\~ \\`z\\`**", 1, true), "nom echappe")

-- objet pas encore connu : nom provisoire, demande au serveur
UNCACHED[7777] = true
ITEMS[7777] = "Perle noire"
open({ id = 755, name = "Joaillerie", rank = 50, max = 75 }, {
    { id = 5001, name = "Bague", favorite = true, reagents = { { 7777, 1 } } },
})
check(REQUESTED[7777], "nom demande au serveur")
msgs = ns.Build(ns.Char(), { prof = 755, limit = 2000 })
check(msgs[1]:find("- 1 × item:7777", 1, true), "nom provisoire")
UNCACHED[7777] = nil
FireEvent("GET_ITEM_INFO_RECEIVED", 7777, true)
RunTimers()
msgs = ns.Build(ns.Char(), { prof = 755, limit = 2000 })
check(msgs[1]:find("- 1 × Perle noire", 1, true), "nom recu")

-- decoupage : 60 recettes longues
ITEMS[8001], ITEMS[8002], ITEMS[8003], ITEMS[8004] =
    "Barre de vrai-argent étincelant", "Pierre à aiguiser énorme", "Flux élémentaire ardent", "Essence de terre vivante"
local many = {}
for i = 1, 60 do
    many[i] = { id = 6000 + i, name = ("Recette numéro %02d au nom assez long"):format(i), favorite = true,
                reagents = { { 8001, i }, { 8002, 2 }, { 8003, 3 }, { 8004, 1 } } }
end
open({ id = 164, name = "Forge", rank = 300, max = 300 }, many)
msgs = ns.Build(ns.Char(), { prof = 164, total = true, limit = 2000 })
check(#msgs >= 5, "plusieurs messages (" .. #msgs .. ")")
local seen, maxLen = 0, 0
for i, m in ipairs(msgs) do
    local n = ns.ULen(m)
    if n > maxLen then maxLen = n end
    check(n <= 2000, ("message %d : %d caracteres"):format(i, n))
    check(not m:find("\n$") and not m:find("^\n"), "pas de ligne vide en bord, message " .. i)
    local lastLine = m:match("([^\n]*)$")
    check(not lastLine:match("^#"), "pas de titre seul en fin, message " .. i)
    if i == 1 then
        check(m:find("^# Favoris de Élandre\n## Forge %(300/300%)\n%*%*"), "debut du premier message")
    else
        check(m:find("^## Forge %(suite%)\n") or m:find("^## Total des composants"), "titre repris, message " .. i)
    end
    for _ in m:gmatch("%*%*Recette numéro") do seen = seen + 1 end
end
eq(seen, 60, "chaque recette une seule fois")
check(maxLen > 1700, "messages bien remplis (" .. maxLen .. ")")
check(msgs[#msgs]:find("- 1830 × Barre de vrai%-argent étincelant"), "total sur 60 recettes")

-- limite basse : le total coupe reprend son titre
msgs = ns.Build(ns.Char(), { prof = 755, total = true, limit = 60 })
for i = 2, #msgs do
    check(msgs[i]:find("^## "), "titre en tete du message " .. i .. " : " .. msgs[i])
end

-- longueur en caracteres (UTF-8)
eq(ns.ULen("é×ü"), 3, "ULen compte les caracteres")
eq(ns.ULen("收藏"), 2, "ULen sur du chinois")
