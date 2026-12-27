-- Cat Toy. Copyright (c) 2026 Fatedfr. All rights reserved. See LICENSE.txt.
-- Engine: the ring on the mouse. Decides when it shows, follows the pointer, listens to your casts.
-- Switched off it listens to nothing and has no per-frame script.
local _, T = ...
local GetTime, GetCursorPosition, IsMouselooking, IsMouseButtonDown = GetTime, GetCursorPosition, IsMouselooking, IsMouseButtonDown
local E = { fight = false, held = false, look = false, turn = false }
T.Engine = E
local ring, db
local drv = CreateFrame("Frame") -- per-frame work
local always = CreateFrame("Frame") -- when it shows
local spells = CreateFrame("Frame") -- casts and the global cooldown
local running, listening = false, false

-- shared with the settings picture
function T.Visible(c, fight, held)
  if not c.on then return false end
  if c.show == "fight" then return fight end
  if c.show == "held" then return held end
  return true
end

---------------------------------------------------------------- shake
-- five quick turns left-right within .6 s. s = { t1..t5 } used as a ring, so nothing is created
function T.NewShake() return { 0, 0, 0, 0, 0, i = 0, dir = 0 } end
function T.Shook(s, x, now)
  local ex = s.x
  if not ex then s.x = x return false end
  local d = x - ex
  if d > -28 and d < 28 then -- too short to be a swing; small steps the same way still add up
    if s.dir ~= 0 and d * s.dir > 0 then s.x = x end
    return false
  end
  local dir = d > 0 and 1 or -1
  s.x = x
  if dir == s.dir then return false end
  s.dir = dir
  s.i = s.i % 5 + 1
  s[s.i] = now
  if now - s[s.i % 5 + 1] < .6 then
    for i = 1, 5 do s[i] = 0 end
    return true
  end
  return false
end
local shake = T.NewShake()

---------------------------------------------------------------- global cooldown
-- Forever has no 61304; 29515 carries the global cooldown there. In a fight its times are hidden,
-- but the game still draws them from its own duration object.
local GCD
local function findGCD()
  for _, id in ipairs({ 29515, 61304 }) do
    local ok, info = pcall(C_Spell.GetSpellCooldown, id)
    if ok and info then return id end
  end
end
function E.ReadCool()
  if not (C_Spell and C_Spell.GetSpellCooldown) then return end
  GCD = GCD or findGCD()
  if not GCD then return end
  local info = C_Spell.GetSpellCooldown(GCD)
  local start, dur = info and info.startTime, info and info.duration
  local plain = info and not T.Hidden(start) and not T.Hidden(dur) and type(start) == "number" and type(dur) == "number"
  local active = info and info.isActive
  if T.Hidden(active) then active = true elseif active == nil then active = info ~= nil and (not plain or dur > 0) end
  if not active or (plain and (dur <= 0 or dur > 2.5)) then ring.gcd:Clear() return end
  local obj = C_Spell.GetSpellCooldownDuration and C_Spell.GetSpellCooldownDuration(GCD)
  if obj then ring:Cool(obj) elseif plain then ring:Cool(nil, start, dur) end
end

---------------------------------------------------------------- casts
local guid, bar -- which cast, which channel
local function timed(kind, durFn, infoFn)
  local obj = durFn and durFn("player")
  local _, icon, st, en
  if infoFn then _, _, icon, st, en = infoFn("player") end
  if obj then return ring:Cast(kind, obj, nil, nil, icon) end
  if not infoFn then return false end
  if T.Hidden(st) or T.Hidden(en) or not st or not en then return false end
  return ring:Cast(kind, nil, st / 1000, (en - st) / 1000, icon)
end
local function cast() return timed("cast", UnitCastingDuration, UnitCastingInfo) end
local function channel() return timed("channel", UnitChannelDuration, UnitChannelInfo) end
function E.ReadCast()
  guid, bar = nil, nil
  if not (cast() or channel()) then ring:Stop() end
end

local function mine(id) -- does this event belong to the cast we show?
  if T.Hidden(id) or T.Hidden(guid) or guid == nil or id == nil then return true end
  return id == guid
