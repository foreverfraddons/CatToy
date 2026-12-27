-- Cat Toy. Copyright (c) 2026 Fatedfr. All rights reserved. See LICENSE.txt.
-- Page: the settings themselves. T.Page.Build(parent) fills any frame of W x H, so another window can show them too.
local _, T = ...
local K, C = T.K, T.K.C
local P = { W = 800, H = 572, all = {} }
T.Page = P
local PH = 130 -- height of the picture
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

  st.spells = { 135812, 135846, 136048, 136197, 135920 } -- fire, frost, nature, shadow, holy
  function st.Demo(kind)
    local now = GetTime()
    local db = T.db
    if not db.on then return end
    st.next = now + 5 -- the picture's own show waits
    st.stop = nil ring:Stop()
    if kind == "find" then ring:Find(now) return end
    if kind == "click" then ring:Click(now) return end
    st.n = (st.n or 0) % #st.spells + 1
    local pic = st.spells[st.n] -- another spell each time, so "like the spell" can be seen
    if db.cast then
      if kind == "cast" then ring:Cast("cast", nil, now, 2.5, pic) st.stop = now + 2.5
      elseif kind == "channel" then ring:Cast("channel", nil, now, 3, pic) st.stop = now + 3 end
    end
    if db.gcd then ring:Spell(pic) ring:Cool(nil, now, 1.5) end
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
      local down = IsMouseButtonDown() and true or false
      if down and not st.down then ring:Click(now) end
      st.down = down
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
  tryb("Click", 54, function() st.Demo("click") end)
  tryb("Cast", 54, function() st.Demo("cast") end)
  tryb("Instant spell", 88, function() st.Demo("instant") end)
  tryb("Channel", 68, function() st.Demo("channel") end)
  tryb("Find my mouse", 98, function() st.Demo("find") end)
  tryb("In a fight", 76, function() st.fight = not st.fight P.Refresh() end, function() return st.fight end)
  tryb("Button held", 84, function() st.held = not st.held P.Refresh() end, function() return st.held end)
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
    if k == "dot" then t:SetTexture(T.MEDIA .. "Laser\\paw") t:SetSize(26, 26)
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

  -- two lines: what it follows (buttons at the right), then six colours and any other one. keys: where r, g, b live; how: { setting, own value, { value, label, width }... }
  local function same(a, b) return math.abs(a - b) < .01 end
  local function colour(label, keys, how)
    local f = CreateFrame("Frame", nil, page)
    f:SetHeight(56)
    K.Text(f, label, 12):SetPoint("TOPLEFT", 0, -8)
    local db = function() return T.db end
    local function own() return how.setting == "class" and not db().class or how.setting ~= "class" and db()[how.setting] == "own" end
    local function take(r2, g2, b2)
      local d = db()
      if how.setting == "class" then d.class = false else d[how.setting] = "own" end
      d[keys[1]], d[keys[2]], d[keys[3]] = r2, g2, b2
      T.Changed()
    end
    local at = 0
    for n = #how, 1, -1 do
      local h = how[n]
      local b = add(K.Button(f, h[2], h[3], 21, function() T.Set(how.setting, h[1]) end, function() return db()[how.setting] == h[1] end))
      b:SetPoint("TOPRIGHT", -at, -3) at = at + h[3] + 5
    end
    for n, c in ipairs(T.COLORS) do
      local b = CreateFrame("Button", nil, f)
      b:SetSize(21, 21) b:SetPoint("BOTTOMLEFT", (n - 1) * 26, 5)
      function b:Paint() local d = db() K.Box(self, c[2], own() and same(d[keys[1]], c[2][1]) and same(d[keys[2]], c[2][2]) and same(d[keys[3]], c[2][3]) and C.gold or C.border) end
      b:SetScript("OnClick", function() take(c[2][1], c[2][2], c[2][3]) end)
      add(b)
    end
    -- any colour: the game's own colour wheel. The box shows the one in use
    local any = CreateFrame("Button", nil, f)
    any:SetSize(74, 21) any:SetPoint("BOTTOMRIGHT", 0, 5)
    local word = K.Text(any, "Any...", 12, C.text, "CENTER") word:SetPoint("CENTER") word:SetShadowColor(0, 0, 0, 1) word:SetShadowOffset(1, -1)
    function any:Paint()
      local d = db()
      local r, g, b = d[keys[1]], d[keys[2]], d[keys[3]]
      if not own() then if keys[1] == "r" then r, g, b = T.Color(d) else r, g, b = T.CircleColor(d, keys[1] == "cr" and "cast" or "cool") end end
      local dark = r * .3 + g * .59 + b * .11 > .55 -- (readable on any colour)
      word:SetShadowOffset(dark and 0 or 1, dark and 0 or -1)
      word:SetTextColor(dark and .07 or 1, dark and .07 or 1, dark and .07 or 1)
      K.Box(self, { r, g, b }, own() and C.gold or C.border)
    end
    any:SetScript("OnClick", function()
      local p = ColorPickerFrame
      if not (p and p.SetupColorPickerAndShow) then return end
      local d = db()
      local r0, g0, b0, was = d[keys[1]], d[keys[2]], d[keys[3]], d[how.setting]
      p:SetupColorPickerAndShow({ r = r0, g = g0, b = b0, hasOpacity = false, swatchFunc = function() take(p:GetColorRGB()) end,
        cancelFunc = function() take(r0, g0, b0) T.Set(how.setting, was) end })
    end)
    add(any)
    local line = f:CreateTexture(nil, "BACKGROUND")
    line:SetColorTexture(C.line[1], C.line[2], C.line[3], 1) line:SetPoint("BOTTOMLEFT") line:SetPoint("BOTTOMRIGHT") line:SetHeight(1)
    return put(f)
  end
  local function laser() return T.db.look == "dot" end

  start(1)
  local ringHead = put(K.Head(page, "Ring"))
  colour("Colour", { "r", "g", "b" }, { setting = "class", { true, "My class", 66 } })
  local function thickest() return math.max(1, math.min(8, math.floor(T.db.size / 4))) end -- (a small ring has no room for more)
  put(add(K.Step(page, "Size", function() return T.db[laser() and "laser" or "size"] end, function(v) local k = laser() and "laser" or "size" T.Set(k, math.max(T.RANGE[k][1], math.min(T.RANGE[k][2], v))) end, 2, 4, 96)))
  put(add(K.Step(page, "Opacity", get("op"), set("op"), 10, 20, 100, "%")))
  local from = cy
  local onlyRing, onlyLaser = {}, {}
  onlyRing[1] = put(add(K.Step(page, "Thickness", function() return math.min(T.db.thick, thickest()) end, function(v) T.Set("thick", math.min(v, thickest())) end, 1, 1, 8)))
  onlyRing[2] = switch("outline", "Dark outline")
  onlyRing[3] = switch("dot", "Centre dot")
  cy = from
  local shapes = CreateFrame("Frame", nil, page)
  shapes:SetHeight(76)
  for i, h in ipairs(T.SHAPES) do
    local b = add(K.Button(shapes, "", 42, 32, function() T.Set("shape", h[1]) end, function() return T.db.shape == h[1] end))
    b:SetPoint("TOPLEFT", (i - 1) % 5 * 49, -4 - math.floor((i - 1) / 5) * 36)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetTexture(T.MEDIA .. "Laser\\" .. h[1]) t:SetSize(22, 22) t:SetPoint("CENTER")
    local paint_ = b.Paint
    function b:Paint() paint_(self) t:SetVertexColor(T.Color(T.db)) end
    b:HookScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP") GameTooltip:SetText(h[2]) GameTooltip:Show() end)
    b:HookScript("OnLeave", function() GameTooltip:Hide() end)
  end
  onlyLaser[1] = put(shapes)
  onlyLaser[2] = switch("halo", "Shine around it")
  onlyLaser[3] = switch("hot", "Brightest in the middle")

  start(2)
  put(K.Head(page, "Casting"))
  switch("cast", "Circle for casts and channels")
  colour("Its colour", { "cr", "cg", "cb" }, { setting = "castHow", { "ring", "Like the ring", 88 }, { "spell", "Like the spell", 88 } })
  switch("gcd", "Circle for the global cooldown")
  colour("Its colour", { "gr", "gg", "gb" }, { setting = "coolHow", { "ring", "Like the ring", 88 }, { "spell", "Like the spell", 88 } })
  put(add(K.Step(page, "Size of the circles", get("castSize"), set("castSize"), 10, 40, 200, "%")))
  cy = cy - 12
  put(K.Head(page, "When it shows"))
  choice("show", { { "always", "Always" }, { "fight", "In a fight" }, { "held", "Button held" } })
  switch("cam", "Mark the spot in camera turns")

  start(3)
  put(K.Head(page, "When you click"))
  choice("click", { { "off", "Off" }, { "ripple", "Ripple" }, { "squeeze", "Squeeze" }, { "burst", "Sparks" } })
  cy = cy - 12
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
  -- the corners of these buttons and boxes; CollectiveUI can set them for all addons at once
  local corners = add(K.Step(page, "Round corners", get("round"), set("round"), 1, 0, 12))
  local above = K.Text(page, "Round corners: set in CollectiveUI", 12, C.soft)
  put(corners)
  above:SetPoint("LEFT", corners, "LEFT")

  function page.Refresh()
    if not page:IsVisible() then return end
    st.Apply()
    local l = laser()
    ringHead.text:SetText(l and "Laser pointer" or "Ring")
    for i = 1, 3 do onlyRing[i]:SetShown(not l) onlyLaser[i]:SetShown(l) end
    local shared = type(TheCollectiveHub) == "table" and tonumber(TheCollectiveHub.round) ~= nil
    corners:SetShown(not shared) above:SetShown(shared)
    for i = 1, #paint do paint[i]:Paint() end
    K.Reround()
  end
  page:SetScript("OnShow", page.Refresh)
  page.st = st
  P.all[#P.all + 1] = page
  return page
end

function P.Refresh() for i = 1, #P.all do P.all[i].Refresh() end end
