-- Test for DESENHO.md section 13: remote page (localhost) on a world screen, with a Lua bridge and typing.
--   /screentest [fps]   monitor in front of whoever typed it; K enters/leaves the screen
resource "corp_screen_test"
version "0.1.0"
open77_version ">=0.0.1"
auto_start true

client_script "client/main.lua"
server_script "server/main.lua"
permissions { "world.props", "camera.script", "network.events", "input.actions" }
