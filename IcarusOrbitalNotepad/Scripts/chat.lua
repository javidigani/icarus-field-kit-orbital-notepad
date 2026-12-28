-- The !todo command: a player types it in the game's chat, and the server answers that player
-- with the list, as chat messages. It needs the mod only on the server.

local Store = require("store")
local UI = require("ui")

local Chat = { log = function(_) end, PAGE_LINES = 10 }

local CHAT = "/Script/Icarus.IcarusPlayerController:ServerSendChatMessage"
local valid = UI.valid

-- The page that a chat message asks for, or nil when it isn't the command.
function Chat.parse(message)
    local page = message:lower():match("^%s*!todo%s*$") and "1" or message:lower():match("^%s*!todo%s+(%d+)%s*$")
    return page and math.max(1, math.tointeger(tonumber(page)) or 1)
end

-- The chat messages that show one page of a list. Empty lines are left out.
function Chat.answer(text, page)
    local lines = {}
    for line in text:gmatch("[^\r\n]+") do
        if line:find("%S") then lines[#lines + 1] = line end
    end
    if #lines == 0 then return { "The to-do list is empty." } end
    local pages = (#lines + Chat.PAGE_LINES - 1) // Chat.PAGE_LINES
    page = math.min(page, pages)
    local head = "To-do list"
    if pages > 1 then head = head .. ", page " .. page .. " of " .. pages end
    if page < pages then head = head .. " (!todo " .. page + 1 .. " for more)" end
    local first = (page - 1) * Chat.PAGE_LINES + 1
    return { head .. ":", table.unpack(lines, first, math.min(first + Chat.PAGE_LINES - 1, #lines)) }
end

local asked = nil           -- the page asked for by the message being sent right now

local function before(_, message)
    asked = nil
    local ok, result = pcall(function() return Chat.parse(message:get():ToString()) end)
    if ok then asked = result else Chat.log("error in a chat message: " .. tostring(result)) end
end

-- Answers after the game has handled the message, so the command shows above the answer.
local function after(context)
    local page = asked
    asked = nil
    if not page then return end
    local ok, err = pcall(function()
        local controller = context:get()
        -- On a player's PC the same function only passes the message on to the server.
        if not valid(controller) or not controller:HasAuthority() then return end
        local read, list = pcall(function() return Store.get(UI.prospect(controller)) end)
        if not read then Chat.log("error: " .. tostring(list)) end
        local messages = read and Chat.answer(list.text, page) or { "The to-do list can't be read right now." }
        for _, line in ipairs(messages) do controller:ClientReceiveServerMessage(line) end
        Chat.log("answered !todo in chat with " .. #messages .. " messages")
    end)
    if not ok then Chat.log("error in !todo: " .. tostring(err)) end
end

local hooked = false
function Chat.start()
    if hooked or not valid(StaticFindObject(CHAT)) then return end
    RegisterHook(CHAT, before, after)
    hooked = true
    Chat.log("ready for !todo in chat")
end

return Chat
