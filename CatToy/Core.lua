-- Cat Toy. Copyright (c) 2026 Fatedfr. All rights reserved. See LICENSE.txt.
-- Core: settings, saved data, the slash command.
local ADDON, T = ...
_G.CatToy = T
T.version, T.REV = "0.3.1", 4
T.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
do -- revision guard of our other addons, when it is there
  local cc = _G.CommandCenter
  if type(cc) == "table" and type(cc.ModuleRev) == "function" then pcall(cc.ModuleRev, cc, "CatToy", T.REV) end
end

-- hidden ("secret") values may only be handed on, never looked at
local secret = _G.issecretvalue
function T.Hidden(v) return secret ~= nil and secret(v) and true or false end

T.LOOKS = {
  { "plain", "Plain", { .878, .659, .498 } },
  { "thin", "Hairline", { 1, 1, 1 } },
  { "dash", "Dashes", { .416, .655, .941 } },
  { "yarn", "Yarn", { .898, .545, .722 } },
  { "feather", "Feather", { .310, .765, .710 } },
  { "dot", "Laser pointer", { 1, .290, .239 } },
}
-- the shapes a laser pointer can draw
T.SHAPES = { { "dot", "Dot" }, { "ring", "Circle" }, { "cross", "Cross" }, { "star", "Star" }, { "heart", "Heart" }, { "paw", "Paw" }, { "fish", "Fish" }, { "mouse", "Mouse" }, { "bolt", "Lightning" }, { "smile", "Smile" } }
T.COLORS = {
  { "Copper", { .878, .659, .498 } }, { "White", { 1, 1, 1 } }, { "Blue", { .416, .655, .941 } },
  { "Rose", { .898, .545, .722 } }, { "Teal", { .310, .765, .710 } }, { "Red", { 1, .290, .239 } },
}

T.DEF = {
  on = true, look = "plain", r = .878, g = .659, b = .498, class = false,
  castHow = "own", cr = .941, cg = .753, cb = .376, coolHow = "own", gr = 1, gg = 1, gb = 1, castSize = 100,
  shape = "dot", laser = 12, halo = true, hot = false, click = "ripple",
  round = 5, size = 56, thick = 3, op = 100, outline = true, dot = false,
  cast = true, gcd = true, show = "always", cam = true,
  trail = "short", shake = true, calm = false,
  mini = true, miniAngle = 200,
}
T.RANGE = { round = { 0, 12 }, size = { 10, 96 }, thick = { 1, 8 }, op = { 20, 100 }, r = { 0, 1 }, g = { 0, 1 }, b = { 0, 1 }, cr = { 0, 1 }, cg = { 0, 1 }, cb = { 0, 1 }, gr = { 0, 1 }, gg = { 0, 1 }, gb = { 0, 1 }, castSize = { 40, 200 }, laser = { 4, 64 }, miniAngle = { 0, 360 } }
local ONEOF = {
  look = { plain = 1, thin = 1, dash = 1, yarn = 1, feather = 1, dot = 1 },
  castHow = { own = 1, ring = 1, spell = 1 }, coolHow = { own = 1, ring = 1, spell = 1 }, click = { off = 1, ripple = 1, squeeze = 1, burst = 1 },
  shape = { dot = 1, ring = 1, cross = 1, star = 1, heart = 1, paw = 1, fish = 1, mouse = 1, bolt = 1, smile = 1 },
  show = { always = 1, fight = 1, held = 1 },
  trail = { off = 1, short = 1, long = 1 },
}

-- anything odd in the saved file goes back to its default
function T.Clean(db)
  if type(db) ~= "table" then db = {} end
  db.fightColor, db.fr, db.fg, db.fb = nil, nil, nil, nil          -- (0.2.0 had a colour only for fights)
  for k, d in pairs(T.DEF) do
    local v = db[k]
    if type(v) ~= type(d) then v = d end
    local r = T.RANGE[k]
    if r and not (v >= r[1] and v <= r[2]) then v = d end
    if ONEOF[k] and not ONEOF[k][v] then v = d end
    db[k] = v
  end
  if type(db.errs) ~= "table" then db.errs = {} end
  return db
end

function T.Defaults()
  local db = T.db
  for k, d in pairs(T.DEF) do if k ~= "on" and k ~= "mini" and k ~= "miniAngle" then db[k] = d end end
  T.Changed()
end

function T.Color(db)
  if db.class then
    local _, class = UnitClass("player")
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
  end
  return db.r, db.g, db.b
end

-- the colour of a circle. what: "cast" or "cool"; icon: the picture of the spell, when there is one
function T.CircleColor(db, what, icon)
  local cast = what == "cast"
  local how = cast and db.castHow or not cast and db.coolHow
  if how == "ring" then return T.Color(db) end
  if how == "spell" then local r, g, b = T.SpellColor(icon) if r then return r, g, b end end
  if cast then return db.cr, db.cg, db.cb end
  return db.gr, db.gg, db.gb
end

-- remember each different problem once (ten at most), so it can be read after a fight
function T.Err(where, msg)
  local errs = T.db and T.db.errs
  if not errs then return end
  msg = where .. ": " .. tostring(msg)
  for i = 1, #errs do if errs[i].msg == msg then errs[i].n = (errs[i].n or 1) + 1 return end end
  if #errs < 10 then errs[#errs + 1] = { msg = msg, n = 1, rev = T.REV, fight = InCombatLockdown() and true or false } end
end

function T.Changed()
  T.Engine.Apply()
  if T.Page then T.Page.Refresh() end
  if T.Window then T.Window.Mini() end
end

function T.Set(k, v)
  T.db[k] = v
  T.Changed()
end

function T.Print(s)
  (DEFAULT_CHAT_FRAME or ChatFrame1):AddMessage("|cffe0a87fCat Toy|r: " .. s)
end

SLASH_CATTOY1 = "/cattoy"
SlashCmdList.CATTOY = function(msg)
  msg = strtrim(msg or ""):lower()
  if not T.db then return end
  if msg == "on" or msg == "off" then
    T.Set("on", msg == "on")
    T.Print(msg == "on" and "on." or "off. Nothing runs until you type /cattoy on.")
  elseif msg == "find" then
    T.Engine.Find()
  elseif msg == "reset" then
    T.Defaults() T.Print("back to the defaults.")
  elseif msg == "debug" then
    T.Engine.Debug()
  elseif msg == "" then
    T.Window.Toggle()
  else
    T.Print("/cattoy opens the settings. Also: on, off, find, reset, debug.")
  end
end
function _G.CatToy_Compartment() if T.db then T.Window.Toggle() end end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(self, event, name)
  if event == "ADDON_LOADED" then
    if name ~= ADDON then return end
    self:UnregisterEvent("ADDON_LOADED")
    CatToyDB = T.Clean(CatToyDB)
    T.db = CatToyDB
    if IsLoggedIn and IsLoggedIn() then T.Changed() else self:RegisterEvent("PLAYER_LOGIN") end
  else
    self:UnregisterEvent("PLAYER_LOGIN")
    T.Changed()
  end
end)
