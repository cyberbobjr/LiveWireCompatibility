-- Diagnosis (solo): does LiveWire's "Show consumers" view highlight the machines declared by
-- LiveWire Compatibility? An inverter, an FA2 hot dog roller, a Project Arcade cabinet and a
-- vanilla fridge (control) are placed next to the player; the view is opened (direct call of
-- LiveWire.NetworkView.show, as the inverter menu does); rows and highlights are reported.
local H = {}
local lines, okAll = {}, true
local S = { phase = "start" }
local INVERTER, HOTDOG, CABINET, FRIDGE = "batman_livewire_01_12", "location_shop_fossoil_01_10", "pa_arcades_0",
    "appliances_refrigeration_01_0"

local function rec(ok, msg, detail)
    if not ok then okAll = false end
    lines[#lines + 1] = (ok and "PASS " or "FAIL ") .. msg .. (detail ~= nil and (" - " .. tostring(detail)) or "")
end
local function info(msg, detail) lines[#lines + 1] = "INFO " .. msg .. " - " .. tostring(detail) end

local function clearZombies()
    local list = getCell():getZombieList()
    for i = list:size() - 1, 0, -1 do
        local z = list:get(i)
        z:removeFromWorld(); z:removeFromSquare()
    end
end

local function freeSquares(n)
    local out, x0, y0 = {}, math.floor(S.p:getX()), math.floor(S.p:getY())
    for r = 1, 8 do
        for dy = -r, r do
            for dx = -r, r do
                if math.max(math.abs(dx), math.abs(dy)) == r then
                    local sq = getCell():getGridSquare(x0 + dx, y0 + dy, 0)
                    if sq and sq:isFree(false) and sq:isSolidFloor() and sq:getRoom() and sq:getObjects():size() <= 1 then
                        out[#out + 1] = sq
                        if #out >= n then return out end
                    end
                end
            end
        end
    end
    return out
end

local function place(sq, sprite)
    local props = ISMoveableSpriteProps.new(getSprite(sprite))
    return props:placeMoveableInternal(S.p, sq, props:instanceItem(sprite), sprite)
end

function H.start(ctx)
    S.p = getPlayer()
    S.p:setGodMod(true); S.p:setInvisible(true)
    clearZombies()
    S.errors = getLuaDebuggerErrorCount()
    local sqs = freeSquares(4)
    if #sqs < 4 then rec(false, "four free indoor squares", #sqs); return true end
    local invObj = place(sqs[1], INVERTER)
    local m = invObj and LiveWire.Marks.get(invObj)
    S.inv = m and LiveWire.Registry.device(m.id)
    rec(S.inv ~= nil, "inverter placed and registered")
    S.objs = { hotdog = place(sqs[2], HOTDOG), cabinet = place(sqs[3], CABINET), fridge = place(sqs[4], FRIDGE) }
    for name, o in pairs(S.objs) do
        info(name, o and (o:getSprite():getName() .. " consumer=" .. tostring(LiveWire.API.consumer(o))
            .. " class=" .. tostring(getClassSimpleName and getClassSimpleName(o) or "?")) or "not placed")
    end
    S.at, S.phase = getTimestampMs(), "measure"
    return true
end

function H.done(ctx)
    clearZombies()
    if not S.inv then return true end
    local now = getTimestampMs()
    if S.phase == "measure" then
        LiveWire.Demand.invalidate(S.inv.id)
        LiveWire.Demand.measure(S.inv, true)
        local e = LiveWire.Demand.entry(S.inv.id)
        if not (e and e.measured) and now - S.at < 20000 then return false end
        S.phase, S.at = "show", now
        LiveWire.NetworkView.show(S.inv.id, "consumers")
        return false
    end
    if S.phase == "show" then
        local snap = LiveWire.Client.snapshot(S.inv.id)
        local rows = snap and snap.consumers or {}
        if (#rows == 0 or now - S.at < 3000) and now - S.at < 20000 then return false end
        local e = LiveWire.Demand.entry(S.inv.id)
        local inList = {}
        for i, o in ipairs(e and e.objects or {}) do
            for name, x in pairs(S.objs) do
                if x == o then inList[name] = string.format("index %d reading %s onGrid %s", i,
                    tostring(e.readings and e.readings[i]), tostring(e.onGrid and e.onGrid[i])) end
            end
        end
        local idx = S.p:getPlayerNum()
        for name, o in pairs(S.objs) do
            local row
            local sprite = o:getSprite():getName()
            local sq = o:getSquare()
            for _, d in ipairs(rows) do
                if d.sprite == sprite and d.x == sq:getX() and d.y == sq:getY() then row = d end
            end
            info(name .. " in inverter list", inList[name] or "no")
            info(name .. " row", row and string.format("w=%s served=%s grid=%s owned=%s objectIndex=%s/%s",
                tostring(row.w), tostring(row.served), tostring(row.grid), tostring(row.owned),
                tostring(row.objectIndex), tostring(o:getObjectIndex())) or "none")
            local resolved = row and LiveWire.NetworkView.consumerObject(row)
            info(name .. " resolved by the view", resolved == o and "same object" or tostring(resolved))
            rec(o:isHighlighted(idx), name .. " highlighted")
        end
        info("rows", #rows)
        rec(getLuaDebuggerErrorCount() == S.errors, "no Lua error", getLuaDebuggerErrorCount() - S.errors)
        LiveWire.NetworkView.hide()
        return true
    end
    return true
end

function H.result(ctx)
    return { ok = okAll, summary = "consumers view highlights" .. (okAll and " PASS" or " FAIL"), lines = lines }
end
return H
