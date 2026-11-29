-- LiveWire Compatibility: gate kind "menu" (ADR-002, D05, D04 bis), client only. After the
-- target mods have filled the world context menu, every option OF THE TARGET MOD whose target or
-- parameters hold a machine of the gate that is not powered stays visible but greyed, with the
-- reason as tooltip. It stops a use before anything is paid or started. Submenus are searched too.
--   name     label used in log lines (required)
--   machine  optional function(option) -> machine or nil, for options that carry the machine
--            elsewhere (in a closure's list of clicked objects, ...); the default reading of
--            target and param1..param10 still applies to every gate
-- An option belongs to the target mod when the function it runs was written in a file of one of
-- the profile's mods (getFilenameOfClosure, under the mod's folder). The options of the game and
-- of every other mod that carry the same machine (plumb it, wire it to a breaker board, pick it
-- up, our own switch) are never greyed: an unpowered machine must stay connectable.
require "LiveWireCompatibility/LWC_Gates"
local G = LiveWireCompat.Gates

local M = G.menu or { gates = {}, names = {}, hooked = false }
G.menu = M
local PARAMS = { "target", "param1", "param2", "param3", "param4", "param5", "param6", "param7", "param8",
    "param9", "param10" }
-- Submenu depth searched (vanilla menus nest two or three levels).
local MAX_DEPTH = 4

-- Same spelling for the two sides of a path comparison (the game writes Lua file names with "/",
-- LuaManager.RunLuaInternal; a mod folder keeps the separators of the system).
local function normal(path)
    return string.lower((string.gsub(path, "\\", "/")))
end

-- Folders of the active mods of a profile, each ending with "/".
function M.roots(profile)
    local roots = {}
    for i = 1, #profile.mods do
        local info = getModInfoByID(profile.mods[i])
        local dir = info and info:getDir()
        if dir and dir ~= "" then
            dir = normal(dir)
            if string.sub(dir, -1) ~= "/" then dir = dir .. "/" end
            roots[#roots + 1] = dir
        end
    end
    return roots
end

local function fileOf(fn)
    return getFilenameOfClosure(fn)
end

-- File of the function an option runs, or nil. A function of the target mod our gates wrapped
-- (kind "call") is read under our wrappers. getFilenameOfClosure only takes a Lua function: a
-- Java function given as handler raises, hence the protected call.
function M.source(option)
    local fn = option.onSelect
    if type(fn) ~= "function" then return nil end
    while G.inner[fn] do fn = G.inner[fn] end
    local ok, file = pcall(fileOf, fn)
    if not ok or type(file) ~= "string" then return nil end
    return normal(file)
end

local function under(file, roots)
    for i = 1, #roots do
        if string.sub(file, 1, #roots[i]) == roots[i] then return true end
    end
    return false
end

local function blockedIn(option, gate)
    for i = 1, #PARAMS do
        local v = option[PARAMS[i]]
        if v ~= nil and G.blocked(v, gate.ids) then return v end
    end
    local v = gate.machine and gate.machine(option)
    if v ~= nil and G.blocked(v, gate.ids) then return v end
    return nil
end

local function blockedMachine(option)
    local file = M.source(option)
    if not file then return nil end
    for i = 1, #M.gates do
        local gate = M.gates[i]
        if under(file, gate.roots) then
            local machine = blockedIn(option, gate)
            if machine then return machine end
        end
    end
    return nil
end

local function grey(option, machine)
    option.notAvailable = true
    local tip = ISWorldObjectContextMenu.addToolTip()
    tip:setName(option.name)
    tip.description = getText(G.reasonKey(machine))
    option.toolTip = tip
end

function M.scan(context, depth)
    if not context or depth > MAX_DEPTH then return end
    for i = 1, context.numOptions - 1 do
        local option = context.options[i]
        if option then
            local machine = blockedMachine(option)
            if machine then
                grey(option, machine)
            elseif option.subOption then
                M.scan(context:getSubMenu(option.subOption), depth + 1)
            end
        end
    end
end

function M.onFill(playerNum, context, worldObjects, test)
    if test then return end
    M.scan(context, 1)
end

local function validate(g)
    return type(g.name) == "string" and g.name ~= "" and (g.machine == nil or type(g.machine) == "function")
end

local function install(g, profile)
    if isServer and isServer() then return true end
    if not M.names[g.name] then
        M.names[g.name] = true
        M.gates[#M.gates + 1] = { ids = G.ids(g), roots = M.roots(profile), machine = g.machine }
    end
    if not M.hooked and Events and Events.OnFillWorldObjectContextMenu then
        M.hooked = true
        Events.OnFillWorldObjectContextMenu.Add(M.onFill)
    end
    return true
end

G.register("menu", { validate = validate, install = install })
