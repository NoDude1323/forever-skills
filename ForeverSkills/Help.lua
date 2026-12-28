local ADDON, NS = ...
local help
local function version()
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    if get then
        local ok, value = pcall(get, ADDON, "Version")
        if ok and type(value) == "string" then return value end
    end
    return "0.1.4"
end
local function create(parent, skin)
    local f = CreateFrame("Frame", "ForeverSkillsHelpWindow", parent, "BackdropTemplate")
    f:Hide(); f:SetSize(535, 510); f:SetPoint("CENTER", parent, "CENTER")
    f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetClampedToScreen(true)
    f:EnableMouse(true); skin(f, false)
    local function label(container, title, x, y, w, h, style)
        local t = container:CreateFontString(nil, "OVERLAY", style or "GameFontHighlight")
        t:SetPoint("TOPLEFT", x, y); t:SetSize(w, h)
        t:SetJustifyH("LEFT"); t:SetJustifyV("TOP"); t:SetWordWrap(true)
        t:SetText(title); return t
    end
    local function button(title, x, y, w, action)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetPoint("TOPLEFT", x, y); b:SetSize(w, 25); b:SetText(title)
        b:SetScript("OnClick", action); return b
    end
    label(f, "Forever Skills - Hilfe", 20, -14, 470, 24, "GameFontNormalLarge")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() f:Hide() end)
    local panel = CreateFrame("Frame", nil, f, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", 13, -71); panel:SetPoint("BOTTOMRIGHT", -13, 47)
    skin(panel, true)
    local normal = CreateFrame("Frame", nil, panel); normal:SetAllPoints()
    local notes = CreateFrame("Frame", nil, panel); notes:SetAllPoints()
    local function section(p, y, title, body, height)
        label(p, title, 13, -y, 480, 20, "GameFontNormal")
        label(p, body, 13, -y-22, 480, height)
    end
    section(normal, 13, "Version " .. version(), "Kompakte Fortschrittsleisten für Berufe und Schlossknacken. Keine weiteren Addons erforderlich.", 38)
    section(normal, 76, "Leisten und Position", "Mit /fskills die Einstellungen öffnen. Berufe per Häkchen ein- und ausblenden. Die Positionssperre lösen, um Leisten zu ziehen. Gruppiert werden alle gemeinsam verschoben.", 48)
    section(normal, 155, "Darstellung", "Länge, Stärke, Abstand, Deckkraft und Farbe einstellen. Hochkant und Nebeneinander sind unabhängig. Alles wird pro Charakter gespeichert.", 48)
    section(normal, 231, "Sammelvorschau", "Jetzt zeigt Kräuter und Erze mit möglichem Skillpunkt; Nächste zeigt noch fehlende Fertigkeitspunkte. Je 0-5 Einträge, 0 = aus. Shift im Tooltip erweitert die Liste.", 48)
    section(normal, 309, "Schlossknacken und Hinweise", "Schurken sehen passende Truhenrouten und Mindestskill. Das Stufenlimit beträgt 5 x Charakterlevel. Sammel- und Routenwerte sind Richtwerte, keine Live-Serverdaten.", 48)
    section(notes, 13, "0.1.4 - Hilfe und Patchnotes", "Neuer Hilfe-Button (?) in /fskills. Ingame-Anleitung, Versionsanzeige und Patchnotes; beim Öffnen erscheint immer die Hilfe.", 48)
    section(notes, 92, "0.1.3 - Schlossknacken", "Zusätzliche Leiste für Schurken, stufenabhängiges Maximum sowie aktuelle und kommende Truhenrouten im Tooltip.", 48)
    section(notes, 171, "0.1.2 - Sammelvorschau", "Kräuter und Erze mit Skillpunkten, Mindestfertigkeit und fehlenden Punkten; getrennt einstellbare Eintragszahlen und Shift-Erweiterung.", 48)
    section(notes, 250, "0.1.1 - Darstellung", "Anpassbare Leisten, Gruppierung, Ausrichtung, Position und Farben.", 38)
    section(notes, 312, "0.1.0 - Erste Testversion", "Fortschrittsleisten für erlernte Berufe.", 38)
    local helpTab, notesTab
    local function selectNotes(showNotes)
        normal:SetShown(not showNotes); notes:SetShown(showNotes)
        helpTab:SetEnabled(showNotes); notesTab:SetEnabled(not showNotes)
    end
    helpTab = button("Hilfe", 20, -42, 110, function() selectNotes(false) end)
    notesTab = button("Patchnotes", 136, -42, 120, function() selectNotes(true) end)
    button("Schließen", 207, -474, 120, function() f:Hide() end)
    f:SetScript("OnShow", function() selectNotes(false) end)
    parent:HookScript("OnHide", function() f:Hide() end)
    table.insert(UISpecialFrames, "ForeverSkillsHelpWindow")
    return f
end
function NS.ToggleHelp(parent, skin)
    help = help or create(parent, skin)
    if help:IsShown() then help:Hide() else help:Show() end
end
