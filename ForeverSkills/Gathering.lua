local _, NS = ...
-- WoW Forever gathering nodes. {German name, English name, minimum, yellow, green, grey}
-- Source notes and known data limitations: README.txt. Not an authoritative server API.
local nodes = {
    [182] = {
        {"Friedensblume","Peacebloom",1,25,65,100},
        {"Silberblatt","Silverleaf",1,25,65,100},
        {"Erdwurzel","Earthroot",15,40,80,115},
        {"Maguskönigskraut","Mageroyal",50,75,115,150},
        {"Wilddornrose","Briarthorn",70,95,135,170},
        {"Würgetang","Stranglekelp",85,110,150,185},
        {"Beulengras","Bruiseweed",100,125,165,200},
        {"Wildstahlblume","Wild Steelbloom",115,140,180,215},
        {"Grabmoos","Grave Moss",120,145,185,220},
        {"Königsblut","Kingsblood",125,150,190,225},
        {"Lebenswurz","Liferoot",150,175,215,250},
        {"Blassblatt","Fadeleaf",160,185,225,260},
        {"Golddorn","Goldthorn",170,195,235,270},
        {"Khadgars Schnurrbart","Khadgar's Whisker",185,210,250,285},
        {"Winterbiss","Wintersbite",195,220,260,295},
        {"Feuerblüte","Firebloom",205,230,270,305},
        {"Lila Lotus","Purple Lotus",210,235,275,310},
        {"Arthas' Tränen","Arthas' Tears",220,245,285,320},
        {"Sonnengras","Sungrass",230,255,295,330},
        {"Blindkraut","Blindweed",235,260,300,335},
        {"Geisterpilz","Ghost Mushroom",245,270,310,345},
        {"Gromsblut","Gromsblood",250,275,315,350},
        {"Goldener Sansam","Golden Sansam",260,285,325,360},
        {"Traumblatt","Dreamfoil",270,290,340,370},
        {"Bergsilberweisling","Mountain Silversage",280,305,345,380},
        {"Pestblüte","Plaguebloom",285,310,350,385},
        {"Eiskappe","Icecap",290,315,355,390},
        {"Schwarzer Lotus","Black Lotus",300,325,365,400},
    },
    [186] = {
        {"Kupfervorkommen","Copper Vein",1,25,65,100},
        {"Zinnvorkommen","Tin Vein",65,90,130,165},
        {"Silbervorkommen","Silver Vein",75,100,140,175},
        {"Eisenvorkommen","Iron Deposit",125,150,190,225},
        {"Goldvorkommen","Gold Vein",155,180,220,255},
        {"Mithrilablagerung","Mithril Deposit",175,200,240,275},
        {"Echtsilberablagerung","Truesilver Deposit",230,255,295,330},
        {"Dunkeleisenablagerung","Dark Iron Deposit",230,255,295,330},
        {"Kleines Thoriumvorkommen","Small Thorium Vein",245,270,310,345},
        {"Reiches Thoriumvorkommen","Rich Thorium Vein",275,300,340,375},
        {"Schweres Thoriumvorkommen","Heavy Thorium Vein",300,300,300,300},
    }
}
local colors = {
    {1,.50,.13}, -- Orange: guaranteed skill point after successful gathering
    {1,.82,.16}, -- Yellow: likely
    {.35,.86,.35}, -- Green: possible
    {.65,.65,.65}, -- Grey: no skill point
}
local function difficulty(rank,n)
    if rank>=n[6] then return 4 end
    if rank>=n[5] then return 3 end
    if rank>=n[4] then return 2 end
    return 1
end
local function name(n)
    return GetLocale()=="deDE" and n[1] or n[2]
end
-- Current nodes: orange before yellow before green, closest to current skill.
-- Next nodes: nearest requirement first. Grey nodes never consume a result slot.
function NS.GatheringLists(id,rank)
    local current, upcoming = {},{}
    for _,n in ipairs(nodes[id] or {}) do
        if n[3]>rank then
            upcoming[#upcoming+1]=n
        elseif difficulty(rank,n)<4 then
            current[#current+1]=n
        end
    end
    table.sort(current,function(a,b)
        local ca,cb=difficulty(rank,a),difficulty(rank,b)
        if ca~=cb then return ca<cb end
        if a[3]~=b[3] then return a[3]>b[3] end
        return a[1]<b[1]
    end)
    table.sort(upcoming,function(a,b)
        if a[3]~=b[3] then return a[3]<b[3] end
        return a[1]<b[1]
    end)
    return current,upcoming
end
function NS.AddGatheringTooltip(tooltip,s,db)
    if not nodes[s.id] then return end
    local currentLimit=s.id==182 and db.herbCurrent or db.oreCurrent
    local nextLimit=s.id==182 and db.herbNext or db.oreNext
    if currentLimit==0 and nextLimit==0 then return end
    local expanded=IsShiftKeyDown and IsShiftKeyDown()
    if expanded then
        if currentLimit>0 then currentLimit=#nodes[s.id] end
        if nextLimit>0 then nextLimit=#nodes[s.id] end
    end
    local current,upcoming=NS.GatheringLists(s.id,s.rank)
    if currentLimit>0 then
        tooltip:AddLine(" ")
        if s.rank>=s.cap then
            tooltip:AddLine("Fertigkeitsgrenze erreicht",1,.82,.39)
            if s.cap<300 then tooltip:AddLine("Nächsten Berufsrang erlernen.",.85,.75,.49) end
        else
            tooltip:AddLine("Jetzt zum Skillen",1,.82,.39)
            if #current==0 then tooltip:AddLine("Keine geeigneten Vorkommen in der Liste.",.65,.65,.65) end
            for i=1,math.min(currentLimit,#current) do
                local n=current[i]
                local c=colors[difficulty(s.rank,n)]
                tooltip:AddDoubleLine(name(n),"ab "..n[3],c[1],c[2],c[3],c[1],c[2],c[3])
            end
        end
    end
    if nextLimit>0 and #upcoming>0 then
        tooltip:AddLine(" ")
        tooltip:AddLine("Als Nächstes verfügbar",1,.82,.39)
        for i=1,math.min(nextLimit,#upcoming) do
            local n=upcoming[i]
            tooltip:AddDoubleLine(name(n),string.format("ab %d  (+%d)",n[3],n[3]-s.rank),1,.38,.32,1,.38,.32)
        end
    end
    tooltip:AddLine("Grundskill · Richtwerte für Forever",.65,.65,.65)
    if not expanded then tooltip:AddLine("Shift: vollständige Vorschau",.85,.75,.49) end
end

