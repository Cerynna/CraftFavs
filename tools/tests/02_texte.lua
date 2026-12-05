-- Texte Discord : forme exacte, emojis, pastilles, echappement, total, decoupage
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

QUALITY[51007] = 4
open({ id = 165, name = "Travail du cuir", rank = 300, max = 300 }, {
    { id = 1001, name = "Râtelier de tannage", favorite = true, reagents = { { 2319, 5 }, { 2321, 3 }, { 4305, 2 } } },
    { id = 1003, name = "Peau robuste traitée", favorite = true, qmin = 2, reagents = { { 4232, 1 } } },
    { id = 1004, name = "Cape de givre", favorite = true, learned = false, reagents = { { 4234, 2 } } },
    { id = 1005, name = "Écharpe", favorite = true, noItem = true, reagents = {} },
    { id = 1007, name = "Ceinture", favorite = true, qmin = 1, qmax = 3, reagents = { { 2319, 2 } } },
})
open({ id = 197, name = "Couture", rank = 150, max = 300 }, {
    { id = 2001, name = "Chemise en lin", favorite = true, reagents = { { 2589, 2 }, { 2320, 1 } } },
})

local c = ns.Char()
local msgs = ns.Build(c, { prof = 165, total = false, limit = 2000 })
eq(#msgs, 1, "un seul message")
local leather = table.concat({
    "## :hiking_boot: Travail du cuir `300/300`",
    ":lock: **Cape de givre** · *pas encore apprise*",
    "> **2** Cuir épais",
    ":purple_circle: **Ceinture** ×1-3",
    "> **2** Cuir moyen",
    ":yellow_circle: **Écharpe**",
    "> *aucun composant*",
    ":white_circle: **Peau robuste traitée** ×2",
    "> **1** Peau robuste",
    ":white_circle: **Râtelier de tannage**",
    "> **5** Cuir moyen · **3** Bobine de fil raffiné · **2** Bois simple",
}, "\n")
eq(msgs[1], leather, "texte d un metier")
check(not msgs[1]:find("Favoris de", 1, true), "plus de titre au nom du personnage")
check(not msgs[1]:find("\n\n", 1, true), "aucune ligne vide")

-- tous les metiers + total
msgs = ns.Build(c, { prof = "all", total = true, limit = 2000 })
eq(#msgs, 1, "tous : un message")
eq(msgs[1], table.concat({
    "## :thread: Couture `150/300`",
    ":white_circle: **Chemise en lin**",
    "> **2** Étoffe de lin · **1** Fil grossier",
    leather,
    "## :shopping_cart: Total des composants",
    "> **3** Bobine de fil raffiné · **2** Bois simple · **2** Cuir épais · **7** Cuir moyen · **2** Étoffe de lin · **1** Fil grossier · **1** Peau robuste",
}, "\n"), "tous les metiers et total")
writefile("tools/out/exemple.md", msgs[1] .. "\n")

-- rien a montrer
eq(#ns.Build(c, { prof = 999, limit = 2000 }), 0, "metier inconnu : aucun message")
eq(#ns.Build({ name = "X", profs = {} }, { prof = "all" }), 0, "aucun favori : aucun message")

-- emoji : identifiant inconnu -> metier du meme nom dans le livre, sinon repli
FAKE.book = { { name = "Couture", line = 197 }, { name = "Herboristerie", line = 182 } }
open({ id = 70001, name = "Couture", rank = 10, max = 75 }, {
    { id = 7001, name = "Bandeau", favorite = true, reagents = { { 2589, 1 } } },
})
eq(CraftFavsDB.chars["Élandre-Royaume"].profs[70001].line, 197, "ligne trouvee par le nom")
msgs = ns.Build(ns.Char(), { prof = 70001, limit = 2000 })
check(msgs[1]:find("^## :thread: Couture `10/75`\n"), "emoji par le livre : " .. msgs[1])
open({ id = 70002, name = "Métier mystère", rank = 5, max = 10 }, {
    { id = 7002, name = "Truc", favorite = true, reagents = { { 2589, 1 } } },
})
msgs = ns.Build(ns.Char(), { prof = 70002, limit = 2000 })
check(msgs[1]:find("^## :tools: Métier mystère `5/10`\n"), "emoji de repli")
-- ancien releve sans ligne enregistree : relue a l export
CraftFavsDB.chars["Élandre-Royaume"].profs[70001].line = nil
msgs = ns.Build(ns.Char(), { prof = 70001, limit = 2000 })
check(msgs[1]:find("^## :thread: "), "ligne relue pour un ancien releve")
for line, emoji in pairs({ [164] = ":hammer:", [202] = ":gear:", [171] = ":alembic:", [333] = ":sparkles:",
    [185] = ":cooking:", [129] = ":adhesive_bandage:", [186] = ":pick:", [755] = ":gem:" }) do
    eq(ns.PROF_EMOJI[line], emoji, "emoji de la ligne " .. line)
end

-- pastilles de qualite
QUALITY[60000], QUALITY[60001], QUALITY[60002], QUALITY[60003], QUALITY[60004], QUALITY[60005], QUALITY[60006] =
    0, 1, 2, 3, 4, 5, 7
local qr = {}
for q = 0, 6 do qr[#qr + 1] = { id = 8100 + q, name = "Q" .. q, favorite = true, out = 60000 + q, reagents = { { 2589, 1 } } } end
open({ id = 171, name = "Alchimie", rank = 1, max = 300 }, qr)
msgs = ns.Build(ns.Char(), { prof = 171, limit = 2000 })
local dots = {}
for d in msgs[1]:gmatch("\n(:[%w_]+:) %*%*Q%d") do dots[#dots + 1] = d end
eq(table.concat(dots, " "), ":black_circle: :white_circle: :green_circle: :blue_circle: :purple_circle: :orange_circle: :orange_circle:",
    "pastilles par qualite")

-- qualite pas encore connue : pastille d attente, puis la vraie
UNCACHED[61000] = true
QUALITY[61000] = 3
open({ id = 186, name = "Minage", rank = 1, max = 300 }, {
    { id = 8200, name = "Barre", favorite = true, out = 61000, reagents = { { 2589, 1 } } },
})
msgs = ns.Build(ns.Char(), { prof = 186, limit = 2000 })
check(msgs[1]:find(":radio_button: **Barre**", 1, true), "pastille d attente")
eq(REQUESTED[61000], 1, "objet fabrique demande une fois")
ns.Build(ns.Char(), { prof = 186, limit = 2000 })
eq(REQUESTED[61000], 1, "pas de nouvelle demande")
UNCACHED[61000] = nil
FireEvent("GET_ITEM_INFO_RECEIVED", 61000, true)
RunTimers()
msgs = ns.Build(ns.Char(), { prof = 186, limit = 2000 })
check(msgs[1]:find(":blue_circle: **Barre**", 1, true), "vraie pastille apres reception")

-- objet qui ne vient jamais : pas de boucle demande / reponse
UNCACHED[62000] = true
open({ id = 182, name = "Herboristerie", rank = 1, max = 300 }, {
    { id = 8300, name = "Rien", favorite = true, out = 62000, reagents = { { 2589, 1 } } },
})
FireEvent("GET_ITEM_INFO_RECEIVED", 62000, false)
RunTimers()
FireEvent("GET_ITEM_INFO_RECEIVED", 62000, false)
RunTimers()
eq(REQUESTED[62000], 1, "une seule demande pour un objet introuvable")

-- echappement et codes de WoW dans les noms
open({ id = 202, name = "Ingé_nierie", rank = 1, max = 0 }, {
    { id = 4001, name = "Bombe *grosse* _x_ ~~y~~ `z`", favorite = true, reagents = { { 2589, 1 } } },
    { id = 4002, name = "|cffa335eeÉpée|r |Hitem:1|h[Lame]|h", favorite = true, reagents = { { 2589, 1 } } },
})
msgs = ns.Build(ns.Char(), { prof = 202, limit = 2000 })
check(msgs[1]:find("^## :gear: Ingé\\_nierie\n"), "titre echappe, rang 1/0 omis")
check(msgs[1]:find("**Bombe \\*grosse\\* \\_x\\_ \\~\\~y\\~\\~ \\`z\\`**", 1, true), "nom echappe")
check(msgs[1]:find("**Épée [Lame]**", 1, true), "codes de WoW retires")
check(not msgs[1]:find("|", 1, true), "aucun |")

-- objet pas encore connu : nom provisoire, demande au serveur
UNCACHED[7777] = true
ITEMS[7777] = "Perle noire"
open({ id = 755, name = "Joaillerie", rank = 50, max = 75 }, {
    { id = 5001, name = "Bague", favorite = true, reagents = { { 7777, 1 } } },
})
check(REQUESTED[7777], "nom demande au serveur")
msgs = ns.Build(ns.Char(), { prof = 755, limit = 2000 })
check(msgs[1]:find("> **1** *item:7777*", 1, true), "nom provisoire")
UNCACHED[7777] = nil
FireEvent("GET_ITEM_INFO_RECEIVED", 7777, true)
RunTimers()
msgs = ns.Build(ns.Char(), { prof = 755, limit = 2000 })
check(msgs[1]:find("> **1** Perle noire", 1, true), "nom recu")

-- composants illisibles
open({ id = 333, name = "Enchantement", rank = 1, max = 300 }, {
    { id = 9001, name = "Partiel", favorite = true, noItem = true, reagents = { { 2589, 1 }, SECRET } },
    { id = 9002, name = "Illisible", favorite = true, noItem = true, secretSlots = true },
})
msgs = ns.Build(ns.Char(), { prof = 333, limit = 2000 })
check(msgs[1]:find(":yellow_circle: **Illisible**\n> *composants incomplets*", 1, true), "liste illisible")
check(msgs[1]:find(":yellow_circle: **Partiel**\n> **1** Étoffe de lin · *composants incomplets*", 1, true), "liste partielle")

-- decoupage : 60 recettes longues, 40 composants differents au total
local many = {}
for i = 1, 60 do
    local a, b = 9000 + (i % 40), 9000 + ((i + 7) % 40)
    ITEMS[a] = ("Composant étincelant numéro %02d"):format(a - 9000)
    ITEMS[b] = ("Composant étincelant numéro %02d"):format(b - 9000)
    many[i] = { id = 6000 + i, name = ("Recette numéro %02d au nom assez long"):format(i), favorite = true,
                reagents = { { a, i }, { b, 2 }, { 2589, 3 }, { 2320, 1 } } }
end
open({ id = 164, name = "Forge", rank = 300, max = 300 }, many)
msgs = ns.Build(ns.Char(), { prof = 164, total = true, limit = 2000 })
check(#msgs >= 4, "plusieurs messages (" .. #msgs .. ")")
local seen, maxLen, totalLines = 0, 0, 0
for i, m in ipairs(msgs) do
    local n = ns.ULen(m)
    if n > maxLen then maxLen = n end
    check(n <= 2000, ("message %d : %d caracteres"):format(i, n))
    check(not m:find("\n\n", 1, true) and not m:find("\n$"), "aucune ligne vide, message " .. i)
    check(not m:match("([^\n]*)$"):match("^##"), "pas de titre seul en fin, message " .. i)
    if i == 1 then
        check(m:find("^## :hammer: Forge `300/300`\n:white_circle: %*%*"), "debut du premier message")
    else
        check(m:find("^## :hammer: Forge %*%(suite%)%*\n") or m:find("^## :shopping_cart: Total des composants"),
            "titre repris, message " .. i .. " : " .. m:sub(1, 60))
    end
    -- une recette n est jamais coupee de sa ligne de composants
    local lines = {}
    for l in (m .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = l end
    for k, l in ipairs(lines) do
        if l:find("^:white_circle: ") then
            check(lines[k + 1] and lines[k + 1]:find("^> "), "composants sous la recette, message " .. i)
        end
        if l:find("^> ") and not (lines[k - 1] or ""):find("^:white_circle: ") then
            totalLines = totalLines + 1
            check((lines[k - 1] or ""):find("^## :shopping_cart:") or (lines[k - 1] or ""):find("^> "),
                "ligne de citation orpheline, message " .. i)
        end
    end
    for _ in m:gmatch("%*%*Recette numéro") do seen = seen + 1 end
end
eq(seen, 60, "chaque recette une seule fois")
check(maxLen > 1700, "messages bien remplis (" .. maxLen .. ")")
check(totalLines >= 2, "total sur plusieurs lignes de citation (" .. totalLines .. ")")
local last = msgs[#msgs]
check(last:find("**1830** Étoffe de lin", 1, true) == nil and last:find("**180** Étoffe de lin", 1, true),
    "total : 60 x 3 Étoffe de lin")

-- limite basse : chaque message reprend un titre
msgs = ns.Build(ns.Char(), { prof = 755, total = true, limit = 70 })
check(#msgs >= 2, "limite basse : plusieurs messages")
for i = 2, #msgs do
    check(msgs[i]:find("^## "), "titre en tete du message " .. i .. " : " .. msgs[i])
end

-- longueur en caracteres (UTF-8)
eq(ns.ULen("é×ü·"), 4, "ULen compte les caracteres")
eq(ns.ULen("收藏"), 2, "ULen sur du chinois")
