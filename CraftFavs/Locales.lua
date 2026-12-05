--[[--------------------------------------------------------------------------
    CraftFavs - textes (10 langues, repli sur l anglais)
----------------------------------------------------------------------------]]

local _, ns = ...

local S = {}

S.enUS = {
    TITLE       = "Favorites for Discord",
    BUTTON_TIP  = "Your favorite recipes and their reagents, ready to paste into Discord.",
    PROF        = "Profession",
    PROF_ALL    = "All professions",
    TOTAL       = "Total reagents",
    MSG         = "Message %d/%d",
    CHARS       = "%d / %d characters",
    HINT        = "Ctrl+C to copy, then paste into Discord.",
    EMPTY       = "No favorites recorded yet. Open a profession and star some recipes.",
    HEADER      = "%s's favorites",
    UNLEARNED   = "not learned yet",
    INCOMPLETE  = "some reagents unreadable",
    NO_REAGENTS = "no reagents",
    CONTINUED   = "cont.",
    PREV        = "Previous message",
    NEXT        = "Next message",
}

S.frFR = {
    TITLE       = "Favoris pour Discord",
    BUTTON_TIP  = "Tes recettes favorites et leurs composants, prêts à coller dans Discord.",
    PROF        = "Métier",
    PROF_ALL    = "Tous les métiers",
    TOTAL       = "Total des composants",
    MSG         = "Message %d/%d",
    CHARS       = "%d / %d caractères",
    HINT        = "Ctrl+C pour copier, puis colle dans Discord.",
    EMPTY       = "Aucun favori enregistré. Ouvre un métier et mets des recettes en favori (étoile).",
    HEADER      = "Favoris de %s",
    UNLEARNED   = "pas encore apprise",
    INCOMPLETE  = "composants incomplets",
    NO_REAGENTS = "aucun composant",
    CONTINUED   = "suite",
    PREV        = "Message précédent",
    NEXT        = "Message suivant",
}

S.deDE = {
    TITLE       = "Favoriten für Discord",
    BUTTON_TIP  = "Deine Lieblingsrezepte mit Reagenzien, bereit zum Einfügen in Discord.",
    PROF        = "Beruf",
    PROF_ALL    = "Alle Berufe",
    TOTAL       = "Reagenzien gesamt",
    MSG         = "Nachricht %d/%d",
    CHARS       = "%d / %d Zeichen",
    HINT        = "Strg+C zum Kopieren, dann in Discord einfügen.",
    EMPTY       = "Noch keine Favoriten gespeichert. Öffne einen Beruf und markiere Rezepte mit dem Stern.",
    HEADER      = "Favoriten von %s",
    UNLEARNED   = "noch nicht erlernt",
    INCOMPLETE  = "Reagenzien unvollständig",
    NO_REAGENTS = "keine Reagenzien",
    CONTINUED   = "Forts.",
    PREV        = "Vorherige Nachricht",
    NEXT        = "Nächste Nachricht",
}

S.esES = {
    TITLE       = "Favoritos para Discord",
    BUTTON_TIP  = "Tus recetas favoritas y sus componentes, listos para pegar en Discord.",
    PROF        = "Profesión",
    PROF_ALL    = "Todas las profesiones",
    TOTAL       = "Total de componentes",
    MSG         = "Mensaje %d/%d",
    CHARS       = "%d / %d caracteres",
    HINT        = "Ctrl+C para copiar y pega en Discord.",
    EMPTY       = "Aún no hay favoritos. Abre una profesión y marca recetas con la estrella.",
    HEADER      = "Favoritos de %s",
    UNLEARNED   = "aún no aprendida",
    INCOMPLETE  = "componentes incompletos",
    NO_REAGENTS = "sin componentes",
    CONTINUED   = "cont.",
    PREV        = "Mensaje anterior",
    NEXT        = "Mensaje siguiente",
}

S.ptBR = {
    TITLE       = "Favoritos para o Discord",
    BUTTON_TIP  = "Suas receitas favoritas e os reagentes, prontos para colar no Discord.",
    PROF        = "Profissão",
    PROF_ALL    = "Todas as profissões",
    TOTAL       = "Total de reagentes",
    MSG         = "Mensagem %d/%d",
    CHARS       = "%d / %d caracteres",
    HINT        = "Ctrl+C para copiar e cole no Discord.",
    EMPTY       = "Nenhum favorito salvo. Abra uma profissão e marque receitas com a estrela.",
    HEADER      = "Favoritos de %s",
    UNLEARNED   = "ainda não aprendida",
    INCOMPLETE  = "reagentes incompletos",
    NO_REAGENTS = "sem reagentes",
    CONTINUED   = "cont.",
    PREV        = "Mensagem anterior",
    NEXT        = "Próxima mensagem",
}

