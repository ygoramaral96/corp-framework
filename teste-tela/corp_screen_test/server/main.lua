-- corp_screen_test -- server/main.lua: only asks the client to set up the screen.
-- /screentest [fps]  (default fps 15, clamped to 5..60)
RegisterCommand("screentest", function(source, args)
    if not source or source == 0 then return end
    local fps = tonumber(args[1]) or 15
    fps = math.max(5, math.min(60, math.floor(fps)))
    print(("[corp_screen_test] /screentest source=%s fps=%d"):format(tostring(source), fps))
    TriggerClientEvent("corp_screen_test:here", source, fps)
end, false)
