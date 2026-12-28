local ADDON, NS = ...
local db, settings, group
local bars, skills = {}, {}
local Refresh, UpdateOptions
local GOLD = {1,.82,.39}
local palette = {
    {name="Gold", .65,.45,.16}, {name="Kupfer", .63,.34,.15},
    {name="Oliv", .33,.43,.21}, {name="Schiefer", .25,.38,.48},
    {name="Violett", .42,.30,.48}
}
-- Stable skill-line IDs. Primary/secondary professions and Rogue Lockpicking
-- are eligible; weapon skills, riding and other class skills are omitted.
local catalog = {
    {171,"Alchemie","Alchemy"}, {164,"Schmiedekunst","Blacksmithing"},
    {333,"Verzauberkunst","Enchanting"}, {202,"Ingenieurskunst","Engineering"},
    {182,"Kräuterkunde","Herbalism"}, {165,"Lederverarbeitung","Leatherworking"},
    {186,"Bergbau","Mining"}, {393,"Kürschnerei","Skinning"},
    {197,"Schneiderei","Tailoring"}, {356,"Angeln","Fishing"},
    {185,"Kochkunst","Cooking"}, {129,"Erste Hilfe","First Aid"},
    {633,"Schlossknacken","Lockpicking"}
}
local function publicNumber(v)
    return type(v)=="number" and not (issecretvalue and issecretvalue(v))
end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g,h=pcall(fn,...)
    if ok then return a,b,c,d,e,f,g,h end
end
local function clamp(v,lo,hi) return math.max(lo,math.min(hi,v)) end
local function init()
    if type(ForeverSkillsDB)~="table" then ForeverSkillsDB={} end
    db=ForeverSkillsDB
    if type(db.visible)~="table" then db.visible={} end
    if type(db.positions)~="table" then db.positions={} end
    if type(db.colors)~="table" then db.colors={} end
    if type(db.groupPosition)~="table" then db.groupPosition={x=0,y=-180} end
    if db.grouped==nil then db.grouped=true end
    if db.locked==nil then db.locked=true end
    db.width=clamp(tonumber(db.width) or 230,50,1000)
    db.height=clamp(tonumber(db.height) or 14,6,40)
    db.alpha=clamp(tonumber(db.alpha) or 1,.25,1)
    db.gap=clamp(tonumber(db.gap) or 2,0,20)
    if db.vertical==nil then db.vertical=false end
    if db.across==nil then db.across=false end
    if db.showText==nil then db.showText=true end
    if db.tooltips==nil then db.tooltips=true end
    for key,default in pairs({herbCurrent=3,herbNext=2,oreCurrent=3,oreNext=2,lockCurrent=2,lockNext=2}) do
        db[key]=clamp(math.floor(tonumber(db[key]) or default),0,5)
    end
end
local function fallbackName(p)
    return GetLocale()=="deDE" and p[2] or p[3]
end
local function match(name)
    for _,p in ipairs(catalog) do
        if name==p[2] or name==p[3] then return p[1] end
    end
