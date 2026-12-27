-- Cat Toy. Copyright (c) 2026 Fatedfr. All rights reserved. See LICENSE.txt.
-- Look: colours and the few controls the settings use.
local _, T = ...
local K = {}
T.K = K
local function hex(h) return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 } end
local C = { bg = hex("131210"), panel = hex("1d1e20"), border = hex("3a3632"), accent = hex("e0a87f"), gold = hex("f0c060"),
  text = hex("ffffff"), soft = hex("a6a6a6"), title = hex("0c0b0a"), sel = hex("342923"), button = hex("ffec78"), off = hex("8a837c"), line = hex("2a2724") }
K.C = C

-- roundness: 0 (square) to 12, our own or the one CollectiveUI sets for all addons at once
local round = {}
function K.Roundness()
  local hub = type(TheCollectiveHub) == "table" and TheCollectiveHub.round
  local r = tonumber(hub) or T.db and tonumber(T.db.round) or 5
  return math.max(0, math.min(12, math.floor(r + 0.5)))
end
local function shape(t)
  local w, h = t:GetSize()
  local m, r = math.min(w or 0, h or 0), K.Roundness()
  if m > 0 then r = math.min(r, math.max(0, math.floor(m / 2) - 1)) end
  local file = round[t] .. r
  if t.roundIs == file then return end
  t.roundIs = file
  t:SetTexture(T.MEDIA .. "Round\\" .. file)
  local g = math.min(r + 3, 15)
  if t.SetTextureSliceMargins then
    t:SetTextureSliceMargins(g, g, g, g)
    if t.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then t:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched) end
  end
end
function K.Reround() for t in pairs(round) do shape(t) end end
local function piece(f, kind, layer, sub)
  local t = f:CreateTexture(nil, layer, nil, sub)
  t:SetAllPoints(f)
  round[t] = kind
  shape(t)
  return t
end

function K.Box(f, bg, edge)
  if not f.ctBg then f.ctBg, f.ctEdge = piece(f, "r", "BACKGROUND", 0), piece(f, "e", "BORDER", 0) end
  f.ctBg:SetVertexColor(bg[1], bg[2], bg[3], 1)
  f.ctEdge:SetVertexColor(edge[1], edge[2], edge[3], 1)
end

function K.Text(f, s, size, color, how)
  local t = f:CreateFontString(nil, "OVERLAY")
  t:SetFont(STANDARD_TEXT_FONT, size or 12, "")
  t:SetTextColor(color and color[1] or 1, color and color[2] or 1, color and color[3] or 1)
  t:SetJustifyH(how or "LEFT")
  t:SetText(s or "")
  return t
end

local function hover(b)
  b:HookScript("OnEnter", function(self) if self.ctEdge then self.ctEdge:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1) end end)
  b:HookScript("OnLeave", function(self) if self.Paint then self:Paint() end end)
end

-- a button; b.on() says whether it is the chosen one
function K.Button(parent, label, w, h, click, on)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h)
  b.label = K.Text(b, label, 12, C.button, "CENTER")
  b.label:SetPoint("CENTER")
  function b:Paint()
    local sel = on and on()
    K.Box(self, sel and C.sel or C.panel, sel and C.accent or C.border)
  end
  b:SetScript("OnClick", click)
  b:Paint()
  hover(b)
  return b
end

-- a line with a switch at its right end
function K.Switch(parent, label, get, set)
  local b = CreateFrame("Button", nil, parent)
  b:SetHeight(27)
  local t = K.Text(b, label, 12)
  t:SetPoint("LEFT") t:SetPoint("RIGHT", -38, 0)
  local line = b:CreateTexture(nil, "BACKGROUND")
  line:SetColorTexture(C.line[1], C.line[2], C.line[3], 1)
  line:SetPoint("BOTTOMLEFT") line:SetPoint("BOTTOMRIGHT") line:SetHeight(1)
  b.line = line
  local s = CreateFrame("Frame", nil, b)
  s:SetSize(30, 15) s:SetPoint("RIGHT") s:EnableMouse(false)
  local knob = s:CreateTexture(nil, "ARTWORK")
  knob:SetSize(12, 9)
  function b:Paint()
    local on = get()
    local c = on and C.accent or C.off
    K.Box(s, C.bg, c)
    knob:SetColorTexture(c[1], c[2], c[3], 1)
    knob:ClearAllPoints()
    knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
  end
  b:SetScript("OnClick", function() set(not get()) end)
  b:Paint()
  return b
end

-- a line with - value +
function K.Step(parent, label, get, set, d, lo, hi, unit)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(27)
  local line = f:CreateTexture(nil, "BACKGROUND")
  line:SetColorTexture(C.line[1], C.line[2], C.line[3], 1)
  line:SetPoint("BOTTOMLEFT") line:SetPoint("BOTTOMRIGHT") line:SetHeight(1)
  K.Text(f, label, 12):SetPoint("LEFT")
  local function go(n) set(math.max(lo, math.min(hi, get() + n))) end
  local more = K.Button(f, "+", 24, 21, function() go(d) end)
  more:SetPoint("RIGHT")
  local v = K.Text(f, "", 12, nil, "CENTER")
  v:SetWidth(42) v:SetPoint("RIGHT", more, "LEFT")
  local less = K.Button(f, "-", 24, 21, function() go(-d) end)
  less:SetPoint("RIGHT", v, "LEFT")
  f:EnableMouseWheel(true)
  f:SetScript("OnMouseWheel", function(_, n) go(n > 0 and d or -d) end)
  f.less, f.more = less, more
  function f:Paint() v:SetText(get() .. (unit or "")) end
  f:Paint()
  return f
end

function K.Head(parent, s)
  local f = CreateFrame("Frame", nil, parent)
  f:SetHeight(22)
  f.text = K.Text(f, s, 13, C.gold)
  f.text:SetPoint("LEFT")
  local line = f:CreateTexture(nil, "BACKGROUND")
  line:SetColorTexture(C.border[1], C.border[2], C.border[3], 1)
  line:SetPoint("BOTTOMLEFT") line:SetPoint("BOTTOMRIGHT") line:SetHeight(1)
  return f
end
