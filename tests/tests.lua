local T = CatToy
local E, db
local function is(a, b, what) if a ~= b then error((what or "") .. ": expected " .. tostring(b) .. ", got " .. tostring(a), 2) end end
local function reset() for k, v in pairs(T.DEF) do T.db[k] = v end CAST, CHAN, COOL, FIGHT, DOWN, LOOKING, OVER = nil, nil, nil, false, false, false, false T.db.errs = {} Event("PLAYER_REGEN_ENABLED") T.Changed() end
local function run(n, dx) for i = 1, n do MX = MX + (dx or 0) Frame(1 / 60) end end
local L = {}

function L.saved_file_is_mended()
  local d = T.Clean({ size = "big", look = "banana", thick = 99, op = 0 / 0, trail = "long", show = 4, errs = 3 })
  is(d.size, 56) is(d.look, "plain") is(d.thick, 3) is(d.op, 100) is(d.trail, "long") is(d.show, "always") is(type(d.errs), "table")
  is(T.Clean(nil).size, 56)
end
function L.off_costs_nothing()
  T.Set("mini", false)
  T.Set("on", false)
  is(Scripts(), 0, "scripts") is(Events(), 0, "events")
  local c, m = CALLS, CREATED run(50, 5) is(CALLS, c, "calls") is(CREATED, m)
  T.Set("on", true) is(Scripts(), 1) is(E.ring.shown, true)
end
function L.follows_the_mouse()
  SCALE = 2 MX, MY = 800, 600 Frame(.016) SCALE = 1
  is(E.ring.x, 400) is(E.ring.y, 300)
end
function L.still_mouse_is_cheap()
  run(120) local c, m = CALLS, CREATED run(100) is(CALLS, c, "calls while nothing moves") is(CREATED, m)
