-- ============================================================
--  FRAT TYCOON -- auto script v5 (undetected profile, PC)
--  Parties: throws the MOST EXPENSIVE event you can afford
--  (bigger party -> more guests -> more cash + rep).
--  place 89178678873624 | SpherixBlue
--  UI-driven game: clicks the real sidebar menus (Upgrades /
--  Build / Events / claim popups). Scans PlayerGui AND
--  Workspace (SurfaceGuis). Never clicks R$ items.
--  4s after exec it auto-copies the visible button list to
--  your CLIPBOARD -- paste it in chat for exact tuning.
--  No getconnections, no setreadonly, no fast flags, no teleport,
--  no speed hack, no remote spam, randomized pacing throughout.
-- ============================================================

local FLAG = "FratTycoonAuto_v5"
for _, oldFlag in ipairs({ "FratTycoonAuto_v1", "FratTycoonAuto_v2", "FratTycoonAuto_v3", "FratTycoonAuto_v4", "FratTycoonAuto_v5" }) do
    if getgenv()[oldFlag] then
        getgenv()[oldFlag].Stop = true
    end
end
task.wait(0.3)
local G = { Stop = false }
getgenv()[FLAG] = G

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local workspace = game:GetService("Workspace")

local function rand(a, b) return a + math.random() * (b - a) end
local function up(s) return (tostring(s)):upper() end
local function hit(text, words)
    text = up(text)
    for i = 1, #words do
        if text:find(words[i], 1, true) then return true end
    end
    return false
end

local states = {
    collect  = true,
    upgrades = true,
    party    = true,
    claim    = true,
    antiafk  = true,
}

local CASH_WORDS  = { "CASH", "MONEY", "COIN", "BALANCE" }
local COLLECT_WORDS = { "CASH", "COIN", "MONEY", "DROP", "BAG", "DOLLAR" }
local BUY_WORDS   = { "UPGRADE", "BUY", "BUILD", "PURCHASE", "IMPROVE", "HIRE", "RUSH", "ADD" }
local COST_BAN    = { "R$", "ROBUX", "VIP", "PREMIUM", "DEV PRODUCT", "ALUMNI", "GAME PASS" }
local NAV_BAN     = { "BACK", "CLOSE", "EXIT", "PREVIEW", "SHARE", "INFO", "HELP", "CHAT", "PHONE" }
local PARTY_WORDS = { "PARTY", "THROW", "HOST", "GAME DAY", "KEG", "TOURNAMENT", "COMPETE", "JOIN", "MATCH" }
local PARTY_BAN   = { "END", "STOP", "LEAVE", "CANCEL", "HISTORY", "SKIP", "PREVIEW", "SHARE", "BACK", "CLOSE", "TAP", "SOMETHING" }
local CONFIRM_WORDS = { "YES", "CONFIRM", "GO", "PROCEED", "OK" }
local CLAIM_WORDS = { "CLAIM", "COLLECT", "DAILY", "REWARD", "PAYDAY", "DUES" }
local CLAIM_BAN   = { "R$", "ROBUX", "PRESTIGE", "RESET", "CANCEL" }

local lastLog = "boot"
local function log(s) lastLog = tostring(s) end

-- ---------------- basic helpers ----------------

local function charRoot()
    local ch = player.Character
    if not ch then return nil, nil, nil end
    return ch, ch:FindFirstChildOfClass("Humanoid"), ch:FindFirstChild("HumanoidRootPart")
end

local function inCharacter(inst)
    for _, p in ipairs(Players:GetPlayers()) do
        local ch = p.Character
        if ch and inst:IsDescendantOf(ch) then return true end
    end
    return false
end

local function walkTo(hum, pos, timeout)
    if not hum or hum.Health <= 0 then return false end
    hum:MoveTo(pos)
    local deadline = os.clock() + (timeout or 10)
    while os.clock() < deadline and not G.Stop do
        local _, h2, hrp = charRoot()
        if not hrp or not h2 or h2.Health <= 0 then return false end
        if (hrp.Position - pos).Magnitude < 7 then return true end
        hum:MoveTo(pos)
        task.wait(0.1)
    end
    return false
end

