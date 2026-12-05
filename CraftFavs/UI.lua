--[[--------------------------------------------------------------------------
    CraftFavs - interface

    - Fenetre "Favoris pour Discord" (/favs) : liste deroulante du metier
      (tous ou un seul), case "Total des composants", zone de texte du
      message (deja selectionne : Ctrl+C), message precedent / suivant quand
      le texte depasse la limite de Discord, compteur de caracteres.
    - Bouton "Discord" pose sur la fenetre des metiers de Blizzard
      (ProfessionsFrame) : notre cadre, enfant d UIParent, seulement ancre
      sur celui de Blizzard, dans la strate juste au-dessus ; montre a
      TRADE_SKILL_SHOW, cache a TRADE_SKILL_CLOSE ou quand la fenetre de
      Blizzard n est plus visible.
    Nos propres cadres, sans modele Blizzard ; aucun crochet.
----------------------------------------------------------------------------]]

local _, ns = ...
local L = ns.L

local COL = {
    bg      = { 0.05, 0.05, 0.07, 0.97 },
    bar     = { 0.09, 0.09, 0.12, 1 },
    field   = { 0.02, 0.02, 0.03, 1 },
    border  = { 0.27, 0.27, 0.32, 1 },
    btn     = { 0.15, 0.15, 0.19, 1 },
    blurple = { 0.345, 0.396, 0.949, 1 },
}

---------------------------------------------------------------------------
-- Briques
---------------------------------------------------------------------------

local function Fill(f, c, layer)
    local t = f:CreateTexture(nil, layer or "BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
    return t
end

local function Border(f, c)
    c = c or COL.border
    local function edge(p1, p2, w, h)
        local t = f:CreateTexture(nil, "BORDER")
        t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
        t:SetPoint(p1)
        t:SetPoint(p2)
        if w then t:SetWidth(w) else t:SetHeight(h) end
    end
    edge("TOPLEFT", "TOPRIGHT", nil, 1)
    edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
    edge("TOPLEFT", "BOTTOMLEFT", 1, nil)
    edge("TOPRIGHT", "BOTTOMRIGHT", 1, nil)
end

local function Text(parent, font)
    return parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
end

-- cadre (de Blizzard ou non) visible, en lecture protegee
local function Visible(f)
    if type(f) ~= "table" or not f.IsVisible then return false end
    local ok, v = pcall(f.IsVisible, f)
    return ok and ns.yes(v)
end

local function Tip(f, title, line)
    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(title, 1, 1, 1)
        if line then GameTooltip:AddLine(line, 0.85, 0.85, 0.85, true) end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Button(parent, w, h, label, color)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    Fill(b, color or COL.btn)
    Border(b)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.12)
    b.label = Text(b)
    b.label:SetPoint("TOPLEFT", 4, 0)
    b.label:SetPoint("BOTTOMRIGHT", -4, 0)
    b.label:SetText(label or "")
    b:SetScript("OnEnable", function(self) self.label:SetTextColor(1, 1, 1) end)
    b:SetScript("OnDisable", function(self) self.label:SetTextColor(0.4, 0.4, 0.4) end)
    return b
end

local function Check(parent, label, onToggle)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(16, 16)
    Fill(b, COL.field)
    Border(b)
    b.mark = b:CreateTexture(nil, "ARTWORK")
    b.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    b.mark:SetPoint("TOPLEFT", -4, 4)
    b.mark:SetPoint("BOTTOMRIGHT", 4, -4)
    b.label = Text(b)
    b.label:SetSize(200, 16)
    b.label:SetPoint("LEFT", b, "RIGHT", 6, 0)
    b.label:SetJustifyH("LEFT")
    b.label:SetText(label)
    local w = b.label:GetStringWidth()
    if type(w) ~= "number" or w < 1 then w = 160 end
    b:SetHitRectInsets(0, -(w + 8), 0, 0)
    function b:SetChecked(v)
        self.checked = v and true or false
        self.mark:SetShown(self.checked)
    end
    b:SetScript("OnClick", function(self)
        self:SetChecked(not self.checked)
        onToggle(self.checked)
    end)
    b:SetChecked(false)
    return b
end

