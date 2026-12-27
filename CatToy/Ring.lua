-- Cat Toy. Copyright (c) 2026 Fatedfr. All rights reserved. See LICENSE.txt.
-- Ring: one ring with its circles, trail and "here I am" pulse. The mouse has one, the settings picture has one.
-- The game itself draws the cast and cooldown circles (Cooldown frames), so hidden times in a fight don't matter.
local _, T = ...
local floor, max, min, exp, log = math.floor, math.max, math.min, math.exp, math.log
local PAD = 1.34 -- same numbers as tools/draw_art.py
local STEP = log(.25 / .0104) / 29 -- fine enough that every step of Thickness is a different picture
local M = {}
M.__index = M

function T.RingArt(kind, diameter, thick, outline)
  local i = floor(log(max(thick / diameter, .0104) / .0104) / STEP + .5) + 1
  i = min(30, max(1, i))
  return string.format("%sRings\\%s_%02d%s", T.MEDIA, kind, i, outline and "o" or "")
end

local function smooth(t)
  if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) t:SetTexelSnappingBias(0) end
  return t
end

local function tex(f, layer, sub)
  local t = smooth(f:CreateTexture(nil, layer, nil, sub))
  t:SetPoint("CENTER", f, "CENTER")
  return t
end

local function circle(f, level)
  local c = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
  c:ClearAllPoints()
  c:SetPoint("CENTER", f, "CENTER")
  c:SetFrameLevel(f:GetFrameLevel() + level)
  c:EnableMouse(false)
  c:SetDrawEdge(false)
  c:SetDrawBling(false)
  c:SetHideCountdownNumbers(true)
  c.noCooldownCount = true -- no numbers from cooldown text addons
  return c
end

function T.NewRing(parent, strata)
  local o = setmetatable({ parent = parent, sw = 0, a = 1 }, M)
  o.trail = T.NewTrail(parent)
  local f = CreateFrame("Frame", nil, parent)
  if strata then f:SetFrameStrata(strata) o.trail.f:SetFrameStrata(strata) end
  f:SetFrameLevel(o.trail.f:GetFrameLevel() + 5)
  f:SetSize(2, 2)
  f:EnableMouse(false)
  o.f = f
  local body = CreateFrame("Frame", nil, f)
  body:SetAllPoints(f)
  body:EnableMouse(false)
  body:Hide()
  o.body = body
  o.glow, o.main = tex(body, "ARTWORK", 0), tex(body, "ARTWORK", 1)
  o.hang, o.spot = tex(body, "ARTWORK", 2), tex(body, "ARTWORK", 3)
  o.glow:SetTexture(T.MEDIA .. "glow")
  o.hang:SetTexture(T.MEDIA .. "hang")
  o.track = tex(body, "BACKGROUND")
  o.track:Hide()
  o.cast, o.gcd = circle(body, 1), circle(body, 2)
  o.p1, o.p2 = tex(f, "OVERLAY"), tex(f, "OVERLAY")
  o.p1:Hide() o.p2:Hide()
  -- what a click does: one ring that opens, or eight sparks
  o.wave = tex(f, "OVERLAY") o.wave:Hide()
  o.sparks = {}
  for i = 1, 8 do o.sparks[i] = tex(f, "OVERLAY") o.sparks[i]:SetTexture(T.MEDIA .. "soft") o.sparks[i]:Hide() end
  return o
end

local function size(t, d) t:SetSize(d * PAD, d * PAD) end

