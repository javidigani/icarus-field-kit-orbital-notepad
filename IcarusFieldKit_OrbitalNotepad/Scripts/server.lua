-- The server's half: answers players' requests and keeps the lists (store.lua). It also runs
-- in the game of a player who plays alone or hosts.

local Protocol = require("protocol")
local Store = require("store")
local UI = require("ui")

local Server = { log = function(_) end }

local REQUEST = "/Game/BP/Player/BP_NetworkProxyComponentSurvival.BP_NetworkProxyComponentSurvival_C:Proxy_UpdateSignText"
local EXCHANGES = { BP_Exotic_Delivery_Interface_C = true, BP_Advanced_Exotic_Delivery_Interface_C = true }

local valid = UI.valid
local hooked = false

-- Players who have asked for the list: { prospect, ticket } by the path of their controller. They
-- have the mod, so they are told about every change without asking again.
local players = {}

local function tell(controller, ticket, list)
    controller:ClientMessage(Protocol.packAnswer(ticket, list.rev, list.text), FName(Protocol.NAME), 0)
end

local function tellOthers(sender, prospect, list)
    local gone = {}
    for path, player in pairs(players) do
        local controller = StaticFindObject(path)
        if not valid(controller) then
            gone[#gone + 1] = path
        elseif path ~= sender and player.prospect == prospect then
            tell(controller, player.ticket, list)
        end
    end
    for _, path in ipairs(gone) do players[path] = nil end
end

local function answer(controller, request)
    local prospect, path = UI.prospect(controller), UI.pathOf(controller)
    local list = Store.everyone:get(prospect)
    players[path] = { prospect = prospect, ticket = request.ticket }
    local changed = request.text and #request.text <= Protocol.MAX_BYTES
        and Store.everyone:set(prospect, request.rev, request.text)
    tell(controller, request.ticket, list)
    if changed then
        Server.log("list changed, version " .. list.rev .. ", " .. #list.text .. " bytes")
        tellOthers(path, prospect, list)
    end
end

local lastError = nil
local function onRequest(context, text, _, target)
    local ok, err = pcall(function()
        local request = Protocol.unpackRequest(text:get():ToString())
        if not request then return end          -- a real sign
        local controller, exchange = context:get():GetOwner(), target:get()
        if not valid(controller) or not controller:HasAuthority() or not valid(exchange) then return end
        if EXCHANGES[exchange:GetClass():GetFName():ToString()] then answer(controller, request) end
    end)
    err = not ok and tostring(err) or nil
    if err and err ~= lastError then Server.log("error: " .. err) end
    lastError = err
end

-- The game loads the request's class with the first map, so keep trying until it is there.
function Server.start()
    if hooked or not valid(StaticFindObject(REQUEST)) then return end
    RegisterHook(REQUEST, onRequest)
    hooked = true
    Server.log("ready to keep lists")
end

return Server