-- liste deroulante : bouton avec fleche, liste sous le bouton
local function Dropdown(parent, w, onPick)
    local d = CreateFrame("Button", nil, parent)
    d:SetSize(w, 22)
    Fill(d, COL.field)
    Border(d)
    local hl = d:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.06)
    d.text = Text(d)
    d.text:SetPoint("TOPLEFT", 8, 0)
    d.text:SetPoint("BOTTOMRIGHT", -24, 0)
    d.text:SetJustifyH("LEFT")
    local arrow = d:CreateTexture(nil, "ARTWORK")
    arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    arrow:SetSize(14, 14)
    arrow:SetPoint("RIGHT", -5, -3)

    local list = CreateFrame("Frame", nil, d)
    list:SetFrameStrata("FULLSCREEN_DIALOG")
    list:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -2)
    list:SetPoint("TOPRIGHT", d, "BOTTOMRIGHT", 0, -2)
    list:SetHeight(22)
    Fill(list, COL.bar)
    Border(list)
    list:Hide()
    list.rows = {}
    d.list = list

    function d:SetValue(v)
        self.value = v
        self.text:SetText("")
        for i, it in ipairs(self.items or {}) do
            local row = list.rows[i]
            if it.value == v then
                self.text:SetText(it.text)
                if row then row.text:SetTextColor(1, 0.82, 0) end
            elseif row then
                row.text:SetTextColor(1, 1, 1)
            end
        end
    end

    function d:SetItems(items, value)
        self.items = items
        for i, it in ipairs(items) do
            local row = list.rows[i]
            if not row then
                row = CreateFrame("Button", nil, list)
                row:SetHeight(20)
                row:SetPoint("TOPLEFT", 1, -1 - (i - 1) * 20)
                row:SetPoint("TOPRIGHT", -1, -1 - (i - 1) * 20)
                local h = row:CreateTexture(nil, "HIGHLIGHT")
                h:SetAllPoints()
                h:SetColorTexture(1, 1, 1, 0.1)
                row.text = Text(row)
                row.text:SetPoint("TOPLEFT", 8, 0)
                row.text:SetPoint("BOTTOMRIGHT", -8, 0)
                row.text:SetJustifyH("LEFT")
                row:SetScript("OnClick", function(self)
                    list:Hide()
                    d:SetValue(self.value)
                    onPick(self.value)
                end)
                list.rows[i] = row
            end
            row.value = it.value
            row.text:SetText(it.text)
            row:Show()
        end
        for i = #items + 1, #list.rows do list.rows[i]:Hide() end
        list:SetHeight(#items * 20 + 2)
        self:SetValue(value)
    end

    d:SetScript("OnClick", function() list:SetShown(not list:IsShown()) end)
    d:SetScript("OnHide", function() list:Hide() end)
    return d
end

---------------------------------------------------------------------------
-- Fenetre
---------------------------------------------------------------------------

local win
local msgs, page, shown = {}, 1, ""

local function ShowPage()
    local n = #msgs
    local m = msgs[page] or ""
    shown = m
    win.edit:SetText(m)
    win.edit:SetCursorPosition(0)
    win.scroll:SetVerticalScroll(0)
    if win.edit:HasFocus() then win.edit:HighlightText() end
    win.empty:SetShown(n == 0)
    win.page:SetText(n > 1 and L.MSG:format(page, n) or "")
    win.prev:SetShown(n > 1)
    win.next:SetShown(n > 1)
    win.prev:SetEnabled(page > 1)
    win.next:SetEnabled(page < n)
    local limit = ns.Opts().limit
    local len = ns.ULen(m)
    win.count:SetText(n > 0 and L.CHARS:format(len, limit) or "")
    if len > limit then
        win.count:SetTextColor(1, 0.35, 0.35)
    else
        win.count:SetTextColor(0.6, 0.6, 0.6)
    end
end

function ns.Refresh()
    if not win or not win:IsShown() or not ns.DB() then return end
    local c = ns.Char()
    local o = ns.Opts()
    local items = { { value = "all", text = L.PROF_ALL } }
    local valid = (o.prof == "all")
    for _, e in ipairs(ns.SortedProfs(c)) do
        items[#items + 1] = { value = e.key, text = ("%s (%d)"):format(e.p.name or "?", #e.p.favs) }
        if e.key == o.prof then valid = true end
    end
    if not valid then o.prof = "all" end
    win.drop:SetItems(items, o.prof)
    win.total:SetChecked(o.total)
    msgs = ns.Build(c, o)
    if page > #msgs then page = #msgs end
    if page < 1 then page = 1 end
    ShowPage()
end
ns.Changed = ns.Refresh

local function SavePos()
    local point, _, rel, x, y = win:GetPoint(1)
    if point then ns.DB().pos = { point, rel, x, y } end
end

local function Create()
    win = CreateFrame("Frame", "CraftFavsFrame", UIParent)
    win:SetSize(560, 470)
    win:SetFrameStrata("DIALOG")
    win:SetToplevel(true)
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    local pos = ns.DB().pos
    if type(pos) == "table" and pos[1] then
        win:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
    else
        win:SetPoint("CENTER")
    end
    Fill(win, COL.bg)
    Border(win)
    win:Hide()

    -- barre de titre (on y deplace la fenetre)
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    bar:SetHeight(28)
    Fill(bar, COL.bar)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() win:StartMoving() end)
    bar:SetScript("OnDragStop", function()
        win:StopMovingOrSizing()
        if win.SetUserPlaced then win:SetUserPlaced(false) end
        SavePos()
    end)
    local accent = bar:CreateTexture(nil, "ARTWORK")
    accent:SetPoint("BOTTOMLEFT")
    accent:SetPoint("BOTTOMRIGHT")
    accent:SetHeight(2)
    accent:SetColorTexture(COL.blurple[1], COL.blurple[2], COL.blurple[3], 1)
    local title = Text(bar, "GameFontNormal")
    title:SetPoint("TOPLEFT", 10, 0)
    title:SetPoint("BOTTOMRIGHT", -36, 0)
    title:SetJustifyH("LEFT")
    title:SetText(L.TITLE)

    local close = Button(bar, 22, 20, "X")
    close:SetPoint("RIGHT", -4, 0)
    close:SetScript("OnClick", function() win:Hide() end)

    -- metier et total
    local profLabel = Text(win, "GameFontNormalSmall")
    profLabel:SetSize(90, 22)
    profLabel:SetPoint("TOPLEFT", 12, -40)
    profLabel:SetJustifyH("LEFT")
    profLabel:SetText(L.PROF)
    win.drop = Dropdown(win, 230, function(v)
        ns.Opts().prof = v
        page = 1
        ns.Refresh()
    end)
    win.drop:SetPoint("LEFT", profLabel, "RIGHT", 4, 0)
    win.total = Check(win, L.TOTAL, function(v)
        ns.Opts().total = v
        ns.Refresh()
    end)
    win.total:SetPoint("LEFT", win.drop, "RIGHT", 16, 0)

    -- zone de texte
    local box = CreateFrame("Button", nil, win)
    box:SetPoint("TOPLEFT", 12, -72)
    box:SetPoint("BOTTOMRIGHT", -12, 64)
    Fill(box, COL.field)
    Border(box)

    local scroll = CreateFrame("ScrollFrame", nil, box)
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -8, 8)
    scroll:EnableMouseWheel(true)
    win.scroll = scroll

    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(0)
    edit:SetFontObject(ChatFontNormal)
    edit:SetWidth(520)
    edit:SetHeight(300)
    scroll:SetScrollChild(edit)
    win.edit = edit

    local function clampScroll(v)
        local range = scroll:GetVerticalScrollRange() or 0
        if v > range then v = range end
        if v < 0 then v = 0 end
        scroll:SetVerticalScroll(v)
    end
    scroll:SetScript("OnMouseWheel", function(self, delta)
        clampScroll(self:GetVerticalScroll() - delta * 40)
    end)
    scroll:SetScript("OnSizeChanged", function(self, w)
        if type(w) == "number" and w > 0 then edit:SetWidth(w) end
    end)
    -- le curseur reste visible quand on se deplace au clavier
    edit:SetScript("OnCursorChanged", function(_, _, y, _, h)
        if type(y) ~= "number" or type(h) ~= "number" then return end
        y = -y
        local top, height = scroll:GetVerticalScroll(), scroll:GetHeight()
        if y < top then
            clampScroll(y)
        elseif y + h > top + height then
            clampScroll(y + h - height)
        end
    end)
    -- lecture seule : toute frappe remet le message
    edit:SetScript("OnTextChanged", function(self, user)
        if user then
            self:SetText(shown)
            self:HighlightText()
        end
    end)
    edit:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    edit:SetScript("OnMouseUp", function(self) self:HighlightText() end)
    edit:SetScript("OnEscapePressed", function() win:Hide() end)
    edit:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnClick", function()
        edit:SetFocus()
        edit:HighlightText()
    end)

    win.empty = Text(box, "GameFontDisable")
    win.empty:SetPoint("TOPLEFT", 30, -40)
    win.empty:SetPoint("TOPRIGHT", -30, -40)
    win.empty:SetHeight(60)
    win.empty:SetText(L.EMPTY)

    -- bas : messages, compteur, aide
    win.prev = Button(win, 26, 22, "<")
    win.prev:SetPoint("BOTTOMLEFT", 12, 34)
    win.prev:SetScript("OnClick", function()
        page = page - 1
        ShowPage()
        edit:SetFocus()
    end)
    Tip(win.prev, L.PREV)
    win.page = Text(win, "GameFontHighlight")
    win.page:SetSize(130, 22)
    win.page:SetPoint("LEFT", win.prev, "RIGHT", 4, 0)
    win.next = Button(win, 26, 22, ">")
    win.next:SetPoint("LEFT", win.page, "RIGHT", 4, 0)
    win.next:SetScript("OnClick", function()
        page = page + 1
        ShowPage()
        edit:SetFocus()
    end)
    Tip(win.next, L.NEXT)

    win.count = Text(win)
    win.count:SetSize(200, 22)
    win.count:SetPoint("BOTTOMRIGHT", -12, 34)
    win.count:SetJustifyH("RIGHT")

    local hint = Text(win)
    hint:SetPoint("BOTTOMLEFT", 12, 10)
    hint:SetPoint("BOTTOMRIGHT", -12, 10)
    hint:SetHeight(18)
    hint:SetJustifyH("LEFT")
    hint:SetTextColor(0.6, 0.6, 0.6)
    hint:SetText(L.HINT)

    win:SetScript("OnShow", function()
        page = 1
        ns.Refresh()
    end)
    win:SetScript("OnHide", function()
        edit:ClearFocus()
        win.drop.list:Hide()
    end)
