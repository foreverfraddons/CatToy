-- Cat Toy. Copyright (c) 2026 Fatedfr. All rights reserved. See LICENSE.txt.
-- Window: Cat Toy's own settings window and its minimap button. Built the first time they are needed.
local _, T = ...
local K, C = T.K, T.K.C
local W = {}
T.Window = W
local win, mini

local function build()
  win = CreateFrame("Frame", "CatToyWindow", UIParent)
  win:Hide()
  win:SetSize(T.Page.W, T.Page.H + 40)
  win:SetPoint("CENTER")
  win:SetFrameStrata("DIALOG")
  win:SetToplevel(true)
  win:SetMovable(true)
  win:SetClampedToScreen(true)
  win:EnableMouse(true)
  K.Box(win, C.bg, C.border)
  tinsert(UISpecialFrames, "CatToyWindow") -- Escape closes it
  local bar = CreateFrame("Frame", nil, win)
  bar:SetPoint("TOPLEFT", 1, -1) bar:SetPoint("TOPRIGHT", -1, -1) bar:SetHeight(38)
  bar:EnableMouse(true)
  bar:RegisterForDrag("LeftButton")
  bar:SetScript("OnDragStart", function() win:StartMoving() end)
  bar:SetScript("OnDragStop", function() win:StopMovingOrSizing() win:SetUserPlaced(false) end)
  K.Box(bar, C.title, C.title)
  local line = bar:CreateTexture(nil, "ARTWORK")
  line:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)
  line:SetPoint("BOTTOMLEFT") line:SetPoint("BOTTOMRIGHT") line:SetHeight(1)
  local icon = bar:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(T.MEDIA .. "icon") icon:SetSize(26, 26) icon:SetPoint("LEFT", 12, 0)
  K.Text(bar, "Cat Toy", 17, C.accent):SetPoint("LEFT", 46, 0)
  local close = K.Button(bar, "x", 26, 24, function() win:Hide() end)
  close:SetPoint("RIGHT", -8, 0)
  local back = K.Button(bar, "Back to defaults", 118, 24, T.Defaults)
  back:SetPoint("RIGHT", close, "LEFT", -8, 0)
  local on = K.Switch(bar, "On", function() return T.db.on end, function(v) T.Set("on", v) end)
  on:SetWidth(62) on:SetPoint("RIGHT", back, "LEFT", -14, 0)
  on.line:Hide()
  W.onSwitch = on
  local page = T.Page.Build(win)
  page:SetPoint("TOPLEFT", 0, -40)
  win:HookScript("OnShow", function() on:Paint() end)
end

function W.Toggle()
  if not win then build() win:Show() else win:SetShown(not win:IsShown()) end
end

---------------------------------------------------------------- minimap button
local function place()
  local a = math.rad(T.db.miniAngle)
  local r = Minimap:GetWidth() / 2 + 10
  mini:SetPoint("CENTER", Minimap, "CENTER", r * math.cos(a), r * math.sin(a))
end

function W.Mini()
  if W.onSwitch then W.onSwitch:Paint() end
  -- one button is enough when The Collective shows every addon in its window
  local hub = _G.TheCollectiveHub
  if not T.db.mini or not Minimap or type(hub) == "table" and hub.collective then if mini then mini:Hide() end return end
  if not mini then
    mini = CreateFrame("Button", "CatToyMinimapButton", Minimap)
    mini:SetSize(30, 30)
    mini:SetFrameStrata("MEDIUM") mini:SetFrameLevel(8)
    local bg = mini:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(T.MEDIA .. "soft") bg:SetAllPoints() bg:SetVertexColor(C.title[1], C.title[2], C.title[3])
    local edge = mini:CreateTexture(nil, "BORDER")
    edge:SetTexture(T.RingArt("plain", 26, 1.6, true)) edge:SetSize(26 * 1.34, 26 * 1.34) edge:SetPoint("CENTER")
    edge:SetVertexColor(C.accent[1], C.accent[2], C.accent[3])
    local icon = mini:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(T.MEDIA .. "icon") icon:SetSize(18, 18) icon:SetPoint("CENTER")
    mini:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    mini:RegisterForDrag("LeftButton")
    mini:SetScript("OnClick", function(_, b) if b == "RightButton" then T.Set("on", not T.db.on) else W.Toggle() end end)
    mini:SetScript("OnDragStart", function(self)
      self:SetScript("OnUpdate", function()
        local x, y = GetCursorPosition()
        local s, mx, my = Minimap:GetEffectiveScale(), Minimap:GetCenter()
        T.db.miniAngle = math.deg(math.atan2(y / s - my, x / s - mx)) % 360
        place()
      end)
    end)
    mini:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    mini:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:SetText("Cat Toy")
      GameTooltip:AddLine("Click: settings", 1, 1, 1)
      GameTooltip:AddLine("Right-click: switch it on or off", 1, 1, 1)
      GameTooltip:Show()
    end)
    mini:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  place()
  mini:Show()
end
