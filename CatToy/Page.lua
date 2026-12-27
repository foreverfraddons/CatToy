-- Cat Toy. Copyright (c) 2026 Fatedfr. All rights reserved. See LICENSE.txt.
-- Page: the settings themselves. T.Page.Build(parent) fills any frame of W x H, so another window can show them too.
local _, T = ...
local K, C = T.K, T.K.C
local P = { W = 800, H = 478, all = {} }
T.Page = P
local PH = 150 -- height of the picture
local SCENES = {
  { "Forest", { .302, .420, .439 }, { .247, .357, .376 }, { .196, .290, .302 }, { .157, .231, .231 } },
  { "Snow", { .788, .847, .871 }, { .875, .914, .925 }, { .933, .953, .957 }, { 1, 1, 1 } },
  { "Dungeon", { .102, .102, .133 }, { .133, .133, .173 }, { .090, .090, .114 }, { .063, .063, .078 } },
  { "Fire", { .478, .173, .078 }, { .659, .263, .102 }, { .816, .400, .122 }, { .941, .627, .251 } },
}

---------------------------------------------------------------- the picture
local function picture(parent)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(P.W - 32, PH)
  f:SetClipsChildren(true)
  local st = { fight = true, held = false, scene = 1, shake = T.NewShake(), next = .6, t = 0 }
  local sky = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  sky:SetAllPoints()
  local hills = {}
  for i = 1, 3 do
    hills[i] = f:CreateTexture(nil, "BACKGROUND", nil, -8 + i)
    hills[i]:SetAllPoints()
    hills[i]:SetTexture(T.MEDIA .. "hill" .. i)
  end
  function st.Scene(i)
    st.scene = i
    local s = SCENES[i]
    sky:SetColorTexture(s[2][1], s[2][2], s[2][3], 1)
    for n = 1, 3 do hills[n]:SetVertexColor(s[n + 2][1], s[n + 2][2], s[n + 2][3]) end
  end
  st.Scene(1)
  local ring = T.NewRing(f)
  st.ring = ring
  -- a small pointer of our own for when your mouse is somewhere else
  local ptr = CreateFrame("Frame", nil, ring.f)
  st.ptr = ptr
  ptr:SetSize(1, 1) ptr:SetPoint("CENTER")
  ptr:SetFrameLevel(ring.f:GetFrameLevel() + 8)
  local arrow = ptr:CreateTexture(nil, "OVERLAY")
  arrow:SetTexture(T.MEDIA .. "pointer")
  arrow:SetSize(32, 32)
  arrow:SetPoint("TOPLEFT", ptr, "CENTER", -2, 2)
  local hint = K.Text(f, "", 12)
  hint:SetPoint("BOTTOMLEFT", 8, 8)
  hint:SetShadowColor(0, 0, 0, 1) hint:SetShadowOffset(1, -1)

  function st.Demo(kind)
    local now = GetTime()
    local db = T.db
    if not db.on then return end
    st.next = now + 5 -- the picture's own show waits
    st.stop = nil ring:Stop()
    if kind == "find" then ring:Find(now) return end
    if db.cast then
      if kind == "cast" then ring:Cast("cast", nil, now, 2.5) st.stop = now + 2.5
      elseif kind == "channel" then ring:Cast("channel", nil, now, 3) st.stop = now + 3 end
    end
    if db.gcd then ring:Cool(nil, now, 1.5) end
  end
  function st.Hint()
    local db, s = T.db, nil
    if not db.on then s = "Off. Nothing runs."
    elseif not T.Visible(db, st.fight, st.held) then s = db.show == "fight" and "Hidden: you are not in a fight" or "Hidden: no mouse button is held"
    elseif st.over then s = db.shake and "Shake your mouse to try the closing ring" or "The ring follows your mouse"
    else s = "Move your mouse in here" end
    hint:SetText(s)
  end
  function st.Apply()
    ring.fight = st.fight
    ring:Apply(T.db)
    ring:Show(T.Visible(T.db, st.fight, st.held))
    st.Hint()
  end
  f:SetScript("OnUpdate", function(_, dt)
    local now, db = GetTime(), T.db
    if not db.on then return end
    local over = f:IsMouseOver()
    if over ~= st.over then
      st.over = over
      T.Engine.Quiet(over)
      ptr:SetShown(not over)
      ring.trail:Clear()
      st.Hint()
    end
    local x, y
    if over then
      local s = f:GetEffectiveScale()
      x, y = GetCursorPosition()
      x, y = x / s - f:GetLeft(), y / s - f:GetBottom()
      if db.shake and db.on and T.Shook(st.shake, x, now) then ring:Find(now) end
    else
      if not db.calm then st.t = st.t + dt end
      x = (P.W - 32) * (.5 + .33 * math.sin(st.t * .8))
      y = PH * (.52 + .24 * math.sin(st.t * 1.7))
      if now > st.next and db.on then st.Demo("cast") end
    end
    if st.stop and now >= st.stop then st.stop = nil ring:Stop() end
    ring:Dim(st.held and db.show ~= "held" and (db.cam and .45 or 0) or 1)
    ring:Tick(x, y, now, dt)
  end)
  f:SetScript("OnHide", function() st.over = nil T.Engine.Quiet(false) ring:Stop() ring.gcd:Clear() st.stop = nil end)
  f.st = st
  return f