end
local function scan()
    local found={}
    local _,class=UnitClass("player")
    local isRogue=class=="ROGUE"
    local function add(id,name,rank,cap)
        if id==633 then
            if not isRogue then return end
            if not publicNumber(cap) or cap<1 then
                local level=UnitLevel("player")
                if publicNumber(level) then cap=level*5 end
            end
        end
        if not id or not publicNumber(rank) or not publicNumber(cap) or rank<1 or cap<1 then return end
        found[id]={id=id,name=name,rank=rank,cap=cap}
    end
    -- Profession book provides learned professions without opening the skill panel.
    if GetProfessions and GetProfessionInfo then
        local a,b,_,d,e,f=call(GetProfessions)
        for _,idx in pairs({a,b,d,e,f}) do
            if publicNumber(idx) then
                local name,_,rank,cap,_,_,id=call(GetProfessionInfo,idx)
                local known=match(name)
                for _,p in ipairs(catalog) do
                    if p[1]==id then known=id; break end
                end
                if known then add(known,name,rank,cap) end
            end
        end
    end
    -- Read native skill lines by ID as well (including Classic First Aid).
    for _,p in ipairs(catalog) do
        local id=p[1]
        local info=call(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID,id)
        if type(info)=="table" and not (issecretvalue and issecretvalue(info)) then
            local name=info.name or info.skillLineName or (found[id] and found[id].name) or fallbackName(p)
            add(id,name,info.rank,info.maxRank)
        end
        if not found[id] then
            info=call(C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID,id)
            if type(info)=="table" and not (issecretvalue and issecretvalue(info)) then
                add(id,info.professionName or info.name or fallbackName(p),info.skillLevel,info.maxSkillLevel)
            end
        end
    end
    -- Legacy skill panel fallback for Forever/Classic clients.
    local count=call(GetNumSkillLines)
    if publicNumber(count) then
        for i=1,count do
            local name,isHeader,_,rank,_,_,cap=call(GetSkillLineInfo,i)
            if not isHeader then
                local id=match(name)
                if id then add(id,name,rank,cap) end
            end
        end
    end
    local result={}
    for _,p in ipairs(catalog) do
        local data=found[p[1]]
        if data then
            if type(data.name)~="string" or data.name=="" then data.name=fallbackName(p) end
            table.insert(result,data)
        end
    end
    return result
end
local function skin(f,compact)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile=compact and "Interface\\Tooltips\\UI-Tooltip-Border" or "Interface\\DialogFrame\\UI-DialogBox-Border",
        edgeSize=compact and 12 or 24, insets={left=3,right=3,top=3,bottom=3}})
    f:SetBackdropColor(compact and .085 or .20,compact and .061 or .15,compact and .045 or .10,.98)
    f:SetBackdropBorderColor(.65,.53,.27,1)
end
local function point(frame,pos)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER",UIParent,"CENTER",tonumber(pos.x) or 0,tonumber(pos.y) or 0)
end
local function remember(frame)
    local x,y=frame:GetCenter()
    local px,py=UIParent:GetCenter()
    if x and y and px and py then return {x=x-px,y=y-py} end
end
local function dragStart(bar)
    if db.locked then return end
    bar.dragTarget=db.grouped and group or bar
    bar.dragTarget.dragging=true; bar.dragTarget:StartMoving()
end
local function dragStop(bar)
    if not bar.dragTarget then return end
    local target=bar.dragTarget
    target:StopMovingOrSizing(); target.dragging=nil
    local pos=remember(target)
    if pos then
        if target==group then db.groupPosition=pos else db.positions[bar.id]=pos end
        point(target,pos)
    end
    bar.dragTarget=nil
end
local function hideTip(bar)
    if GameTooltip:IsOwned(bar) then GameTooltip:Hide() end
end
local function showBarTooltip(self)
    if not db.tooltips or not self.data then return end
    local s=self.data
    GameTooltip:SetOwner(self,"ANCHOR_CURSOR")
    GameTooltip:SetText(s.name,1,.82,.39)
    GameTooltip:AddLine(string.format("%d / %d  (%d%%)",s.rank,s.cap,math.floor(s.rank/s.cap*100+.5)),1,1,1)
    if s.id==633 then
        NS.AddLockpickingTooltip(GameTooltip,s,db)
    else
        NS.AddGatheringTooltip(GameTooltip,s,db)
    end
    if not db.locked then GameTooltip:AddLine("Zum Verschieben ziehen.",.85,.75,.49) end
    GameTooltip:Show()
end
local function makeBar(id)
    local bar=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    bar.id=id; bar:SetMovable(true); bar:SetClampedToScreen(true)
    bar:SetFrameStrata("MEDIUM")
    bar:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",
        edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1,
        insets={left=1,right=1,top=1,bottom=1}})
    bar:SetBackdropColor(.085,.061,.045,1)
    bar:SetBackdropBorderColor(.65,.53,.27,1)
    local fill=CreateFrame("StatusBar",nil,bar)
    fill:SetPoint("TOPLEFT",1,-1); fill:SetPoint("BOTTOMRIGHT",-1,1)
    fill:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar.fill=fill
    local txt=fill:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    txt:SetPoint("LEFT",fill,"LEFT",2,0); txt:SetPoint("RIGHT",fill,"RIGHT",-2,0)
    txt:SetTextColor(1,.95,.81); txt:SetShadowOffset(1,-1)
    txt:SetJustifyH("CENTER"); txt:SetWordWrap(false); bar.text=txt
    bar:RegisterForDrag("LeftButton"); bar:SetScript("OnDragStart",dragStart)
    bar:SetScript("OnDragStop",dragStop)
    bar:SetScript("OnEnter",showBarTooltip)
    bar:SetScript("OnLeave",hideTip)
    bar:SetScript("OnHide",function(self) dragStop(self); hideTip(self) end)
    bar:Hide(); bars[id]=bar
    return bar