function M:Apply(db)
  local r, g, b = T.Color(db)
  self.db = db
  local look, s, t, out, op = db.look, db.size, db.thick, db.outline, db.op / 100
  local kind = (look == "yarn" or look == "dash") and look or "plain"
  local mt = look == "thin" and .6 + .4 * t or look == "feather" and t * .7 or t
  self.calm, self.r = db.calm, s / 2
  self.main:SetShown(look ~= "dot")
  self.main:SetTexture(T.RingArt(kind, s, mt, out))
  self.main:SetVertexColor(r, g, b, op)
  size(self.main, s)
  -- the laser pointer: one shape in your colour, with a soft shine of the same colour round it
  local ld = db.laser
  if look == "dot" then self.r = ld / 2 end
  self.glow:SetShown(look == "dot" and db.halo)
  self.glow:SetSize(ld * 3.2, ld * 3.2)
  self.glow:SetVertexColor(r, g, b, op * .75)
  self.hang:SetShown(look == "feather")
  self.hang:SetSize(104, 104)
  self.hang:SetVertexColor(r, g, b, op)
  self.hang:SetPoint("CENTER", self.f, "CENTER", -.574 * s / 2, -.819 * s / 2)
  self.hang:SetRotation(0)
  self.sw, self.swShown = 0, 0
  local spot = db.dot or look == "thin" or look == "dot"
  self.spot:SetShown(spot)
  if look == "dot" then
    self.spot:SetTexture(T.MEDIA .. "Laser\\" .. db.shape .. (db.hot and "_hot" or ""))
    self.spot:SetSize(ld * 1.25, ld * 1.25)
  else
    self.spot:SetTexture(T.MEDIA .. "dot")
    local sd = min(8, max(4, s * .3)) self.spot:SetSize(sd, sd)
  end
  self.spot:SetVertexColor(r, g, b, op)
  self.spotW = self.spot:GetWidth()
  -- circles: they keep clear of a thick ring
  local ct = t + .6
  local base = look == "dot" and max(ld * 1.6, 14) or s
  local cd = max(12, (base + 2 * max(min(8, base * .25), t + 2)) * db.castSize / 100)
  self.castArt = T.RingArt(kind, cd, ct, out)
  size(self.cast, cd)
  self.cast:SetSwipeTexture(self.castArt)
  self.track:SetTexture(T.RingArt("plain", cd, 4.4, false))
  self.track:SetVertexColor(0, 0, 0, .5)
  size(self.track, cd)
  local gd = base - 2 * max(7, t / 2 + 4)
  local inside = look ~= "dot" and gd >= 14
  gd = gd * db.castSize / 100
  if not inside or gd < 12 or cd - gd < 8 then gd = cd + 2 * max(4, t) end -- no room inside: it goes round the outside
  size(self.gcd, gd)
  self.gcd:SetSwipeTexture(T.RingArt(kind, gd, 2.2, out))
  self:Tint()
  self.gcd:SetReverse(false)
  self.p1:SetTexture(T.RingArt("plain", 100, 3, out))
  self.p2:SetTexture(T.RingArt("plain", 100, 3, out))
  self.p1:SetVertexColor(r, g, b) self.p2:SetVertexColor(r, g, b)
  if not db.cast then self:Stop() end
  if not db.gcd then self.gcd:Clear() end
  self.wave:SetTexture(T.RingArt("plain", 60, 3, false))
  self.wave:SetVertexColor(r, g, b)
  for i = 1, 8 do self.sparks[i]:SetVertexColor(r, g, b) end
  self.trail:Apply(db, r, g, b)
  self.x = nil
end

-- the colours of the two circles. icon: the picture of the spell they stand for
function M:Tint()
  local db = self.db
  if not db then return end
  local r, g, b = T.CircleColor(db, "cast", self.icon)
  self.cast:SetSwipeColor(r, g, b, 1)
  self.cast:SetReverse(self.kind ~= "channel")
  r, g, b = T.CircleColor(db, "cool", self.last)
  self.gcd:SetSwipeColor(r, g, b, 1)
end

-- kind = "cast" or "channel"; the time comes as the game's own duration object, or as plain numbers
local function feed(c, obj, start, dur)
  if obj then c:SetCooldownFromDurationObject(obj) else c:SetCooldown(start, dur) end
end
function M:Cast(kind, obj, start, dur, icon)
  self.kind = kind
  if T.Hidden(icon) then icon = false end -- (a hidden picture: the chosen colour)
  if icon ~= nil then self.icon, self.last = icon, icon end
  self:Tint()
  local ok, err = pcall(feed, self.cast, obj, start, dur)
  if not ok then T.Err("cast circle", err) self:Stop() return false end
  self.track:Show()
  return true
end
-- the spell the cooldown belongs to
function M:Spell(icon) self.last = icon self:Tint() end
function M:Stop()
  self.kind = nil
  self.cast:Clear()
  self.track:Hide()
end
function M:Cool(obj, start, dur)
  local ok, err = pcall(feed, self.gcd, obj, start, dur)
  if not ok then T.Err("cooldown circle", err) self.gcd:Clear() return false end
  return true
