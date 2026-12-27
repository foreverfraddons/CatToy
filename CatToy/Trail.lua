-- Cat Toy. Copyright (c) 2026 Fatedfr. All rights reserved. See LICENSE.txt.
-- Trail: a fixed number of pieces, made once and used again and again. Nothing is created while the mouse moves.
local _, T = ...
local sin, sqrt = math.sin, math.sqrt
local N = 32
local LIFE = { short = .32, long = .75 }
local M = {}
M.__index = M

function T.NewTrail(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetAllPoints(parent)
  f:EnableMouse(false)
  return setmetatable({ f = f, parent = parent, i = 0, n = 0, live = 0, lines = {}, stamps = {},
    tt = {}, sx = {}, sy = {}, ph = 0 }, M)
end

function M:Apply(db, r, g, b)
  self:Clear()
  self.life = LIFE[db.trail]
  if db.calm then self.life = nil end
  if not self.life then return end
  local look = db.look
  self.stamp = look == "dash" or look == "feather"
  self.look, self.op = look, db.op / 100
  self.step = look == "dash" and 13 or look == "feather" and 46 or 3
  local pool = self.stamp and self.stamps or self.lines
  for i = 1, N do
    local p = pool[i]
    if not p then
      if self.stamp then
        p = self.f:CreateTexture(nil, "ARTWORK")
      else
        p = self.f:CreateLine(nil, "ARTWORK")
        p:SetTexture(T.MEDIA .. "line")
      end
      p:Hide()
      pool[i] = p
    end
    if self.stamp then p:SetTexture(T.MEDIA .. (look == "dash" and "soft" or "feather")) end
    p:SetVertexColor(r, g, b)
  end
  self.pool = pool
end

function M:Color(r, g, b)
  if not (self.life and self.pool) then return end
  for i = 1, N do self.pool[i]:SetVertexColor(r, g, b) end -- how faded a piece is (SetAlpha) stays: Fade sets it every frame
end

function M:Clear()
  if self.live > 0 and self.pool then
    for i = 1, N do self.pool[i]:Hide() self.tt[i] = nil end
  end
  self.live, self.lx = 0, nil
end

-- the pointer is at x, y now
function M:Move(x, y, now)
  local life = self.life
  if not life then return end
  local lx, ly = self.lx, self.ly
  if not lx or now - self.lt > life then -- a fresh start, not a line across the screen
    self.lx, self.ly, self.lt, self.wx, self.wy = x, y, now, x, y
    return
  end
  local dx, dy = x - lx, y - ly
  local d = sqrt(dx * dx + dy * dy)
  if d < self.step then return end
  if not self.stamp and now - self.lt < life / (N - 2) then return end
  local i = self.i % N + 1
  self.i = i
  if not self.tt[i] then self.live = self.live + 1 end
  self.tt[i] = now
  local p = self.pool[i]
  if self.stamp then
    self.sx[i], self.sy[i] = x, y
    if self.look == "feather" then self.ph = self.ph + 2.1 p:SetRotation(self.ph) end
    p:SetPoint("CENTER", self.parent, "BOTTOMLEFT", x, y)
  else
    local wx, wy = x, y
    if self.look == "yarn" then
      self.ph = self.ph + 1.3
      local m = 4 * sin(self.ph)
      wx, wy = x - dy / d * m, y + dx / d * m
    end
    p:SetStartPoint("BOTTOMLEFT", self.parent, self.wx, self.wy)
    p:SetEndPoint("BOTTOMLEFT", self.parent, wx, wy)
    self.wx, self.wy = wx, wy
  end
  self.lx, self.ly, self.lt = x, y, now
  p:Show()
end

function M:Fade(now)
  if self.live == 0 then return end
  local tt, pool, life, look, op = self.tt, self.pool, self.life, self.look, self.op
  for i = 1, N do
    local t = tt[i]
    if t then
      local k = 1 - (now - t) / life
      local p = pool[i]
      if k <= 0 then
        p:Hide()
        tt[i] = nil
        self.live = self.live - 1
      elseif look == "dash" then
        p:SetAlpha(k * .8 * op)
        local s = 4 + 6 * k
        p:SetSize(s, s)
      elseif look == "feather" then
        p:SetAlpha(k * .9 * op)
        p:SetSize(20, 20)
        p:SetPoint("CENTER", self.parent, "BOTTOMLEFT", self.sx[i], self.sy[i] - 26 * (1 - k))
      elseif look == "yarn" then
        p:SetAlpha((k < .5 and k * 2 or 1) * op)
        p:SetThickness(2.6)
      else
        p:SetAlpha(k * .65 * op)
        p:SetThickness(1 + 9 * k)
      end
    end
  end
end
