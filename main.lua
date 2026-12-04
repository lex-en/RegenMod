local rates = {fast = 1, medium = 3, slow = 6}
local modes = {}
local times = {}
local pick = nil
local shouldrefresh = true
local refreshui

local function updatetickrate()
    for _, mode in pairs(modes) do
        if mode == "Invincible" then
            tm.os.SetModTargetDeltaTime(1 / 60)
            return
        end
    end
    tm.os.SetModTargetDeltaTime(0.25)
end

local function button(id, a, b, c, d)
    tm.playerUI.AddUIButton(id, a, b, c, d)
end

local function label(id, text)
    tm.playerUI.AddUILabel(0, id, text)
end

local function goback(pl)
    if pl.playerId ~= 0 then return end
    pick = nil
    refreshui()
end

local function setspeed(pl)
    if pl.playerId ~= 0 or pick == nil then return end
    local mode = pl.data
    if mode ~= "off" and mode ~= "Invincible" and not rates[mode] then return end
    modes[pick] = mode
    times[pick] = 0
    local speed = mode == "Invincible" and "really fast" or mode
    tm.playerUI.ShowIntrusiveMessageForPlayer(pick, "RepairMod", "<color=green>Your repair speed is now: " .. speed .. ". </color>Download RepairMod on the workshop.", 5)
    updatetickrate()
    refreshui()
end

local function open(pl)
    if pl.playerId ~= 0 then return end
    local id = tonumber(pl.data)
    for _, player in ipairs(tm.players.CurrentPlayers()) do
        if player.playerId == id then
            pick = id
            refreshui()
            return
        end
    end
    shouldrefresh = true
end

refreshui = function()
    tm.playerUI.ClearUI(0)
    local list = tm.players.CurrentPlayers()
    local found = false
    if pick ~= nil then
        for _, player in ipairs(list) do
            if player.playerId == pick then
                found = true
                local mode = modes[pick] or "off"
                label("title", "<noparse>" .. player.playerName)
                button(0, "Invincible", mode == "Invincible" and "<color=green>Really fast (laggy)" or "Really fast (laggy)", setspeed, "Invincible")
                button(0, "fast", mode == "fast" and "<color=green>Fast" or "Fast", setspeed, "fast")
                button(0, "medium", mode == "medium" and "<color=green>Medium" or "Medium", setspeed, "medium")
                button(0, "slow", mode == "slow" and "<color=green>Slow" or "Slow", setspeed, "slow")
                button(0, "off", mode == "off" and "<color=green>Off" or "Off", setspeed, "off")
                button(0, "back", "Back", goback, nil)
                break
            end
        end
    end
    if not found then
        pick = nil
        for _, pl in ipairs(list) do
            button(0, pl.playerId, "<noparse>" .. pl.playerName, open, pl.playerId)
        end
    end
    shouldrefresh = false
end

tm.players.OnPlayerJoined.add(function(pl)
    tm.playerUI.ShowIntrusiveMessageForPlayer(pl.playerId, "RepairMod", "<color=#20a0de>RepairMod is now active. It repairs your creations. Download it on workshop.", 6)
    modes[pl.playerId] = nil
    times[pl.playerId] = nil
    shouldrefresh = true
end)

tm.players.OnPlayerLeft.add(function(pl)
    modes[pl.playerId] = nil
    times[pl.playerId] = nil
    updatetickrate()

    if pick == pl.playerId then
        pick = nil
    end

    shouldrefresh = true
end)

tm.os.SetModTargetDeltaTime(0.25)

function update()
    if shouldrefresh then refreshui() end
    for _, player in ipairs(tm.players.CurrentPlayers()) do
        local id = player.playerId
        local mode = modes[id] or "off"
        local rate = rates[mode]
        if rate or mode == "Invincible" then
            if rate then 
                times[id] = (times[id] or 0) + tm.os.GetModDeltaTime() 
            end
            
            if mode == "Invincible" or times[id] >= rate then
                if rate then 
                    times[id] = times[id] % rate 
                end

                for _, builds in ipairs(tm.players.GetPlayerStructures(id)) do
                    for _, block in ipairs(builds.GetBlocks()) do
                        if block.Exists() and (block.IsDamaged() or (mode == "Invincible" and block.IsDead())) then
                            block.Revive()
                        end
                    end
                end
            end
        end
    end
end