end
function L.no_garbage_while_moving()
  for _, l in ipairs(T.LOOKS) do
    T.Set("look", l[1]) T.Set("trail", "long") run(90, 7)
    collectgarbage() collectgarbage() LEAN = true collectgarbage("stop")
    local a = collectgarbage("count") for i = 1, 200 do MX = MX + (i % 80 < 40 and 9 or -9) NOW = NOW + 1 / 60 E.step(1 / 60) end
    local used = collectgarbage("count") - a LEAN = false collectgarbage("restart")
    if used > .5 then error(l[1] .. " made " .. used .. " KB in 200 frames") end
    is(#T.db.errs, 0)
  end
end
function L.trail_ends()
  for _, l in ipairs(T.LOOKS) do T.Set("look", l[1]) run(20, 9) assert(E.ring.trail.live > 0, l[1]) run(40) is(E.ring.trail.live, 0, l[1]) end
  T.Set("trail", "off") run(20, 9) is(E.ring.trail.live, 0)
end
function L.when_it_shows()
  T.Set("show", "fight") is(E.vis, false)
  Event("PLAYER_REGEN_DISABLED") is(E.vis, true) Event("PLAYER_REGEN_ENABLED") is(E.vis, false)
  T.Set("shake", false) is(Scripts(), 0, "hidden without shake")
  T.Set("show", "held") is(E.vis, false) DOWN = true Event("GLOBAL_MOUSE_DOWN", "RightButton") is(E.vis, true) Frame(.02) is(E.vis, true)
  DOWN = false Frame(.02) is(E.vis, false) is(Scripts(), 0)
end
function L.cooldown_in_a_fight()
  FIGHT = true Event("PLAYER_REGEN_DISABLED") COOL = { NOW, 1.5 } Event("SPELL_UPDATE_COOLDOWN")
  assert(E.ring.gcd.cd and E.ring.gcd.cd.duration, "drawn from the duration object") is(#T.db.errs, 0)
  run(100) Event("SPELL_UPDATE_COOLDOWN") is(E.ring.gcd.cd, nil)
end
function L.cooldown_on_the_pull()
  T.Set("show", "fight") COOL = { NOW, 1.5 } FIGHT = true Event("PLAYER_REGEN_DISABLED") assert(E.ring.gcd.cd)
end
function L.cooldown_without_duration_objects()
  local f = C_Spell.GetSpellCooldownDuration C_Spell.GetSpellCooldownDuration = nil
  COOL = { NOW, 1.5 } Event("SPELL_UPDATE_COOLDOWN") is(E.ring.gcd.cd[2], 1.5)
  FIGHT = true Event("SPELL_UPDATE_COOLDOWN") C_Spell.GetSpellCooldownDuration = f is(#T.db.errs, 0)
end
function L.casts()
  for _, fight in ipairs({ false, true }) do
    FIGHT = fight
    CAST = { NOW, 2.5 } Event("UNIT_SPELLCAST_START", "player", "A") is(E.ring.kind, "cast") is(E.ring.cast._SetReverse[1], true) assert(E.ring.track.shown)
    Event("UNIT_SPELLCAST_FAILED", "player", "B") is(E.ring.kind, "cast", "second key pressed")
    CAST = { NOW + .5, 2.5 } Event("UNIT_SPELLCAST_DELAYED", "player", "A") is(E.ring.cast.cd[1], NOW + .5)
    CAST = nil Event("UNIT_SPELLCAST_STOP", "player", "A") is(E.ring.kind, nil) is(E.ring.track.shown, false)
    CHAN = { NOW, 3 } Event("UNIT_SPELLCAST_CHANNEL_START", "player") is(E.ring.kind, "channel") is(E.ring.cast._SetReverse[1], false)
    Event("UNIT_SPELLCAST_FAILED", "player", "C") Event("UNIT_SPELLCAST_STOP", "player", "C") is(E.ring.kind, "channel")
    CHAN = nil Event("UNIT_SPELLCAST_CHANNEL_STOP", "player") is(E.ring.kind, nil)
    -- queued: the old stop comes after the new start
    CAST = { NOW, 2 } Event("UNIT_SPELLCAST_START", "player", "D") Event("UNIT_SPELLCAST_START", "player", "F") Event("UNIT_SPELLCAST_STOP", "player", "D") is(E.ring.kind, "cast")
    CAST = nil Event("UNIT_SPELLCAST_INTERRUPTED", "player", "F") is(E.ring.kind, nil)
  end
  is(#T.db.errs, 0)
end
function L.cast_switched_on_midway()
  CAST = { NOW, 5 } T.Set("size", 60) is(E.ring.kind, "cast", "a settings change keeps the cast")
  T.Set("cast", false) is(E.ring.kind, nil) T.Set("cast", true) is(E.ring.kind, "cast")
end
function L.camera()
  MX, MY = 700, 500 run(5) LOOKING = true MX = 960 run(20) is(E.ring.x, 700, "stays where the pointer comes back") is(E.ring.a, .45)
  T.Set("cam", false) run(20) is(E.ring.a, 0) LOOKING = false run(2) is(E.ring.a, 1) is(E.ring.x, 960)
  DOWN = true Event("PLAYER_STARTED_LOOKING") MX = 100 run(20) is(E.ring.x, 960) Event("PLAYER_STOPPED_LOOKING") DOWN = false run(1)
  Event("PLAYER_STARTED_TURNING") MX = 300 run(20) is(E.ring.x, 300, "turning with the keyboard") is(E.ring.a, 1) Event("PLAYER_STOPPED_TURNING")
end
local function shake(px, frames) for i = 1, 6 do for _ = 1, frames do MX = MX + (i % 2 == 0 and -px or px) Frame(1 / 60) end end end
function L.shake()
  T.Set("show", "fight") run(5) shake(30, 5) assert(E.ring.find, "found by shaking while hidden") run(60) is(E.ring.find, nil) is(E.ring.p1.shown, false)
  shake(3, 5) is(E.ring.find, nil, "small wobble") for i = 1, 6 do shake(12, 40) end is(E.ring.find, nil, "slow sweeps")
  T.Set("shake", false) shake(30, 5) is(E.ring.find, nil) is(Scripts(), 0) E.Find() assert(E.ring.find) is(Scripts(), 1) run(60) is(Scripts(), 0, "stops after the pulse")
end
function L.calm()
  T.Set("look", "feather") T.Set("calm", true) run(30, 9) is(E.ring.trail.live, 0) is(E.ring.sw, 0) E.Find() run(2) is(E.ring.p2.shown, false) is(E.ring.p1.shown, true) run(60) is(E.ring.p1.shown, false)
end
function L.starts_where_the_pointer_is()
  T.Set("shake", false) T.Set("show", "held") MX, MY = 720, 510 DOWN, LOOKING = true, true Event("GLOBAL_MOUSE_DOWN") Frame(.02) is(E.ring.x, 720) is(E.ring.a, 1)
  DOWN, LOOKING = false, false run(2) MX = 1200 DOWN, LOOKING = true, true Event("GLOBAL_MOUSE_DOWN") Frame(.02) is(E.ring.x, 1200)
end
function L.old_channel_does_not_clear_the_new_one()
  CHAN = { NOW, 3 } Event("UNIT_SPELLCAST_CHANNEL_START", "player", "A", 1, 11) Event("UNIT_SPELLCAST_CHANNEL_START", "player", "B", 1, 12)
  Event("UNIT_SPELLCAST_CHANNEL_STOP", "player", "A", 1, nil, 11) is(E.ring.kind, "channel") Event("UNIT_SPELLCAST_CHANNEL_STOP", "player", "B", 1, nil, 12) is(E.ring.kind, nil)
end
function L.each_thickness_is_different()
  for _, l in ipairs(T.LOOKS) do if l[1] ~= "dot" then for s = 32, 96, 4 do local was for t = 1, 8 do T.db.look, T.db.size, T.db.thick = l[1], s, t T.Changed()
    local p = E.ring.main._SetTexture[1] assert(p ~= was, l[1] .. " " .. s .. " " .. t) was = p end end end end
end
function L.picture_pointer_comes_back()
  SlashCmdList.CATTOY("") if not CatToyWindow:IsVisible() then SlashCmdList.CATTOY("") end
  local st = T.Page.all[1].st OVER = true run(2) is(st.ptr.shown, false) CatToyWindow:Hide() OVER = false SlashCmdList.CATTOY("") run(2) is(st.ptr.shown, true)
  st.next = 0 run(1) st.Demo("channel") run(150) is(st.ring.kind, "channel", "the demo is left alone") T.Set("on", false) CatToyWindow:Hide()
  is(Scripts(), 0) SlashCmdList.CATTOY("reset") is(T.db.on, false, "defaults leave it off")
end
function L.every_setting_draws()
  for _, l in ipairs(T.LOOKS) do for s = 32, 96, 4 do for t = 1, 8 do T.db.look, T.db.size, T.db.thick, T.db.outline = l[1], s, t, t % 2 == 0 T.Changed()
    for _, o in ipairs({ E.ring.main, E.ring.track, E.ring.p1 }) do PATHS[o._SetTexture[1]] = true end
    PATHS[E.ring.cast._SetSwipeTexture[1]] = true PATHS[E.ring.gcd._SetSwipeTexture[1]] = true end end end
end
function L.missing_event_is_no_error() BADEVENT = "PLAYER_STARTED_LOOKING" T.Changed() BADEVENT = nil is(E.vis, true) end
function L.circle_error_is_noted_once()
  CAST = { NOW, 2 } local m = E.ring.cast.SetCooldownFromDurationObject E.ring.cast.SetCooldownFromDurationObject = function() error("nope") end
  for i = 1, 3 do Event("UNIT_SPELLCAST_START", "player", "A") end is(E.ring.track.shown, false) is(#T.db.errs, 1) is(T.db.errs[1].n, 3) E.ring.cast.SetCooldownFromDurationObject = nil
end
function L.window()
  SlashCmdList.CATTOY("") assert(CatToyWindow:IsVisible())
  local n = CREATED
  run(30) OVER = true run(30, 4) is(E.quiet, true) is(E.ring.a, 0) OVER = false run(3) is(E.quiet, false) is(E.ring.a, 1)
  for _, o in ipairs(OBJS) do if o.kind == "Button" and o:IsVisible() and o.scripts.OnClick and o.parent ~= Minimap and not (o.label and o.label.text == "x") then o.scripts.OnClick(o, "LeftButton") run(3) end end
  SlashCmdList.CATTOY("reset") is(T.db.size, 56) run(200)
  OVER = true run(2) CatToyWindow:Hide() is(E.quiet, false) OVER = false
  is(#T.db.errs, 0, T.db.errs[1] and T.db.errs[1].msg) SlashCmdList.CATTOY("") SlashCmdList.CATTOY("")
end
function L.commands() for _, c in ipairs({ "off", "find", "on", "find", "debug", "what" }) do SlashCmdList.CATTOY(c) end FIGHT = true COOL = { NOW, 1 } CAST = { NOW, 1 } SlashCmdList.CATTOY("debug") end
function L.minimap() CatToyMinimapButton.scripts.OnClick(nil, "RightButton") is(T.db.on, false) CatToyMinimapButton.scripts.OnDragStart(CatToyMinimapButton) Frame(.1) CatToyMinimapButton.scripts.OnDragStop(CatToyMinimapButton) end

function L.circle_colours()
  local function sw(c) local v = c._SetSwipeColor return v[1], v[2], v[3] end
  local R = E.ring
  is((sw(R.cast)), T.DEF.cr) T.db.cr, T.db.cg, T.db.cb = 0, .5, 1 T.Changed() is((sw(R.cast)), 0, "its own colour") FIGHT = true Event("PLAYER_REGEN_DISABLED") is((sw(R.cast)), 0, "the same in a fight") FIGHT = false Event("PLAYER_REGEN_ENABLED")
  T.Set("castHow", "ring") is((sw(R.cast)), T.DEF.r) T.Set("castHow", "spell") R:Cast("cast", nil, NOW, 2, 135812) local a, _, c = sw(R.cast) assert(a > .6 and a > c + .2, "fire is warm: " .. a .. " " .. c)
  R:Cast("cast", nil, NOW, 2, 135846) local a2, _, c2 = sw(R.cast) assert(c2 > a2, "frost is blue: " .. a2 .. " " .. c2) R:Cast("channel", nil, NOW, 2, 1) is((sw(R.cast)), 0, "unknown: the chosen colour")
  T.Set("coolHow", "spell") R:Spell(135812) assert((sw(R.gcd)) > .6) T.Set("coolHow", "own") is((sw(R.gcd)), 1)
  is(T.Clean({ cr = 7, castHow = "x", fightColor = true, fr = 1 }).cr, T.DEF.cr) is(T.Clean({ fightColor = true }).fightColor, nil) is(#T.db.errs, 0)
end
function L.laser_pointer()
  T.db.r, T.db.g, T.db.b = 0, 1, 0 T.Set("look", "dot") local R = E.ring
  for _, h in ipairs(T.SHAPES) do T.Set("shape", h[1]) for _, hot in ipairs({ true, false }) do T.Set("hot", hot) local v = R.spot._SetVertexColor is(v[1], 0, "never white") is(v[2], 1) end end
  T.Set("laser", 4) assert(R.spot:GetWidth() <= 5) T.Set("halo", false) is(R.glow.shown, false) T.Set("halo", true) is(R.glow.shown, true) is(R.main.shown, false)
  for _, z in ipairs({ 10, 12, 20, 96 }) do T.Set("look", "plain") T.Set("size", z) run(3, 2) end for _, z in ipairs({ 40, 200 }) do T.Set("castSize", z) end is(#T.db.errs, 0)
end
function L.click_reacts()
  local R = E.ring
  for _, how in ipairs({ "ripple", "squeeze", "burst" }) do for _, look in ipairs({ "plain", "dot" }) do
    T.Set("look", look) T.Set("click", how) local w = R.spot:GetWidth() Event("GLOBAL_MOUSE_DOWN", "LeftButton") assert(R.hit, how) run(4)
    if how == "ripple" then is(R.wave.shown, true) elseif how == "burst" then is(R.sparks[3].shown, true) else assert(R.spot:GetWidth() < w) end
    run(60) is(R.hit, nil) is(R.wave.shown, false) is(R.sparks[3].shown, false) assert(math.abs(R.spot:GetWidth() - w) < .01)
  end end
  T.Set("click", "off") Event("GLOBAL_MOUSE_DOWN", "LeftButton") is(R.hit, nil) is(#T.db.errs, 0)
end
function L.one_button_with_the_collective()
  _G.TheCollectiveHub = { collective = true } T.Changed() is(CatToyMinimapButton:IsVisible(), false) _G.TheCollectiveHub = nil T.Changed() is(CatToyMinimapButton:IsVisible(), true)
end

function L.click_never_stays()
  local R = E.ring
  for _, how in ipairs({ "ripple", "squeeze", "burst" }) do
    T.Set("click", how) Event("GLOBAL_MOUSE_DOWN", "LeftButton") run(3) assert(R.hit) T.Set("on", false)
    is(R.hit, nil) is(R.wave.shown, false) for i = 1, 8 do is(R.sparks[i].shown, false) end T.Set("on", true) run(2)
  end
  R:Dim(0) R:Click(NOW) is(R.hit, nil, "nothing to react") R:Dim(1) is(#T.db.errs, 0)
end
function L.circles_keep_apart()
  local R = E.ring
  T.Set("look", "plain") for _, z in ipairs({ 10, 20, 32, 56, 96 }) do for _, k in ipairs({ 40, 60, 100, 200 }) do for _, th in ipairs({ 1, 8 }) do
    T.Set("size", z) T.Set("castSize", k) T.Set("thick", th) local a, b = R.cast:GetWidth(), R.gcd:GetWidth()
    assert(math.abs(a - b) >= 8, z .. " " .. k .. " " .. a .. " " .. b) assert(b >= 12)
  end end end
  T.Set("thick", 3) T.Set("size", 56) T.Set("castSize", 100) local b = R.gcd:GetWidth() T.Set("castSize", 200) assert(math.abs(R.gcd:GetWidth() - 2 * b) < .01)
end
function L.cooldown_colour_from_the_start()
  local R, was = E.ring, C_Spell.GetSpellTexture
  C_Spell.GetSpellTexture = function(id) return id end
  T.Set("cast", false) T.Set("coolHow", "spell") Event("UNIT_SPELLCAST_START", "player", "g", 135846)
  local v = R.gcd._SetSwipeColor assert(v[3] > v[1], "frost already while it is cast") is(R.kind, nil)
  C_Spell.GetSpellTexture = was is(#T.db.errs, 0)
end
function L.round_corners()
  if not (CatToyWindow and CatToyWindow.shown) then SlashCmdList.CATTOY("") end
  local t = CatToyWindow.ctBg
  local function file() return t.roundIs end
  T.Set("round", 0) is(file(), "r0") T.Set("round", 12) assert(file() ~= "r0") local own = file()
  _G.TheCollectiveHub = { round = 0 } T.Page.Refresh() is(file(), "r0") is(T.db.round, 12, "ours is kept")
  _G.TheCollectiveHub = nil T.Page.Refresh() is(file(), own) is(T.Clean({ round = 40 }).round, 5) is(#T.db.errs, 0)
  SlashCmdList.CATTOY("")
end

PATHS = {}
function RunAll()
  Event("ADDON_LOADED", "CatToy") Event("PLAYER_LOGIN") Event("PLAYER_ENTERING_WORLD")
  E = T.Engine
  for _, o in ipairs(OBJS) do if o.scripts.OnUpdate then local f = o E.step = function(dt) f.scripts.OnUpdate(f, dt) end end end
  local names, bad = {}, 0
  for k in pairs(L) do names[#names + 1] = k end table.sort(names)
  for _, k in ipairs(names) do reset() local ok, e = xpcall(L[k], debug.traceback) print((ok and "ok    " or "FAIL  ") .. k .. (ok and "" or "\n" .. e)) if not ok then bad = bad + 1 end end
  print(#names .. " tests, " .. bad .. " failed") reset()
  return bad
end