end

function M:Show(on)
  if self.shown == on then return end
  self.shown = on
  self.body:SetShown(on and self.a > 0)
  if not on then self.trail:Clear() self:ClickEnd() end -- (nothing ticks while hidden: a click must not stay on the screen)
end

function M:Dim(a)
  if self.a == a then return end
  self.a = a
  if a > 0 then self.body:SetAlpha(a) end
  self.body:SetShown(self.shown and a > 0) -- really hidden at 0: the circles don't have to follow alpha
end

local CLICK = { ripple = .38, squeeze = .22, burst = .42 }
function M:Click(now)
  local how = self.db and self.db.click
  if not CLICK[how] or not self.shown or self.a <= 0 then return end
  self:ClickEnd()
  self.hit, self.how = now, self.calm and "ripple" or how
end
function M:ClickEnd()
  if not self.hit then return end
  self.hit = nil
  self.wave:Hide()
  for i = 1, 8 do self.sparks[i]:Hide() end
  self:Grow(1)
end
-- the ring or the laser, this much of its size
function M:Grow(k)
  local db = self.db
  size(self.main, db.size * k)
  self.spot:SetSize(self.spotW * k, self.spotW * k)
  if db.look == "dot" then self.glow:SetSize(db.laser * 3.2 * k, db.laser * 3.2 * k) end
end
local COS, SIN = {}, {}
for i = 1, 8 do COS[i], SIN[i] = math.cos((i - .5) * math.pi / 4), math.sin((i - .5) * math.pi / 4) end
function M:ClickTick(now)
  local how = self.how
  local k = (now - self.hit) / CLICK[how]
  if k >= 1 or k < 0 then self:ClickEnd() return end
  if how == "squeeze" then self:Grow(k < .35 and 1 - .3 * k / .35 or .7 + .3 * (k - .35) / .65)
  elseif how == "ripple" then
    local e = 1 - (1 - k) * (1 - k)
    size(self.wave, 2 * (self.r + 4 + (self.calm and 6 or 26 * e)))
    self.wave:SetAlpha((1 - k) * .9) self.wave:Show()
  else
    local d, z = self.r + 4 + 24 * (1 - (1 - k) * (1 - k)), 6 * (1 - k * .6)
    for i = 1, 8 do local p = self.sparks[i] p:SetPoint("CENTER", self.f, "CENTER", COS[i] * d, SIN[i] * d) p:SetSize(z, z) p:SetAlpha(1 - k) p:Show() end
  end
end

function M:Find(now)
  self.find = now
end

-- once a frame while something shows
function M:Tick(x, y, now, dt)
  local moved = x ~= self.x or y ~= self.y
  local shown = self.shown
  if moved then
    self.f:SetPoint("CENTER", self.parent, "BOTTOMLEFT", x, y)
    if shown then self.trail:Move(x, y, now) end
  end
  if shown then
    self.trail:Fade(now)
    if not self.calm and self.hang:IsShown() then
      local v = 0
      if moved and self.x and dt > 0 then v = max(-1, min(1, (x - self.x) / dt / 700)) end
      local sw = self.sw + (v - self.sw) * (1 - exp(-7 * dt))
      if sw < .004 and sw > -.004 then sw = 0 end
      self.sw = sw
      if sw ~= self.swShown then self.swShown = sw self.hang:SetRotation(-sw * .9) end
    end
  end
  self.x, self.y = x, y
  if self.hit then self:ClickTick(now) end
  local t = self.find
  if t then
    local k = (now - t) / .8
    if k >= 1 or k < 0 then
      self.find = nil
      self.p1:Hide() self.p2:Hide()
    elseif self.calm then
      size(self.p1, 140) self.p1:SetAlpha(1) self.p1:Show() self.p2:Hide()
    else
      for i = 1, 2 do
        local p = i == 1 and self.p1 or self.p2
        local q = max(0, k * 1.25 - (i - 1) * .22)
        if q < 1 then
          size(p, 2 * (self.r + 110 * (1 - q) * (1 - q)))
          p:SetAlpha(.35 + .65 * q)
          p:Show()
        else p:Hide() end
      end
    end
  end
end

-- nothing left to move by itself?
function M:Resting()
  return self.trail.live == 0 and not self.find and not self.hit and self.sw == 0
end