S.itIT = {
    TITLE       = "Preferiti per Discord",
    BUTTON_TIP  = "Le tue ricette preferite e i reagenti, pronti da incollare su Discord.",
    PROF        = "Professione",
    PROF_ALL    = "Tutte le professioni",
    TOTAL       = "Totale reagenti",
    MSG         = "Messaggio %d/%d",
    CHARS       = "%d / %d caratteri",
    HINT        = "Ctrl+C per copiare, poi incolla su Discord.",
    EMPTY       = "Nessun preferito salvato. Apri una professione e segna le ricette con la stella.",
    HEADER      = "Preferiti di %s",
    UNLEARNED   = "non ancora appresa",
    INCOMPLETE  = "reagenti incompleti",
    NO_REAGENTS = "nessun reagente",
    CONTINUED   = "segue",
    PREV        = "Messaggio precedente",
    NEXT        = "Messaggio successivo",
}

S.ruRU = {
    TITLE       = "Избранное для Discord",
    BUTTON_TIP  = "Избранные рецепты с реагентами, готовые для вставки в Discord.",
    PROF        = "Профессия",
    PROF_ALL    = "Все профессии",
    TOTAL       = "Всего реагентов",
    MSG         = "Сообщение %d/%d",
    CHARS       = "%d / %d символов",
    HINT        = "Ctrl+C — скопировать, затем вставьте в Discord.",
    EMPTY       = "Избранного пока нет. Откройте профессию и отметьте рецепты звездочкой.",
    HEADER      = "Избранное: %s",
    UNLEARNED   = "ещё не изучен",
    INCOMPLETE  = "реагенты не полностью",
    NO_REAGENTS = "без реагентов",
    CONTINUED   = "продолжение",
    PREV        = "Предыдущее сообщение",
    NEXT        = "Следующее сообщение",
}

S.zhCN = {
    TITLE       = "收藏配方（Discord）",
    BUTTON_TIP  = "收藏的配方及其材料，可直接粘贴到 Discord。",
    PROF        = "专业",
    PROF_ALL    = "所有专业",
    TOTAL       = "材料总计",
    MSG         = "消息 %d/%d",
    CHARS       = "%d / %d 字符",
    HINT        = "按 Ctrl+C 复制，然后粘贴到 Discord。",
    EMPTY       = "尚无收藏。打开专业窗口并给配方加星标。",
    HEADER      = "%s 的收藏",
    UNLEARNED   = "尚未学会",
    INCOMPLETE  = "部分材料无法读取",
    NO_REAGENTS = "无需材料",
    CONTINUED   = "续",
    PREV        = "上一条",
    NEXT        = "下一条",
}

S.zhTW = {
    TITLE       = "收藏配方（Discord）",
    BUTTON_TIP  = "收藏的配方及其材料，可直接貼到 Discord。",
    PROF        = "專業",
    PROF_ALL    = "所有專業",
    TOTAL       = "材料總計",
    MSG         = "訊息 %d/%d",
    CHARS       = "%d / %d 字元",
    HINT        = "按 Ctrl+C 複製，然後貼到 Discord。",
    EMPTY       = "尚無收藏。開啟專業視窗並為配方加上星號。",
    HEADER      = "%s 的收藏",
    UNLEARNED   = "尚未學會",
    INCOMPLETE  = "部分材料無法讀取",
    NO_REAGENTS = "無需材料",
    CONTINUED   = "續",
    PREV        = "上一則",
    NEXT        = "下一則",
}

S.koKR = {
    TITLE       = "디스코드용 즐겨찾기",
    BUTTON_TIP  = "즐겨찾기 제조법과 재료를 디스코드에 바로 붙여 넣을 수 있습니다.",
    PROF        = "전문 기술",
    PROF_ALL    = "모든 전문 기술",
    TOTAL       = "재료 합계",
    MSG         = "메시지 %d/%d",
    CHARS       = "%d / %d자",
    HINT        = "Ctrl+C로 복사한 뒤 디스코드에 붙여 넣으세요.",
    EMPTY       = "저장된 즐겨찾기가 없습니다. 전문 기술 창을 열고 제조법에 별표를 하세요.",
    HEADER      = "%s의 즐겨찾기",
    UNLEARNED   = "아직 배우지 않음",
    INCOMPLETE  = "일부 재료를 읽을 수 없음",
    NO_REAGENTS = "재료 없음",
    CONTINUED   = "계속",
    PREV        = "이전 메시지",
    NEXT        = "다음 메시지",
}

S.esMX = S.esES
S.enGB = S.enUS

local base = S.enUS
local cur = S[GetLocale and GetLocale() or "enUS"] or base

ns.L = setmetatable({}, {
    __index = function(_, k) return cur[k] or base[k] or k end,
})
