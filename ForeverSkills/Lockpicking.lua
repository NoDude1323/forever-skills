local _, NS=...
-- Minimum to open, recommended end (not a grey threshold), object and locations.
-- World boxes of the same name can have different skill requirements.
local routes={
    {1,100,"Übungsschließkassette","Rotkammgebirge: Althers Mühle, nördlich des Immerruhsees.","Practice Lockbox","Redridge Mountains: Alther's Mill, north of Lake Everstill.","Alliance"},
    {1,100,"Bukanier-Geldkassette","Brachland: Piratenschiff südlich von Ratschet, unter Deck.","Buccaneer's Strongbox","Barrens: pirate ship south of Ratchet, below deck.","Horde"},
    {70,150,"Durchnässte / Ramponierte Schließkiste","Eschental: Zoramstrand (Ufer); Rotkammgebirge: Immerruhsee; Burg Durnholde; Sumpfland: Murloclager nördlich Menethil.","Waterlogged / Battered Footlocker","Ashenvale: Zoram Strand (shore); Redridge: Lake Everstill; Durnholde Keep; Wetlands: murloc camps north of Menethil."},
    {110,150,"Durchnässte / Ramponierte Schließkiste","Eschental: Zoramstrand (unter Wasser); Hügelland: Burg Durnholde; Sumpfland: Küste nördlich Menethil.","Waterlogged / Battered Footlocker","Ashenvale: Zoram Strand (underwater); Hillsbrad: Durnholde Keep; Wetlands: coast north of Menethil."},
    {150,200,"Ramponierte / Durchnässte Schließkiste","Ödland: Festung Angor (oben); Desolace: Nordwestküste (unter Wasser).","Battered / Waterlogged Footlocker","Badlands: Angor Fortress (upper); Desolace: northwest coast (underwater)."},
    {175,225,"Verbeulte / Moosbedeckte Schließkiste","Ödland: Festung Angor (unten); Desolace: Nordwestküste; Sümpfe des Elends: See am Versunkenen Tempel.","Dented / Mossy Footlocker","Badlands: Angor Fortress (lower); Desolace: northwest coast; Swamp of Sorrows: lake near Sunken Temple."},
    {200,250,"Verbeulte Schließkiste","Sengende Schlucht: Schlackengrube (unterer Bereich).","Dented Footlocker","Searing Gorge: The Slag Pit (lower section)."},
    {225,300,"Verbeulte Schließkiste","Sengende Schlucht: Schlackengrube (oben); Tanaris: Piratenbucht im Südosten.","Dented Footlocker","Searing Gorge: The Slag Pit (upper section); Tanaris: Lost Rigger Cove."},
    {250,300,"Scharlachrote Schließkiste","Östliche Pestländer: Tyrs Hand (Elitegegner).","Scarlet Footlocker","Eastern Plaguelands: Tyr's Hand (elite enemies)."}
}
local junkboxes={
    {1,"Ramponierte Plunderkiste","Battered Junkbox"},
    {70,"Abgenutzte Plunderkiste","Worn Junkbox"},
    {175,"Stabile Plunderkiste","Sturdy Junkbox"},
    {250,"Schwere Plunderkiste","Heavy Junkbox"}
}
local function localized(de,en)
    return GetLocale()=="deDE" and de or en
end
function NS.LockpickingRoutes(rank,faction)
    local current,upcoming={},{}
    for _,r in ipairs(routes) do
        if not r[7] or r[7]==faction then
            if rank<r[1] then
                upcoming[#upcoming+1]=r
            elseif rank<r[2] then
                current[#current+1]=r
            end
        end
    end
    table.sort(current,function(a,b) return a[1]>b[1] end)
    table.sort(upcoming,function(a,b) return a[1]<b[1] end)
    return current,upcoming
end
local function addRoute(tooltip,r,rank,isNext)
    local label=localized(r[3],r[5])
    local loc=localized(r[4],r[6])
    local c=isNext and {1,.38,.32} or {1,.82,.39}
    local requirement=isNext and string.format("ab %d (+%d)",r[1],r[1]-rank) or ("ab "..r[1])
    tooltip:AddDoubleLine(label,requirement,c[1],c[2],c[3],c[1],c[2],c[3])
    tooltip:AddLine(loc,.90,.86,.75,true)
end
function NS.AddLockpickingTooltip(tooltip,s,db)
    local nowLimit,nextLimit=db.lockCurrent,db.lockNext
    if nowLimit==0 and nextLimit==0 then return end
    local expanded=IsShiftKeyDown and IsShiftKeyDown()
    if expanded then
        if nowLimit>0 then nowLimit=#routes end
        if nextLimit>0 then nextLimit=#routes end
    end
    local faction=UnitFactionGroup("player")
    local current,upcoming=NS.LockpickingRoutes(s.rank,faction)
    if s.rank>=s.cap then
        tooltip:AddLine(" ")
        if s.cap<300 then
            tooltip:AddLine("Stufenlimit erreicht – Charakter weiterleveln.",1,.82,.39,true)
        else
            tooltip:AddLine("Schlossknacken vollständig ausgebaut.",1,.82,.39)
        end
    end
    if nowLimit>0 and #current>0 then
        tooltip:AddLine(" ")
        tooltip:AddLine("Empfohlene Truhen zum Skillen",1,.82,.39)
        for i=1,math.min(nowLimit,#current) do addRoute(tooltip,current[i],s.rank,false) end
    end
    if nextLimit>0 and #upcoming>0 then
        tooltip:AddLine(" ")
        tooltip:AddLine("Weitere Truhen ab",1,.82,.39)
        for i=1,math.min(nextLimit,#upcoming) do addRoute(tooltip,upcoming[i],s.rank,true) end
    end
    if nowLimit>0 and s.rank<300 then
        local box
        for _,r in ipairs(junkboxes) do if r[1]<=s.rank then box=r end end
        if box then
            tooltip:AddLine(" ")
            tooltip:AddLine("Taschendiebstahl",1,.82,.39)
            tooltip:AddDoubleLine(localized(box[2],box[3]),"ab "..box[1],.90,.86,.75,.90,.86,.75)
        end
    end
    tooltip:AddLine("Fundorte und Skillbereiche: Forever-Richtwerte",.65,.65,.65,true)
    if not expanded then tooltip:AddLine("Shift: vollständige Vorschau",.85,.75,.49) end
end