end
local function tint(id)
  local ok, icon = pcall(C_Spell.GetSpellTexture, id)
  if ok and icon then ring:Spell(icon) end
end
local SPELL = {
  SPELL_UPDATE_COOLDOWN = function() E.ReadCool() end,
  UNIT_SPELLCAST_START = function(_, id, spell)
    if not db.cast then if not T.Hidden(spell) and type(spell) == "number" then tint(spell) end return end -- (only the cooldown circle is on: its colour)
    if cast() then guid = id else guid = nil end
  end,
  UNIT_SPELLCAST_DELAYED = function(_, id) if ring.kind == "cast" and mine(id) then cast() end end,
  UNIT_SPELLCAST_CHANNEL_START = function(_, _, _, b) guid, bar = nil, b channel() end,
  UNIT_SPELLCAST_CHANNEL_UPDATE = function() if ring.kind == "channel" then channel() end end,
  UNIT_SPELLCAST_CHANNEL_STOP = function(_, _, _, _, b)
    if ring.kind ~= "channel" then return end
    -- the end of an older channel must not clear the new one
    if type(b) == "number" and type(bar) == "number" and not T.Hidden(b) and not T.Hidden(bar) and b ~= bar then return end
    ring:Stop()
  end,
}
local function over(_, id) if ring.kind == "cast" and mine(id) then guid = nil ring:Stop() end end
SPELL.UNIT_SPELLCAST_STOP = over
-- an instant spell colours the cooldown circle
SPELL.UNIT_SPELLCAST_SUCCEEDED = function(_, _, id)
  if db.coolHow ~= "spell" or ring.kind or T.Hidden(id) or type(id) ~= "number" then return end
  local ok, known = pcall(C_SpellBook.IsSpellKnown, id)
  if not ok or T.Hidden(known) or not known then return end -- the many silent spells behind the real one
  tint(id)
end
SPELL.UNIT_SPELLCAST_INTERRUPTED = over
-- FAILED also comes for a second key pressed during a cast; only the shown cast counts
SPELL.UNIT_SPELLCAST_FAILED = function(_, id) if not T.Hidden(id) and not T.Hidden(guid) and guid ~= nil and id == guid then over(_, id) end end
spells:SetScript("OnEvent", function(_, event, ...) SPELL[event](...) end)

local function listen(on)
  if on == listening then return end
  listening = on
  spells:UnregisterAllEvents()
  if not on then return end
  if db.gcd then spells:RegisterEvent("SPELL_UPDATE_COOLDOWN") E.ReadCool() end
  if db.gcd and not db.cast and db.coolHow == "spell" then 
    pcall(spells.RegisterUnitEvent, spells, "UNIT_SPELLCAST_START", "player")
    pcall(spells.RegisterUnitEvent, spells, "UNIT_SPELLCAST_SUCCEEDED", "player")
  end
  if db.cast then
    for e in pairs(SPELL) do if e ~= "SPELL_UPDATE_COOLDOWN" then pcall(spells.RegisterUnitEvent, spells, e, "player") end end
    E.ReadCast()
  end
end

---------------------------------------------------------------- every frame
local px, py, wait, turned = 0, 0, 0, 0
local function pointer()
  local s = UIParent:GetEffectiveScale()
  local x, y = GetCursorPosition()
  return x / s, y / s
end
-- left drag looks, right drag turns; turning with the keyboard leaves the pointer free
local function camera()
  return IsMouselooking() or E.look and IsMouseButtonDown("LeftButton") or E.turn and IsMouseButtonDown("RightButton")
end

local function frame(_, dt)
  local now = GetTime()
  if E.held and not IsMouseButtonDown() then E.held = false E.Refresh() if not running then return end end
  local vis = E.vis
  if not vis and not ring.find then -- hidden: only a look now and then for the shake
    if not db.shake then E.Refresh() return end
    wait = wait + dt
    if wait < .025 then return end
    wait = 0
  end
  local cam = camera()
  if cam then turned = turned + dt else turned = 0 px, py = pointer() end -- the pointer comes back where it went
  if db.shake and not cam and not E.quiet and T.Shook(shake, px, now) and not ring.find then ring:Find(now) end
  if not vis and not ring.find then return end
  if vis then
    if E.quiet then ring:Dim(0)
    elseif turned > .15 and db.show ~= "held" then ring:Dim(db.cam and .45 or 0)
    else ring:Dim(1) end
  end
  ring:Tick(px, py, now, dt)