end

local function colorFor(id) return palette[clamp(tonumber(db.colors[id]) or 1,1,#palette)] or palette[1] end
Refresh=function()
    if not db then return end
    skills=scan()
    local active={}
    for _,s in ipairs(skills) do
        if db.visible[s.id]~=false then table.insert(active,s) end
    end
    local w,h=db.width,db.height
    if db.vertical then w,h=h,w end
    local n=math.max(1,#active)
    local totalW=db.across and n*w+(n-1)*db.gap or w
    local totalH=db.across and h or n*h+(n-1)*db.gap
    group:SetSize(totalW,totalH)
    if not group.dragging then point(group,db.groupPosition) end
    local shown={}
    for i,s in ipairs(active) do
        local bar=bars[s.id] or makeBar(s.id)
        shown[s.id]=true
        bar:SetSize(w,h)
        local ox=db.across and (i-1)*(w+db.gap) or 0
        local oy=db.across and 0 or -(i-1)*(h+db.gap)
        if not bar.dragTarget then
            bar:ClearAllPoints()
            if db.grouped then
                bar:SetPoint("TOPLEFT",group,"TOPLEFT",ox,oy)
            else
                if not db.positions[s.id] then
                    db.positions[s.id]={x=db.groupPosition.x-totalW/2+w/2+ox,
                        y=db.groupPosition.y+totalH/2-h/2+oy}
                end
                point(bar,db.positions[s.id])
            end
        end
        bar.data=s
        bar:SetAlpha(db.alpha)
        if bar.SetMouseClickEnabled and bar.SetMouseMotionEnabled then
            bar:EnableMouse(not db.locked or db.tooltips)
            bar:SetMouseClickEnabled(not db.locked)
            bar:SetMouseMotionEnabled(not db.locked or db.tooltips)
        else
            bar:EnableMouse(not db.locked or db.tooltips)
        end
        if not db.tooltips then hideTip(bar) end
        local c=colorFor(s.id)
        bar.fill:SetOrientation(db.vertical and "VERTICAL" or "HORIZONTAL")
        bar.fill:SetStatusBarColor(c[1],c[2],c[3],1)
        bar.fill:SetMinMaxValues(0,s.cap); bar.fill:SetValue(s.rank)
        local showText=db.showText and ((not db.vertical and h>=12 and w>=60) or (db.vertical and w>=28))
        if db.vertical then
            bar.text:SetText(string.format("%d\n/\n%d",s.rank,s.cap))
        elseif w<125 then
            bar.text:SetText(string.format("%d/%d",s.rank,s.cap))
        else
            bar.text:SetText(string.format("%s  %d / %d",s.name,s.rank,s.cap))
        end
        bar.text:SetShown(showText)
        bar:Show()
        if db.tooltips and GameTooltip:IsOwned(bar) then showBarTooltip(bar) end
    end
    for id,bar in pairs(bars) do if not shown[id] then bar:Hide() end end
    if settings and settings:IsShown() then UpdateOptions() end
end
local function text(parent,x,y,w,h,style)
    local t=parent:CreateFontString(nil,"OVERLAY",style or "GameFontHighlight")
    t:SetPoint("TOPLEFT",x,y); t:SetSize(w,h); t:SetJustifyH("LEFT")
    return t
end
local function button(parent,title,x,y,w,h,action)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT",x,y); b:SetSize(w,h); b:SetText(title); b:SetScript("OnClick",action)
    return b
end
local function toggleGroup()
    if db.grouped then
        for id,bar in pairs(bars) do
            if bar:IsShown() then db.positions[id]=remember(bar) or db.positions[id] end
        end
    end
    db.grouped=not db.grouped
    Refresh()
end
local function checkbox(parent,x,y,caption,fn)
    local c=CreateFrame("CheckButton",nil,parent,"UICheckButtonTemplate")
    c:SetPoint("TOPLEFT",x,y); c:SetSize(26,26)
    local t=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    t:SetPoint("LEFT",c,"RIGHT",3,0); t:SetText(caption)
    c:SetScript("OnClick",fn)
    return c,t
end
local function createSettings()
    settings=CreateFrame("Frame","ForeverSkillsOptions",UIParent,"BackdropTemplate")
    settings:SetSize(410,662); settings:SetPoint("CENTER")
    settings:SetFrameStrata("DIALOG"); settings:SetMovable(true); settings:SetClampedToScreen(true)
    settings:EnableMouse(true); settings:RegisterForDrag("LeftButton")
    settings:SetScript("OnDragStart",function(self) self:StartMoving() end)
    settings:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    skin(settings,false)
    local title=text(settings,18,-13,300,24,"GameFontNormalLarge")
    title:SetText("Forever Skills"); title:SetTextColor(unpack(GOLD))
    local close=CreateFrame("Button",nil,settings,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-4,-4)
    local helpButton=button(settings,"?",346,-12,28,24,function() NS.ToggleHelp(settings,skin) end)
    helpButton:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText("Hilfe und Patchnotes"); GameTooltip:Show()
    end)
    helpButton:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    local sub=text(settings,20,-42,365,18,"GameFontHighlightSmall")
    sub:SetText("Berufe und Fähigkeiten auswählen"); sub:SetTextColor(.85,.75,.49)
    settings.rows={}
    for i=1,6 do
        local y=-66-(i-1)*28
        local r=CreateFrame("Frame",nil,settings)
        r:SetPoint("TOPLEFT",17,y); r:SetSize(376,26)
        local bg=r:CreateTexture(nil,"BACKGROUND"); bg:SetAllPoints()
        bg:SetColorTexture(.105,.081,.060,.86)
        r.check,r.label=checkbox(r,2,-2,"",function(self)
            if r.id then db.visible[r.id]=self:GetChecked() and true or false; Refresh() end
        end)
        r.col=button(r,"Gold",270,-3,100,24,function()
            if r.id then db.colors[r.id]=(tonumber(db.colors[r.id]) or 1)%#palette+1; Refresh() end
        end)
        settings.rows[i]=r
    end
    settings.empty=text(settings,23,-75,360,40,"GameFontHighlight")
    settings.empty:SetText("Keine erlernten Berufe gefunden.")
    settings.group=checkbox(settings,19,-241,"Leisten gruppieren",toggleGroup)
    settings.lock=checkbox(settings,216,-241,"Position sperren",function(self)
        db.locked=self:GetChecked() and true or false; Refresh()
    end)
    settings.vertical=checkbox(settings,19,-271,"Hochkant",function(self)
        db.vertical=self:GetChecked() and true or false; Refresh()
    end)
    settings.across=checkbox(settings,216,-271,"Nebeneinander",function(self)
        db.across=self:GetChecked() and true or false; Refresh()
    end)
    settings.showText=checkbox(settings,19,-301,"Text anzeigen",function(self)
        db.showText=self:GetChecked() and true or false; Refresh()
    end)
    settings.tooltips=checkbox(settings,216,-301,"Tooltip anzeigen",function(self)
        db.tooltips=self:GetChecked() and true or false; Refresh()
    end)
    local function adjust(key,y,step,lo,hi)
        local l=text(settings,24,y,230,25)
        button(settings,"-",276,y,44,23,function() db[key]=clamp(db[key]-step,lo,hi); Refresh() end)
        button(settings,"+",326,y,44,23,function() db[key]=clamp(db[key]+step,lo,hi); Refresh() end)
        return l
    end
    settings.width=adjust("width",-333,10,50,1000)
    settings.height=adjust("height",-361,2,6,40)
    settings.gap=adjust("gap",-389,1,0,20)
    settings.alpha=adjust("alpha",-417,.05,.25,1)
    local gatherTitle=text(settings,24,-449,365,20,"GameFontNormal")
    gatherTitle:SetText("Sammelvorschau im Tooltip")
    local function limitButton(key,caption,x,y)
        return button(settings,caption,x,y,102,24,function()
            db[key]=(db[key]+1)%6; Refresh()
        end)
    end
    local herbLabel=text(settings,24,-475,130,24); herbLabel:SetText("Kräuter")
    settings.herbCurrent=limitButton("herbCurrent","",152,-475)
    settings.herbNext=limitButton("herbNext","",266,-475)
    local oreLabel=text(settings,24,-505,130,24); oreLabel:SetText("Erze")
    settings.oreCurrent=limitButton("oreCurrent","",152,-505)
    settings.oreNext=limitButton("oreNext","",266,-505)
    local lockLabel=text(settings,24,-535,130,24); lockLabel:SetText("Schlossknacken")
    settings.lockCurrent=limitButton("lockCurrent","",152,-535)
    settings.lockNext=limitButton("lockNext","",266,-535)
    button(settings,"Position zurücksetzen",20,-571,180,25,function()
        db.groupPosition={x=0,y=-180}; db.positions={}; Refresh()
    end)
    button(settings,"Schließen",244,-571,145,25,function() settings:Hide() end)
    local hint=text(settings,24,-603,365,44,"GameFontHighlightSmall")
    hint:SetText("Zum Verschieben: Sperre lösen, Leiste ziehen.\nVorschau: Zahl per Klick wechseln (0–5, 0 = aus)."); hint:SetTextColor(.85,.75,.49)
    table.insert(UISpecialFrames,"ForeverSkillsOptions")
    settings:Hide()
end
UpdateOptions=function()
    for i,r in ipairs(settings.rows) do
        local s=skills[i]
        if s then
            r.id=s.id; r.check:SetChecked(db.visible[s.id]~=false)
            r.label:SetText(s.name); r.col:SetText(colorFor(s.id).name); r:Show()
        else r.id=nil; r:Hide() end
    end
    settings.empty:SetShown(#skills==0)
    settings.group:SetChecked(db.grouped); settings.lock:SetChecked(db.locked)
    settings.vertical:SetChecked(db.vertical); settings.across:SetChecked(db.across)
    settings.showText:SetChecked(db.showText); settings.tooltips:SetChecked(db.tooltips)
    settings.width:SetText("Länge: "..db.width.." px")
    settings.height:SetText("Stärke: "..db.height.." px")
    settings.gap:SetText("Abstand: "..db.gap.." px")
    settings.alpha:SetText("Deckkraft: "..math.floor(db.alpha*100+.5).."%")
    settings.herbCurrent:SetText("Jetzt: "..db.herbCurrent)
    settings.herbNext:SetText("Nächste: "..db.herbNext)
    settings.oreCurrent:SetText("Jetzt: "..db.oreCurrent)
    settings.oreNext:SetText("Nächste: "..db.oreNext)
    settings.lockCurrent:SetText("Jetzt: "..db.lockCurrent)
    settings.lockNext:SetText("Nächste: "..db.lockNext)
end
local function openSettings()
    if not settings then createSettings() end
    if settings:IsShown() then settings:Hide() else settings:Show(); Refresh() end
end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("SKILL_LINES_CHANGED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("CHAT_MSG_SKILL")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:RegisterEvent("MODIFIER_STATE_CHANGED")
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGIN" then
        init()
        group=CreateFrame("Frame",nil,UIParent)
        group:SetMovable(true); group:SetClampedToScreen(true)
        SLASH_FOREVERSKILLS1="/fskills"
        SLASH_FOREVERSKILLS2="/foreverskills"
        SlashCmdList.FOREVERSKILLS=openSettings
        Refresh()
    elseif event=="MODIFIER_STATE_CHANGED" then
        if db then
            for _,bar in pairs(bars) do
                if bar:IsShown() and GameTooltip:IsOwned(bar) then showBarTooltip(bar); break end
            end
        end
    elseif db then
        Refresh()
        if C_Timer and C_Timer.After then C_Timer.After(.2,Refresh) end
    end
end)






