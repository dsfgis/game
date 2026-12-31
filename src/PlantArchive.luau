-- Server only. A future ownership provider supplies its records via attach.
-- No starter set, network grant, storage writes or derivation from the battle roster.
local Book=require(game:GetService("ReplicatedStorage"):WaitForChild("PlantBook"))
local Archive={}
local records={}
local function copy(source)
    local out={}
    if type(source)=="table" then
        for _,id in ipairs(Book.order) do
            if type(source[id])=="table" then out[id]=Book.read(source[id],id) end
        end
    end
    return out
end
local notify
function Archive.onChanged(callback)
    notify=callback
end
function Archive.attach(player,owned)
    records[player]=copy(owned)
    if notify then notify(player) end
end
function Archive.snapshot(player)
    return copy(records[player])
end
function Archive.clear(player)
    records[player]=nil
end
function Archive.configure(player,request)
    return Book.configure(records[player],request)
end
function Archive.chooseForm(player,form,id)
    return Book.chooseForm(records[player] and records[player][id or "Pea"],form,id)
end
function Archive.look(player,id)
    return Book.look(records[player] and records[player][id])
end
function Archive.finish(player,id,won)
    local earned=Book.reward(records[player] and records[player][id],won)
    if earned then
        earned.id=id
        if notify then notify(player) end
    end
    return earned
end
return Archive
