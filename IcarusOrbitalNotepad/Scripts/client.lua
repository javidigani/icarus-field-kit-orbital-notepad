-- The player's half of the connection: asks the server for the list, sends changes, and
-- remembers the server's last answer.

local Protocol = require("protocol")
local UI = require("ui")

local Client = { log = function(_) end }

local shared = nil          -- the server's last answer { rev, text }, or nil before the first one
local ticket = 0            -- one for each world, so a late answer from the last one is ignored

function Client.forget() shared, ticket = nil, ticket + 1 end

-- The text of the list, or nil before the first answer. A server without the mod never answers.
function Client.text() return shared and shared.text end

-- path: any exchange in the prospect, because the request needs one to aim at.
local function send(pc, path, text)
    local exchange = StaticFindObject(path)
    if not UI.valid(exchange) then return end
    local message = Protocol.packRequest(ticket, shared and shared.rev or 0, text)
    pc.BP_NetworkProxyComponent:Proxy_UpdateSignText(FText(message),
        { R = 1, G = 1, B = 1, A = 1 }, exchange, { RowName = FName("None"), DataTableName = FName("None") })
end

-- Asks the server for the shared list.
function Client.ask(pc, path) send(pc, path, nil) end

-- Sends a new text for the list. Only possible after the first answer.
function Client.save(pc, path, text)
    send(pc, path, text)
    Client.log("sent " .. #text .. " bytes, based on version " .. shared.rev)
end

local function onMessage(_, message, kind)
    local ok, err = pcall(function()
        if kind:get():ToString() ~= Protocol.NAME then return end
        local answer = Protocol.unpackAnswer(message:get():ToString())
        if not answer or answer.ticket ~= ticket then return end
        if not shared then Client.log("first answer from the server, version " .. answer.rev) end
        shared = { rev = answer.rev, text = answer.text }
    end)
    if not ok then Client.log("error in an answer: " .. tostring(err)) end
end

function Client.start() RegisterHook("/Script/Engine.PlayerController:ClientMessage", onMessage) end

return Client