end

---------------------------------------------------------------- the page
function P.Build(parent)
  local page = CreateFrame("Frame", nil, parent)
  page:SetSize(P.W, P.H)
  local paint = {}
  local function add(w) paint[#paint + 1] = w return w end
  local function get(k) return function() return T.db[k] end end
  local function set(k) return function(v) T.Set(k, v) end end

  local pic = picture(page)
  pic:SetPoint("TOPLEFT", 16, -12)
  local st = pic.st
  local frame = CreateFrame("Frame", nil, page)
  frame:SetPoint("TOPLEFT", pic, -1, 1) frame:SetPoint("BOTTOMRIGHT", pic, 1, -1)
  frame:SetFrameLevel(math.max(0, pic:GetFrameLevel() - 1))
  local edge = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
  edge:SetAllPoints() edge:SetColorTexture(C.border[1], C.border[2], C.border[3], 1)

  -- try it
  local y = -(12 + PH + 10)
  local try = K.Text(page, "Try it:", 12, C.soft)
  try:SetPoint("TOPLEFT", 16, y - 7)
  local x = 60
  local function tryb(label, w, click, on)
    local b = add(K.Button(page, label, w, 26, click, on))
    b:SetPoint("TOPLEFT", x, y)
    x = x + w + 6
    return b
  end
  tryb("Cast", 54, function() st.Demo("cast") end)
  tryb("Instant spell", 92, function() st.Demo("instant") end)
  tryb("Channel", 68, function() st.Demo("channel") end)
  tryb("Find my mouse", 104, function() st.Demo("find") end)
  tryb("In a fight", 76, function() st.fight = not st.fight P.Refresh() end, function() return st.fight end)
  tryb("Mouse button held", 124, function() st.held = not st.held P.Refresh() end, function() return st.held end)
  for i = #SCENES, 1, -1 do
    local b = CreateFrame("Button", nil, page)
    b:SetSize(26, 26)
    b:SetPoint("TOPRIGHT", -16 - (#SCENES - i) * 31, y)
    function b:Paint() K.Box(self, SCENES[i][3], st.scene == i and C.accent or C.border) end
    b:SetScript("OnClick", function() st.Scene(i) P.Refresh() end)
    b:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP") GameTooltip:SetText("Behind it: " .. SCENES[i][1]) GameTooltip:Show() end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    add(b)
  end

  -- looks
  y = y - 36
  local lw = (P.W - 32 - 5 * 8) / 6
  for i, l in ipairs(T.LOOKS) do
    local b = add(K.Button(page, l[2], lw, 46, function()
      local db = T.db
      db.look, db.class = l[1], false
      db.r, db.g, db.b = l[3][1], l[3][2], l[3][3]
      T.Changed()
    end, function() return T.db.look == l[1] end))
    b:SetPoint("TOPLEFT", 16 + (i - 1) * (lw + 8), y)
    b.label:ClearAllPoints()
    b.label:SetPoint("LEFT", 48, 0)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetPoint("CENTER", b, "LEFT", 25, 0)
    local k = l[1]
    if k == "dot" then t:SetTexture(T.MEDIA .. "soft") t:SetSize(16, 16)
    elseif k == "feather" then t:SetTexture(T.MEDIA .. "feather") t:SetSize(34, 34)
    else t:SetTexture(T.RingArt((k == "yarn" or k == "dash") and k or "plain", 28, k == "thin" and 1 or 2.4, false)) t:SetSize(28 * 1.34, 28 * 1.34) end
    t:SetVertexColor(l[3][1], l[3][2], l[3][3])
  end

  -- three columns
  y = y - 58
  local cw = (P.W - 32 - 2 * 24) / 3
  local col, cy
  local function start(n) col, cy = 16 + (n - 1) * (cw + 24), y end
  local function put(w, gap)
    w:SetWidth(cw)
    w:SetPoint("TOPLEFT", col, cy)
    cy = cy - w:GetHeight() - (gap or 0)
    return w
  end
  local function choice(k, list)
    local f = CreateFrame("Frame", nil, page)
    f:SetHeight(32)
    local w = (cw - (#list - 1) * 5) / #list
    for i, c in ipairs(list) do
      local b = add(K.Button(f, c[2], w, 24, function() T.Set(k, c[1]) end, function() return T.db[k] == c[1] end))
      b:SetPoint("LEFT", (i - 1) * (w + 5), 0)
    end
    return put(f)
  end
  local function switch(k, label) return put(add(K.Switch(page, label, get(k), set(k)))) end

  start(1)
  put(K.Head(page, "Ring"))
  put(add(K.Step(page, "Size", get("size"), set("size"), 4, 32, 96)))
  put(add(K.Step(page, "Thickness", get("thick"), set("thick"), 1, 1, 8)))
  put(add(K.Step(page, "Opacity", get("op"), set("op"), 10, 20, 100, "%")))
  local colors = CreateFrame("Frame", nil, page)
  colors:SetHeight(30)
  local cl = add(K.Button(colors, "Class", 44, 21, function() T.Set("class", true) end, function() return T.db.class end))
  cl:SetPoint("RIGHT")
  for i, c in ipairs(T.COLORS) do
    local b = CreateFrame("Button", nil, colors)
    b:SetSize(19, 19)
    b:SetPoint("RIGHT", cl, "LEFT", -5 - (#T.COLORS - i) * 22, 0)
    function b:Paint()
      local db = T.db
      local on = not db.class and math.abs(db.r - c[2][1]) + math.abs(db.g - c[2][2]) + math.abs(db.b - c[2][3]) < .02
      K.Box(self, c[2], on and C.gold or C.border)
    end
    b:SetScript("OnClick", function()
      local db = T.db
      db.class, db.r, db.g, db.b = false, c[2][1], c[2][2], c[2][3]
      T.Changed()
    end)
    add(b)
  end
  K.Text(colors, "Colour", 12):SetPoint("LEFT")
  put(colors)
  switch("outline", "Dark outline")
  switch("dot", "Centre dot")

  start(2)
  put(K.Head(page, "Casting"))
  switch("cast", "Circle for casts and channels")
  switch("gcd", "Circle for the global cooldown")
  cy = cy - 12
  put(K.Head(page, "When it shows"))
  choice("show", { { "always", "Always" }, { "fight", "In a fight" }, { "held", "Button held" } })
  switch("cam", "Mark the spot in camera turns")
  -- the ring's colour while you fight
  local fight = CreateFrame("Frame", nil, page)
  fight:SetHeight(30)
  local same = add(K.Button(fight, "Same", 44, 21, function() T.Set("fightColor", false) end, function() return not T.db.fightColor end))
  same:SetPoint("RIGHT")
  for i, c in ipairs(T.COLORS) do
    local b = CreateFrame("Button", nil, fight)
    b:SetSize(19, 19)
    b:SetPoint("RIGHT", same, "LEFT", -5 - (#T.COLORS - i) * 22, 0)
    function b:Paint()
      local db = T.db
      local on = db.fightColor and math.abs(db.fr - c[2][1]) + math.abs(db.fg - c[2][2]) + math.abs(db.fb - c[2][3]) < .02
      K.Box(self, c[2], on and C.gold or C.border)
    end
    b:SetScript("OnClick", function()
      local db = T.db
      db.fightColor, db.fr, db.fg, db.fb = true, c[2][1], c[2][2], c[2][3]
      T.Changed()
    end)
    add(b)
  end
  K.Text(fight, "In a fight", 12):SetPoint("LEFT")
  put(fight)

  start(3)
  put(K.Head(page, "Trail"))
  choice("trail", { { "off", "Off" }, { "short", "Short" }, { "long", "Long" } })
  cy = cy - 12
  put(K.Head(page, "Finding it and comfort"))
  switch("shake", "Shake the mouse to find it")
  local calm = switch("calm", "Calm: no extra motion")
  calm:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("No trail, no swinging, no closing ring.")
    GameTooltip:AddLine("Cast and cooldown circles keep working.", 1, 1, 1)
    GameTooltip:Show()
  end)
  calm:HookScript("OnLeave", function() GameTooltip:Hide() end)
  switch("mini", "Button at the minimap")

  function page.Refresh()
    if not page:IsVisible() then return end
    st.Apply()
    for i = 1, #paint do paint[i]:Paint() end
  end
  page:SetScript("OnShow", page.Refresh)
  page.st = st
  P.all[#P.all + 1] = page
  return page
end

function P.Refresh() for i = 1, #P.all do P.all[i].Refresh() end end
