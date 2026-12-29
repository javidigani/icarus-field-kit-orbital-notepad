-- How a player's game and the server talk to each other. No new network messages can be added
-- to the game from Lua, so two of its own are used:
-- * Player to server: the request behind the game's sign window (Proxy_UpdateSignText), aimed at
--   the exchange. An exchange is no sign, so the game itself does nothing with it.
-- * Server to player: the engine's ClientMessage, with this mod's name as the message type.

-- NAME is the mod's earlier folder name. It stays, so that a player and a server can have versions
-- from before and after the folder was renamed.
local Protocol = { NAME = "IcarusOrbitalNotepad", MAX_BYTES = 2000 }

function Protocol.clean(text) return (text:gsub("\r\n?", "\n")) end

-- A request. ticket: the player's number for this exchange, sent back in the answer.
-- text: nil to only read. rev: the version of the list that the text was based on.
function Protocol.packRequest(ticket, rev, text)
    local head = Protocol.NAME .. " " .. (text and "set" or "get") .. " " .. ticket .. " " .. rev
    return head .. "\n" .. (text or "")
end

function Protocol.unpackRequest(message)
    local head, text = Protocol.clean(message):match("^([^\n]*)\n(.*)$")
    if not head then return nil end
    local name, verb, ticket, rev = head:match("^(%S+) (%a+) (%d+) (%d+)$")
    if name ~= Protocol.NAME then return nil end
    return { ticket = tonumber(ticket), rev = tonumber(rev), text = verb == "set" and text or nil }
end

function Protocol.packAnswer(ticket, rev, text) return ticket .. " " .. rev .. "\n" .. text end

function Protocol.unpackAnswer(message)
    local ticket, rev, text = Protocol.clean(message):match("^(%d+) (%d+)\n(.*)$")
    if not ticket then return nil end
    return { ticket = tonumber(ticket), rev = tonumber(rev), text = text }
end

return Protocol
