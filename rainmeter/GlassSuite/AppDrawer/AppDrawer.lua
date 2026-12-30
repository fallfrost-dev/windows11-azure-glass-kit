local counts = { 9, 8, 8 }
local state = { 1, 0, 0 }
local cols = 4
local padX = 14
local tileW = 86
local tileH = 74
local colGap = 8
local rowGap = 8
local headerH = 34
local topY = 46
local tabGap = 10

function Initialize()
  for i = 1, #counts do
    local v = tonumber(SKIN:GetVariable('Open' .. i, i == 1 and '1' or '0'))
    state[i] = (v == 1) and 1 or 0
  end
  ApplyLayout(false)
end

function Toggle(i)
  state[i] = (state[i] == 1) and 0 or 1
  SKIN:Bang('!WriteKeyValue', 'Variables', 'Open' .. i, tostring(state[i]))
  SKIN:Bang('!SetVariable', 'Open' .. i, tostring(state[i]))
  ApplyLayout(true)
end

function ApplyLayout(redraw)
  local y = topY
  for i = 1, #counts do
    local isOpen = (state[i] == 1)
    SKIN:Bang('!SetOption', 'Hdr' .. i .. 'Bg', 'Y', tostring(y))
    SKIN:Bang('!SetOption', 'Hdr' .. i .. 'Arrow', 'Y', tostring(y + 17))
    SKIN:Bang('!SetOption', 'Hdr' .. i .. 'Arrow', 'Text', isOpen and '#ChevronOpen#' or '#ChevronClosed#')
    SKIN:Bang('!SetOption', 'Hdr' .. i .. 'Arrow', 'FontColor', isOpen and '#Accent#' or '#AccentSoft#')
    SKIN:Bang('!SetOption', 'Hdr' .. i .. 'Title', 'Y', tostring(y + 17))
    SKIN:Bang('!SetOption', 'Hdr' .. i .. 'CountBg', 'Y', tostring(y + 8))
    SKIN:Bang('!SetOption', 'Hdr' .. i .. 'Count', 'Y', tostring(y + 17))

    y = y + headerH + 8
    local n = counts[i]
    if isOpen then
      local rows = math.ceil(n / cols)
      for j = 1, n do
        local r = math.floor((j - 1) / cols)
        local c = (j - 1) % cols
        local tx = padX + c * (tileW + colGap)
        local ty = y + r * (tileH + rowGap)
        local p = 'T' .. i .. 'I' .. j
        SKIN:Bang('!SetOption', p .. 'Bg', 'X', tostring(tx))
        SKIN:Bang('!SetOption', p .. 'Bg', 'Y', tostring(ty))
        SKIN:Bang('!SetOption', p .. 'Ico', 'X', tostring(tx + 24))
        SKIN:Bang('!SetOption', p .. 'Ico', 'Y', tostring(ty + 10))
        SKIN:Bang('!SetOption', p .. 'Txt', 'X', tostring(tx + 43))
        SKIN:Bang('!SetOption', p .. 'Txt', 'Y', tostring(ty + 60))
        SKIN:Bang('!ShowMeter', p .. 'Bg')
        SKIN:Bang('!ShowMeter', p .. 'Ico')
        SKIN:Bang('!ShowMeter', p .. 'Txt')
      end
      y = y + rows * tileH + (rows - 1) * rowGap + 2
    else
      for j = 1, n do
        local p = 'T' .. i .. 'I' .. j
        SKIN:Bang('!HideMeter', p .. 'Bg')
        SKIN:Bang('!HideMeter', p .. 'Ico')
        SKIN:Bang('!HideMeter', p .. 'Txt')
      end
    end
    y = y + tabGap
  end

  local cardH = y + 4
  SKIN:Bang('!SetVariable', 'CardH', tostring(cardH))
  SKIN:Bang('!UpdateMeter', '*')
  if redraw then
    SKIN:Bang('!Redraw')
  end
end