end

function ns.Open()
    if not ns.DB() then return end
    if not win then Create() end
    -- fenetre des metiers ouverte : son releve d abord
    if Visible(rawget(_G, "ProfessionsFrame")) then ns.Scan() end
    win:Show()
    win:Raise()
    win.edit:SetFocus()
    win.edit:HighlightText()
end

function ns.Toggle()
    if win and win:IsShown() then
        win:Hide()
    else
        ns.Open()
    end
end

SLASH_CRAFTFAVS1 = "/favs"
SLASH_CRAFTFAVS2 = "/craftfavs"
SlashCmdList.CRAFTFAVS = function() ns.Toggle() end

---------------------------------------------------------------------------
-- Bouton sur la fenetre des metiers
---------------------------------------------------------------------------

local STRATA = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }

local function StrataAbove(f)
    local ok, s = pcall(f.GetFrameStrata, f)
    if ok and type(s) == "string" then
        for i, v in ipairs(STRATA) do
            if v == s then return STRATA[math.min(i + 1, #STRATA)] end
        end
    end
    return "HIGH"
end

local pfButton

local function ProfButton()
    local pf = rawget(_G, "ProfessionsFrame")
    if type(pf) ~= "table" then return nil end
    if pfButton then return pfButton end
    local b = Button(UIParent, 86, 20, "Discord", COL.blurple)
    b.label:ClearAllPoints()
    b.label:SetPoint("TOPLEFT", 20, 0)
    b.label:SetPoint("BOTTOMRIGHT", -4, 0)
    local star = b:CreateTexture(nil, "ARTWORK")
    star:SetSize(14, 14)
    star:SetPoint("LEFT", 5, 0)
    local atlas = "auctionhouse-icon-favorite"
    local hasAtlas = C_Texture and C_Texture.GetAtlasInfo and select(2, pcall(C_Texture.GetAtlasInfo, atlas))
    if type(hasAtlas) == "table" then
        star:SetAtlas(atlas)
    else
        star:SetTexture("Interface\\Common\\ReputationStar")
        star:SetTexCoord(0, 0.5, 0, 0.5)
    end
    if not pcall(b.SetPoint, b, "TOPLEFT", pf, "TOPLEFT", 8, -4) then
        b:SetPoint("CENTER")
    end
    b:SetFrameStrata(StrataAbove(pf))
    b:SetFrameLevel(50)
    Tip(b, L.TITLE, L.BUTTON_TIP .. "\n/favs")
    b:SetScript("OnClick", function() ns.Toggle() end)
    b:SetScript("OnUpdate", function(self, elapsed)
        self.t = (self.t or 0) + elapsed
        if self.t < 0.25 then return end
        self.t = 0
        if not Visible(pf) then self:Hide() end
    end)
    b:Hide()
    pfButton = b
    ns._pfButton = b    -- pour le banc d essai
    return b
end

-- la fenetre de Blizzard est chargee a la demande : on reessaie un peu
-- apres l evenement
local function ShowButton(tries)
    local b = ProfButton()
    if b then
        b:Show()
    elseif (tries or 0) < 5 then
        C_Timer.After(0.2, function() ShowButton((tries or 0) + 1) end)
    end
end

function ns.OnTradeSkillShow() ShowButton(0) end
function ns.OnTradeSkillClose()
    if pfButton then pfButton:Hide() end
end
function ns.OnAddonLoaded(name)
    if name == "Blizzard_Professions" then ProfButton() end
end
