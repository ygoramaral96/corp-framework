-- corp_screen_test -- client/main.lua
-- Pattern copied from open77_tv: prop + Open77.screens.create/attach + WebUI.create{worldScreen}.
-- The page comes from a remote URL (TEST_URL); the bridge is window.Open77 <-> page:on/send/reply.

if type(Open77.screens) ~= "table" then
    print("[corp_screen_test] Open77.screens unavailable on this client (needs client 237+)")
    return
end

-- 127.0.0.1, not "localhost": the server listens on IPv4 only and localhost may resolve to ::1.
local TEST_URL = "http://127.0.0.1:5199/terminal.html"
-- Override via convar if the API exists (package resources pattern: GetConvar guarded by type).
if type(GetConvar) == "function" then
    local v = GetConvar("corp_screen_test_url", TEST_URL)
    if type(v) == "string" and v ~= "" then TEST_URL = v end
end

local WIDTH, HEIGHT = 1280, 720
-- "tv" (16:9, same as open77_tv) or "monitor" (convar corp_screen_test_model=monitor).
local MODEL_SETS = {
    tv = { "electronics.tv.16x9", "electronics.tv.screen.16x9" },
    monitor = { "electronics.monitor.device.a", "electronics.monitor.screen.a" },
}

local S = { props = {}, page = nil, screen = nil, count = 0 }

local function log(msg) print("[corp_screen_test] " .. msg) end

local function clear()
    if S.screen then Open77.screens.destroy(S.screen) end
    if S.page then S.page:destroy() end
    for _, id in ipairs(S.props) do Open77.props.remove(id) end
    S = { props = {}, page = nil, screen = nil, count = 0 }
end

local function inFront(distance)
    local x, y, z = Open77.character.position()
    local yaw = Open77.character.yaw() or 0.0
    local r = math.rad(yaw)
    return x - math.sin(r) * distance, y + math.cos(r) * distance, z, yaw
end

local function now()
    if type(GetGameTimer) == "function" then return GetGameTimer() end
    return 0
end

local function bind(page)
    page:on("ping", function(payload)
        S.count = S.count + 1
        local text = type(payload) == "table" and payload.text or payload
        text = tostring(text or ""):sub(1, 200)
        log(("ping #%d text=%q"):format(S.count, text))
        page:send("pong", { text = text, count = S.count, t = now() })
    end)
    -- invoke: handler receives (payload, requestId); answer via page:reply(requestId, payload, ok)
    -- (same pattern as open77_admin/client/main.lua:781 and web/app.js:474).
    page:on("whoami", function(payload, requestId)
        log(("invoke whoami count=%d"):format(S.count))
        page:reply(requestId, { count = S.count, t = now(), resource = "corp_screen_test" }, true)
    end)
    page:on("ready", function()
        log("ready received from page (bridge ok)")
        page:send("hello", { fps = S.fps, t = now() })
    end)
end

local function createPage(fps, attempt)
    attempt = attempt or 1
    local page, reason = WebUI.create({ entry = TEST_URL, width = WIDTH, height = HEIGHT, fps = fps,
                                        worldScreen = true, transparent = false })
    if not page then
        if reason == "resource_preparing" and attempt < 40 then
            SetTimeout(500, function() createPage(fps, attempt + 1) end)
        else
            log("page failed: " .. tostring(reason))
        end
        return
    end
    log(("page created url=%s fps=%d attempt=%d"):format(TEST_URL, fps, attempt))
    bind(page)
    S.page = page
    if S.screen then
        Open77.screens.setSource(S.screen, { page = page })
        log("setSource ok")
    end
end

local function place(fps)
    clear()
    S.fps = fps
    local x, y, z, yaw = inFront(2.0)
    local facing = yaw + 180.0
    local setName = "tv"
    if type(GetConvar) == "function" and GetConvar("corp_screen_test_model", "tv") == "monitor" then
        setName = "monitor"
    end
    local panel
    for _, model in ipairs(MODEL_SETS[setName]) do
        local id, reason = Open77.props.create({ model = model, position = { x = x, y = y, z = z }, yaw = facing })
        if not id then
            log("prop failed (" .. model .. "): " .. tostring(reason))
            return
        end
        S.props[#S.props + 1] = id
        panel = id
    end
    local screen, why = Open77.screens.create({ width = WIDTH, height = HEIGHT })
    if not screen then
        log("screen failed: " .. tostring(why))
        return
    end
    S.screen = screen
    Open77.screens.attach(screen, { localProp = panel })
    createPage(fps)
    log(("screen at %.1f %.1f %.1f model=%s %dx%d"):format(x, y, z, setName, WIDTH, HEIGHT))
end

RegisterNetEvent("corp_screen_test:here", function(fps)
    fps = tonumber(fps) or 15
    place(math.max(5, math.min(60, math.floor(fps))))
end)

local function toggleUse(origin)
    log("use requested via " .. origin)
    if not S.screen then
        log("use ignored: no screen (run /screentest first)")
        return
    end
    if Open77.screens.interacting() then
        Open77.screens.leave()
        log("leave")
        return
    end
    local ok, err = Open77.screens.interact(S.screen, { blendMs = 600 })
    if ok then log("interact ok") else log("interact failed: " .. tostring(err)) end
end

-- K: enter/leave the screen (cursor on the page); Escape also returns the view.
-- The result is logged: a refused mapping (key taken, bad id) is otherwise a silent dead key.
local mapOk, mapDetail = RegisterKeyMapping("corp_screen_test_use", "Corp screen test: use it", "K", function()
    toggleUse("key")
end)
log(("key mapping corp_screen_test_use: %s (%s)"):format(mapOk and "registered" or "refused", tostring(mapDetail)))

-- Fallback that does not depend on any key binding.
RegisterCommand("screenuse", function() toggleUse("command") end)

AddEventHandler("onClientResourceStop", function(name)
    if name == GetCurrentResourceName() then clear() end
end)