local function collectTouch(hrp, part)
    pcall(function()
        firetouchinterest(hrp, part, 0)
        task.wait(0.05)
        firetouchinterest(hrp, part, 1)
    end)
end

local function getUiParent()
    local ok, hui = pcall(function() return gethui() end)
    if ok and hui then return hui end
    return player:FindFirstChildOfClass("PlayerGui") or game:GetService("CoreGui")
end

local scriptFrame = nil

local function isVisible(inst)
    local v = inst
    while v do
        if v.Visible == false then return false end
        v = v.Parent
    end
    return true
end

local function isOurs(b)
    return scriptFrame and b:IsDescendantOf(scriptFrame)
end

local function allButtons()
    local out = {}
    for _, root in ipairs({ getUiParent(), workspace }) do
        for _, b in ipairs(root:GetDescendants()) do
            if (b:IsA("TextButton") or b:IsA("ImageButton")) and isVisible(b) and not isOurs(b) then
                out[#out + 1] = b
            end
        end
    end
    return out
end

local function findButtons(words, exclude, limit)
    local out = {}
    for _, b in ipairs(allButtons()) do
        local t = b.Name .. " " .. (b.Text or "")
        if hit(t, words) and not (exclude and hit(t, exclude)) then
            out[#out + 1] = b
            if limit and #out >= limit then break end
        end
    end
    return out
end

local function findButton(words, exclude, exact)
    for _, b in ipairs(allButtons()) do
        if exact then
            local t = up(b.Text)
            local matched = false
            for _, w in ipairs(words) do
                if t == up(w) then matched = true end
            end
            if matched and not (exclude and hit(t, exclude)) then return b end
        else
            local t = b.Name .. " " .. (b.Text or "")
            if hit(t, words) and not (exclude and hit(t, exclude)) then return b end
        end
    end
end

local function clickButton(b)
    pcall(function()
        b.MouseButton1Down:Fire()
        b.MouseButton1Up:Fire()
        b.MouseButton1Click:Fire()
        b.Activated:Fire()
    end)
end

local function pressConfirm()
    for _ = 1, 3 do
        local b = findButton(CONFIRM_WORDS, { "R$", "ROBUX", "RESET", "CANCEL", "LEAVE", "BUY ROBUX" }, true)
        if not b then break end
        clickButton(b)
        log("confirmed popup")
        task.wait(rand(0.4, 0.8))
    end
end

local function subtreeText(b)
    local parts = { b.Name }
    if b:IsA("TextButton") then parts[#parts + 1] = b.Text end
    for _, d in ipairs(b:GetDescendants()) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
            parts[#parts + 1] = d.Text
        end
    end
    return table.concat(parts, " | ")
end

local function parseMoney(text)
    text = up(tostring(text))
    local num, suf = text:match("%$%s*(%d[0-9,]*)%s*([KM]?)")
    if not num then return nil end
    local v = tonumber((num:gsub(",", "")))
    if not v then return nil end
    if suf == "M" then
        v = v * 1e6
    elseif suf == "K" then
        v = v * 1e3
    end
    return v
end

local function readCash()
    local ls = player:FindFirstChild("leaderstats") or player:FindFirstChild("Leaderstats")
    if ls then
        for _, v in ipairs(ls:GetChildren()) do
            if (v:IsA("IntValue") or v:IsA("NumberValue")) and hit(v.Name, CASH_WORDS) then
                return v.Value
            end
        end
    end
    local named, biggest = nil, nil
    for _, root in ipairs({ getUiParent(), workspace }) do
        for _, l in ipairs(root:GetDescendants()) do
            if (l:IsA("TextLabel") or l:IsA("TextButton")) and isVisible(l) and not isOurs(l) then
                local m = parseMoney(l.Text)
                if m then
                    if hit(l.Name, CASH_WORDS) then
                        if not named or m > named then named = m end
                    elseif not biggest or m > biggest then
                        biggest = m
                    end
                end
            end
        end
    end
    return named or biggest
end

-- ---------------- clipboard UI dump (the diagnostic) ----------------

local function uiDumpText()
    local lines = {}
    lines[#lines + 1] = "[FratAuto v4] visible buttons:"
    local n = 0
    for _, b in ipairs(allButtons()) do
        local chain = {}
        local v = b
        local depth = 0
        while v and depth < 4 do
            chain[#chain + 1] = v.Name
            v = v.Parent
            depth = depth + 1
        end
        local t = (b.Text or ""):gsub("%s+", " "):sub(1, 48)
        lines[#lines + 1] = string.format("[%d] %s | %s | via %s", n, b.Name, t, table.concat(chain, " <- "))
        n = n + 1
        if n >= 250 then
            lines[#lines + 1] = "... truncated at 250"
            break
        end
    end
    return table.concat(lines, "\n"), n
end

local function dumpToClipboard()
    local txt, n = uiDumpText()
    pcall(function() setclipboard(txt) end)
    log("UI list (" .. n .. " btns) COPIED to clipboard")
    return n
end

task.delayed(4, function()
    if not G.Stop then dumpToClipboard() end
end)

-- ---------------- purchasing ----------------

local function bestPurchasable(cash, clicks, requireBuyWord, ban)
    ban = ban or COST_BAN
    local best, bestCost, bestScore
    for _, b in ipairs(allButtons()) do
        local t = subtreeText(b)
        if not hit(t, ban) and not hit(b.Name, NAV_BAN) then
            if (not requireBuyWord) or hit(t, BUY_WORDS) then
                local key = b:GetFullName()
                if not (clicks and (clicks[key] or 0) >= 2) then
                    local cost
                    for _, d in ipairs(b:GetDescendants()) do
                        if d:IsA("TextLabel") or d:IsA("TextButton") then
                            local m = parseMoney(d.Text)
                            if m and (not cost or m < cost) then cost = m end
                        end
                    end
                    local own = parseMoney(b.Text or "")
                    if own and (not cost or own < cost) then cost = own end
                    if cost and (not cash or cost <= cash) then
                        if not best or cost < bestScore then
                            best, bestCost, bestScore = b, cost, cost
                        end
                    end
                end
            end
        end
    end
    return best, bestCost
end

local function openTab(name)
    local b = findButton({ name }, nil, true)
    if not b then b = findButton({ name }) end
    if b then
        clickButton(b)
        task.wait(rand(0.6, 1.0))
        return true
    end
    return false
end

local function farmTab(name)
    local cash = readCash()
    if not bestPurchasable(cash, nil, true) then
        if not openTab(name) then
            log("tab not found: " .. name)
            return
        end
        cash = readCash()
    end
    local clicks = {}
    for _ = 1, 40 do
        if G.Stop or not states.upgrades then return end
        local b, cost = bestPurchasable(cash, clicks, true)
        if not b then break end
        local key = b:GetFullName()
        clicks[key] = (clicks[key] or 0) + 1
        clickButton(b)
        log("bought " .. name .. " $" .. tostring(cost))
        pressConfirm()
        if cash and cost then cash = cash - cost end
        task.wait(rand(0.9, 1.7))
    end
end

-- ---------------- events / party ----------------
-- picks the MOST EXPENSIVE affordable event (more guests, more
-- cash + rep). partyFails skips buttons that didn't do anything
-- after 4 tries; the counter resets every 12 party cycles.
local partyFails = {}
local partyCycles = 0

local function pickBestEvent(cash)
    partyCycles = partyCycles + 1
    if partyCycles % 12 == 1 then partyFails = {} end
    local best, bestCost
    for _, b in ipairs(allButtons()) do
        local t = subtreeText(b)
        if hit(t, PARTY_WORDS) and not hit(t, PARTY_BAN) and not hit(t, COST_BAN)
            and not hit(b.Name, NAV_BAN)
            and (partyFails[b:GetFullName()] or 0) < 4 then
            local cost
            for _, d in ipairs(b:GetDescendants()) do
                if d:IsA("TextLabel") or d:IsA("TextButton") then
                    local m = parseMoney(d.Text)
                    if m and (not cost or m > cost) then cost = m end
                end
            end
            local own = parseMoney(b.Text or "")
            if own and (not cost or own > cost) then cost = own end
            cost = cost or 0
            if (not cash or cost <= cash) and (not bestCost or cost > bestCost) then
                best, bestCost = b, cost
            end
        end
    end
    return best, bestCost
end

local function doParty()
    if not openTab("EVENTS") then
        log("no EVENTS tab")
        return
    end
    local cash = readCash()
    local b, cost = pickBestEvent(cash)
    if b then
        partyFails[b:GetFullName()] = (partyFails[b:GetFullName()] or 0) + 1
    else
        -- no named party button affordable: try any $-priced card
        b = bestPurchasable(cash, nil, false, COST_BAN)
    end
    if not b then
        log("EVENTS open but no affordable event")
        task.wait(rand(20, 40))
        return
    end
    clickButton(b)
    local label = (b.Text or "") ~= "" and (b.Text):gsub("%s+", " "):sub(1, 28) or b.Name
    log("throwing biggest: " .. label .. (cost and (" ($" .. tostring(cost) .. ")") or ""))
    task.wait(rand(0.6, 1.0))
    pressConfirm()
    task.wait(rand(20, 40))
end

local function doClaim()
    local b = findButton(CLAIM_WORDS, CLAIM_BAN)
    if b then
        clickButton(b)
        log("claimed: " .. ((b.Text or "") ~= "" and b.Text or b.Name))
        pressConfirm()
        task.wait(rand(4, 8))
    end
end

-- ---------------- main cycle (restart-safe, error-safe) ----------------

task.spawn(function()
    while not G.Stop do
        local ok, err = pcall(function()
            if states.upgrades then
                farmTab("UPGRADES")
                if not G.Stop and states.upgrades then farmTab("BUILD") end
            end
            if states.party and not G.Stop then doParty() end
            if states.claim and not G.Stop then doClaim() end
        end)
        if not ok then log("ERR " .. tostring(err)) end
        task.wait(rand(25, 40))
    end
    log("stopped")
end)

-- ---------------- world loop: touch any cash parts ----------------

task.spawn(function()
    while not G.Stop do
        task.wait(1.2)
        if states.collect then
            local ok, err = pcall(function()
                local _, hum, hrp = charRoot()
                if hum and hrp and hum.Health > 0 then
                    local best, bestDist
                    for _, d in ipairs(workspace:GetDescendants()) do
                        if d:IsA("BasePart") and d.Size.Magnitude <= 10
                            and not inCharacter(d)
                            and hit(d.Name .. " " .. (d.Parent and d.Parent.Name or ""), COLLECT_WORDS) then
                            local dist = (d.Position - hrp.Position).Magnitude
                            if dist < 200 and (not best or dist < bestDist) then
                                best, bestDist = d, dist
                            end
                        end
                    end
                    if best then
                        if bestDist > 6 then walkTo(hum, best.Position, 12) end
                        local _, _, fresh = charRoot()
                        if fresh and best.Parent then
                            collectTouch(fresh, best)
                            log("touched cash part")
                        end
                        task.wait(rand(0.5, 1.1))
                    end
                end
            end)
            if not ok then log("cash ERR " .. tostring(err)) end
        end
    end
end)

-- ---------------- anti-AFK ----------------

task.spawn(function()
    local vu = nil
    pcall(function() vu = game:GetService("VirtualUser") end)
    while not G.Stop do
        task.wait(45)
        if states.antiafk then
            pcall(function() mousemoverel(math.random(-3, 3), math.random(-3, 3)) end)
            if vu then
                pcall(function()
                    vu:CaptureController()
                    vu:ClickButton2(Vector2.new(math.random(100, 400), math.random(100, 400)))
                end)
            end
        end
    end
end)

-- ---------------- GUI ----------------

local uiRoot = getUiParent()
for _, old in ipairs(uiRoot:GetChildren()) do
    if old.Name == "FratAutoUI" then old:Destroy() end
end

local screen = Instance.new("ScreenGui")
screen.Name = "FratAutoUI"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = uiRoot

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(198, 334)
frame.Position = UDim2.new(0, 24, 0.24, 0)
frame.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = screen
scriptFrame = frame

local function corner(inst, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = inst
end
corner(frame)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -40, 0, 26)
title.Position = UDim2.new(0, 10, 0, 4)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(235, 235, 240)
title.Text = "FRAT TYCOON"
title.Parent = frame

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(22, 22)
closeBtn.Position = UDim2.new(1, -28, 0, 6)
closeBtn.BackgroundColor3 = Color3.fromRGB(60, 26, 26)
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.TextColor3 = Color3.fromRGB(240, 200, 200)
closeBtn.AutoButtonColor = false
closeBtn.Parent = frame
corner(closeBtn, 4)
closeBtn.MouseButton1Click:Connect(function()
    G.Stop = true
    if getgenv()[FLAG] == G then getgenv()[FLAG] = nil end
    screen:Destroy()
end)

local rowY = 34
local refreshers = {}
local ON_COLOR = Color3.fromRGB(120, 220, 140)
local OFF_COLOR = Color3.fromRGB(200, 200, 205)

local function toggleRow(label, key)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -16, 0, 26)
    b.Position = UDim2.new(0, 8, 0, rowY)
    b.BackgroundColor3 = Color3.fromRGB(30, 30, 36)
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 13
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.Text = "  " .. label
    b.AutoButtonColor = false
    b.TextColor3 = OFF_COLOR
    b.Parent = frame
    corner(b, 4)
    local function refresh()
        b.Text = "  " .. label .. (states[key] and "   ON" or "   OFF")
        b.TextColor3 = states[key] and ON_COLOR or OFF_COLOR
    end
    refreshers[key] = refresh
    b.MouseButton1Click:Connect(function()
        states[key] = not states[key]
        refresh()
        if refreshers.master then refreshers.master() end
    end)
    refresh()
    rowY = rowY + 30
end

local masterBtn = Instance.new("TextButton")
masterBtn.Size = UDim2.new(1, -16, 0, 26)
masterBtn.Position = UDim2.new(0, 8, 0, rowY)
masterBtn.BackgroundColor3 = Color3.fromRGB(30, 42, 32)
masterBtn.Font = Enum.Font.GothamBold
masterBtn.TextSize = 13
masterBtn.TextXAlignment = Enum.TextXAlignment.Left
masterBtn.AutoButtonColor = false
masterBtn.Parent = frame
corner(masterBtn, 4)
local function refreshMaster()
    local anyOn = false
    for _, v in pairs(states) do
        if v then anyOn = true end
    end
    masterBtn.Text = "  AUTO FARM" .. (anyOn and "   ON" or "   OFF")
    masterBtn.TextColor3 = anyOn and ON_COLOR or OFF_COLOR
end
masterBtn.MouseButton1Click:Connect(function()
    local anyOn = false
    for _, v in pairs(states) do
        if v then anyOn = true end
    end
    local target = not anyOn
    for k in pairs(states) do
        states[k] = target
    end
    for _, fn in pairs(refreshers) do fn() end
end)
refreshers.master = refreshMaster
refreshMaster()
rowY = rowY + 30

toggleRow("Auto Upgrades", "upgrades")
toggleRow("Auto Events", "party")
toggleRow("Auto Claim", "claim")
toggleRow("Touch Cash", "collect")
toggleRow("Anti-AFK", "antiafk")

local dumpBtn = Instance.new("TextButton")
dumpBtn.Size = UDim2.new(1, -16, 0, 26)
dumpBtn.Position = UDim2.new(0, 8, 0, rowY)
dumpBtn.BackgroundColor3 = Color3.fromRGB(36, 36, 44)
dumpBtn.Font = Enum.Font.GothamMedium
dumpBtn.TextSize = 13
dumpBtn.TextXAlignment = Enum.TextXAlignment.Left
dumpBtn.Text = "  Copy UI list (clipboard)"
dumpBtn.TextColor3 = Color3.fromRGB(200, 200, 205)
dumpBtn.AutoButtonColor = false
dumpBtn.Parent = frame
corner(dumpBtn, 4)
dumpBtn.MouseButton1Click:Connect(function()
    task.spawn(dumpToClipboard)
end)
rowY = rowY + 30

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -16, 0, 52)
status.Position = UDim2.new(0, 8, 1, -60)
status.BackgroundColor3 = Color3.fromRGB(24, 24, 29)
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.TextColor3 = Color3.fromRGB(160, 160, 170)
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
status.Text = "starting..."
status.Parent = frame
corner(status, 4)

task.spawn(function()
    while not G.Stop and screen.Parent do
        status.Text = "cash: " .. (readCash() or "?") .. " | " .. lastLog
        task.wait(1)
    end
end)
