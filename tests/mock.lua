-- A small stand-in for the game: only the calls listed here exist, so a wrong call fails the test.
NOW, FIGHT, MX, MY, DOWN, LOOKING, COMBATSECRET = 100, false, 500, 400, false, false, false
CREATED, CALLS, CHAT, OBJS = 0, 0, {}, {}
local SECRET = {}
function issecretvalue(v) return type(v) == "table" and getmetatable(v) == SECRET end
local function no() error("attempt to look at a secret value", 2) end
SECRET.__add, SECRET.__sub, SECRET.__mul, SECRET.__div, SECRET.__lt, SECRET.__le, SECRET.__concat, SECRET.__unm = no, no, no, no, no, no, no, no
function Secret() return setmetatable({}, SECRET) end
local M = {}
local function def(names, fn) for n in names:gmatch("%S+") do M[n] = fn or function(self, ...) CALLS = CALLS + 1 if not LEAN then self["_" .. n] = { ... } end end end end
def("SetTexture SetVertexColor SetColorTexture SetTexelSnappingBias SetSnapToPixelGrid SetTextureSliceMargins SetTextureSliceMode SetRotation SetThickness SetFrameStrata EnableMouse EnableMouseWheel SetDrawEdge SetDrawBling SetHideCountdownNumbers SetSwipeTexture SetSwipeColor SetReverse SetClipsChildren SetToplevel SetMovable SetClampedToScreen SetUserPlaced RegisterForDrag RegisterForClicks StartMoving StopMovingOrSizing SetFont SetTextColor SetJustifyH SetShadowColor SetShadowOffset SetStartPoint SetEndPoint SetAlpha SetOwner AddLine")
def("SetText", function(s, t) s.text = tostring(t) end)
def("SetSize", function(s, w, h) assert(type(w) == "number" and w > 0 and h > 0, "bad size") CALLS = CALLS + 1 s.w, s.h = w, h end)
def("SetWidth", function(s, w) s.w = w end) def("SetHeight", function(s, h) s.h = h end)
def("GetHeight", function(s) return s.h or 0 end) def("GetWidth", function(s) return s.w or 0 end) def("GetSize", function(s) return s.w or 0, s.h or 0 end)
def("ClearAllPoints", function(s) s.pts = {} end)
def("SetAllPoints", function(s, to) s.pts = { { "TOPLEFT", to or s.parent, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", to or s.parent, "BOTTOMRIGHT", 0, 0 } } end)
def("SetPoint", function(s, p, a, b, c, d)
  CALLS = CALLS + 1
  local to, rp, x, y
  if type(a) == "table" then to = a if type(b) == "string" then rp, x, y = b, c, d else rp, x, y = p, b, c end
  elseif type(a) == "number" then to, rp, x, y = s.parent, p, a, b else to, rp, x, y = s.parent, p, 0, 0 end
  for i = 1, #s.pts do if s.pts[i][1] == p then local q = s.pts[i] q[2], q[3], q[4], q[5] = to, rp, x or 0, y or 0 return end end
  s.pts[#s.pts + 1] = { p, to, rp, x or 0, y or 0 }
end)
def("GetFrameLevel", function(s) return s.level end) def("SetFrameLevel", function(s, l) s.level = l end)
def("IsShown", function(s) return s.shown end)
def("IsVisible", function(s) while s do if not s.shown then return false end s = s.parent end return true end)
local function fire(s, what) if s.scripts[what] then s.scripts[what](s) end for _, k in ipairs(s.kids) do if k.shown then fire(k, what) end end end
def("Show", function(s) CALLS = CALLS + 1 if not s.shown then s.shown = true if s.kids and s:IsVisible() then fire(s, "OnShow") end end end)
def("Hide", function(s) CALLS = CALLS + 1 if s.shown then local v = s:IsVisible() s.shown = false if s.kids and v then fire(s, "OnHide") end end end)
def("SetShown", function(s, on) if on then s:Show() else s:Hide() end end)
def("GetEffectiveScale", function() return SCALE or 1 end)
def("GetCenter", function() return 1800, 950 end) def("GetLeft", function(s) return LEFT or 300 end) def("GetBottom", function() return BOTTOM or 500 end)
def("IsMouseOver", function() return OVER or false end)
def("SetScript", function(s, k, f) s.scripts[k] = f end)
def("HookScript", function(s, k, f) local o = s.scripts[k] s.scripts[k] = o and function(...) o(...) f(...) end or f end)
def("RegisterEvent", function(s, e) if BADEVENT == e then error("unknown event") end s.ev[e] = true end)
def("RegisterUnitEvent", function(s, e, u) assert(u == "player") s.ev[e] = true end)
def("UnregisterEvent", function(s, e) s.ev[e] = nil end) def("UnregisterAllEvents", function(s) s.ev = {} end)
def("SetCooldown", function(s, a, b) if issecretvalue(a) or issecretvalue(b) then error("Secret values are only allowed during untainted execution") end s.cd = { a, b } end)
def("SetCooldownFromDurationObject", function(s, o) assert(type(o) == "table" and o.duration, "bad duration object") s.cd = o end)
def("Clear", function(s) s.cd = nil end)
local mt = { __index = M }
local function new(kind, parent, kids)
  CREATED = CREATED + 1
  local o = setmetatable({ kind = kind, parent = parent, pts = {}, shown = true, scripts = {}, ev = {}, kids = kids, level = parent and (parent.level or 0) + 1 or 0 }, mt)
  if parent and parent.kids and kids then table.insert(parent.kids, o) end
  if parent and not kids then parent.regs = parent.regs or {} table.insert(parent.regs, o) end
  OBJS[#OBJS + 1] = o
  return o
end
local function region(kind) return function(s, _, layer, _, sub) local o = new(kind, s) o.layer, o.sub = layer, sub or 0 return o end end
M.CreateTexture, M.CreateLine, M.CreateFontString = region("tex"), region("line"), region("font")
function CreateFrame(kind, name, parent) local f = new(kind, parent, {}) if name then _G[name] = f end return f end
function Event(e, ...) for i = 1, #OBJS do local o = OBJS[i] if o.ev[e] then o.scripts.OnEvent(o, e, ...) end end end
function Frame(dt) NOW = NOW + dt for i = 1, #OBJS do local o = OBJS[i] local f = o.scripts.OnUpdate if f and o:IsVisible() then f(o, dt) end end end
function Scripts() local n = 0 for _, o in ipairs(OBJS) do if o.scripts.OnUpdate and o:IsVisible() then n = n + 1 end end return n end
function Events() local n = 0 for _, o in ipairs(OBJS) do for _ in pairs(o.ev) do n = n + 1 end end return n end
UIParent = CreateFrame("Frame") UIParent.w, UIParent.h = 1920, 1080
Minimap = CreateFrame("Frame", nil, UIParent) Minimap.w = 200
GameTooltip = CreateFrame("GameTooltip", nil, UIParent)
UISpecialFrames, SlashCmdList, STANDARD_TEXT_FONT, tinsert = {}, {}, "font", table.insert
RAID_CLASS_COLORS = { SHAMAN = { r = 0, g = .44, b = .87 } }
DEFAULT_CHAT_FRAME = { AddMessage = function(_, s) CHAT[#CHAT + 1] = s end }
Enum = { UITextureSliceMode = { Stretched = 0 } }
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function GetTime() return NOW end function GetCursorPosition() return MX, MY end
function IsMouselooking() return LOOKING end function IsMouseButtonDown() return DOWN end
function InCombatLockdown() return FIGHT end function UnitClass() return "Shaman", "SHAMAN" end
function IsLoggedIn() return false end
-- casts: CAST / CHAN = { start, length }, COOL = { start, length }
local function dur(t) if t then return { duration = true, t[1], t[2] } end end
function UnitCastingDuration() return dur(CAST) end function UnitChannelDuration() return dur(CHAN) end
local function info(t) if t then local s, e = t[1] * 1000, (t[1] + t[2]) * 1000 if FIGHT then s, e = Secret(), Secret() end return "Spell", "Spell", 1, s, e end end
function UnitCastingInfo() return info(CAST) end function UnitChannelInfo() return info(CHAN) end
GCDID = 29515
C_Spell = {
  GetSpellCooldown = function(id) if id ~= GCDID then return nil end
    local on = COOL ~= nil and NOW < COOL[1] + COOL[2]
    local s, d = on and COOL[1] or 0, on and COOL[2] or 0
    if FIGHT then s, d = Secret(), Secret() end
    return { startTime = s, duration = d, isActive = on, isEnabled = true } end,
  GetSpellCooldownDuration = function(id) assert(id == GCDID) return dur(COOL or { 0, 0 }) end,
}