end

local function run(on)
  if on == running then return end
  running = on
  if on then px, py = pointer() turned, shake.x = 0, nil end -- start where the pointer is, also when the camera already turns
  drv:SetScript("OnUpdate", on and frame or nil)
end

function E.Refresh()
  local vis = T.Visible(db, E.fight, E.held)
  E.vis = vis
  ring:Show(vis)
  listen(vis and (db.cast or db.gcd))
  run(db.on and (vis or db.shake or ring.find ~= nil))
end

---------------------------------------------------------------- when it shows
local WHEN = {
  PLAYER_REGEN_DISABLED = function() E.fight = true E.Refresh() end,
  PLAYER_REGEN_ENABLED = function() E.fight = false E.Refresh() end,
  GLOBAL_MOUSE_DOWN = function()
    if db.show == "held" and not E.held then px, py = pointer() E.held = true E.Refresh() end
    if db.click ~= "off" and E.vis and not E.quiet then ring:Click(GetTime()) end
  end,
  PLAYER_STARTED_LOOKING = function() E.look = true end,
  PLAYER_STOPPED_LOOKING = function() E.look = false end,
  PLAYER_STARTED_TURNING = function() E.turn = true end,
  PLAYER_STOPPED_TURNING = function() E.turn = false end,
  PLAYER_ENTERING_WORLD = function()
    E.look, E.turn, E.held = false, false, false
    E.fight = InCombatLockdown() and true or false
    listen(false) -- read the state again after a loading screen
    E.Refresh()
  end,
}
always:SetScript("OnEvent", function(_, event) WHEN[event]() end)

function E.Apply()
  db = T.db
  if not ring then
    if not db.on then return end -- nothing is even built while it is off
    ring = T.NewRing(UIParent, "TOOLTIP")
    E.ring = ring
    E.Quiet(E.quiet)
  end
  always:UnregisterAllEvents()
  E.look, E.turn = false, false
  listen(false)
  if db.on then
    E.fight = InCombatLockdown() and true or false
    if db.show ~= "held" then E.held = false end
    for e in pairs(WHEN) do
      if e ~= "GLOBAL_MOUSE_DOWN" or db.show == "held" or db.click ~= "off" then pcall(always.RegisterEvent, always, e) end
    end
    ring:Apply(db)
  else
    ring.find = nil
    ring.p1:Hide() ring.p2:Hide()
  end
  E.Refresh()
end

function E.Find()
  if not db or not db.on then T.Print("switched off. /cattoy on") return end
  ring:Find(GetTime())
  run(true)
end

-- the settings picture has its own ring; the one on the mouse steps back meanwhile
function E.Quiet(on)
  E.quiet = on
  if ring then ring.trail.f:SetAlpha(on and 0 or 1) end
end

local function yes(v) if T.Hidden(v) then return "hidden" end return tostring(v) end
function E.Debug()
  T.Print("version " .. T.version .. ", rev " .. T.REV .. ", fight " .. tostring(E.fight) .. ", showing " .. tostring(E.vis or false))
  GCD = GCD or (C_Spell and C_Spell.GetSpellCooldown and findGCD())
  local info = GCD and C_Spell.GetSpellCooldown(GCD)
  T.Print("global cooldown from " .. tostring(GCD) .. ": active " .. yes(info and info.isActive) .. ", start " .. yes(info and info.startTime)
    .. ", length " .. yes(info and info.duration) .. ", drawn by the game: " .. (C_Spell and C_Spell.GetSpellCooldownDuration and "yes" or "no"))
  local _, _, _, st = UnitCastingInfo("player")
  T.Print("cast start " .. yes(st) .. ", drawn by the game: " .. (UnitCastingDuration and "yes" or "no") .. ", channels: " .. (UnitChannelDuration and "yes" or "no"))
  for _, e in ipairs(T.db.errs) do T.Print("problem (" .. tostring(e.n) .. "x): " .. tostring(e.msg)) end
  if #T.db.errs == 0 then T.Print("no problems noted.") end
end
