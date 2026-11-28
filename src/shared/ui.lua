---------------------------------------------------------------- ui (memo)
local OS = r.GetOS()
local FONT = (reaper.GetExtState("BK_Office", "lettering") == "clean")
  and (OS:match("Win") and "Consolas" or ((OS:match("OSX") or OS:match("mac")) and "Menlo" or "DejaVu Sans Mono"))
  or ((OS:match("Win") or OS:match("OSX") or OS:match("mac")) and "Courier New" or "Liberation Mono")
local S = 1
local PAPER = {0.965, 0.953, 0.918}
local INK   = {0.13, 0.13, 0.15}
local NAVY  = {0.13, 0.22, 0.46}
local RED   = {0.76, 0.14, 0.12}
local DIM   = {0.50, 0.49, 0.46}
local LINE  = {0.78, 0.77, 0.72}
local NOTE  = {0.99, 0.93, 0.58}
-- After Hours (dark) theme: shared by every tool through ExtState BK_Office/after_hours
local THEMEX = {
  knob = { INK[1], INK[2], INK[3] }, kdot = { PAPER[1], PAPER[2], PAPER[3] },
  noteInk = {0.13, 0.13, 0.15}, noteRed = {0.76, 0.14, 0.12},
  night = {
    PAPER = {0.105, 0.115, 0.150}, INK = {0.90, 0.88, 0.82}, NAVY = {0.58, 0.70, 0.98},
    RED = {0.96, 0.42, 0.36}, DIM = {0.56, 0.58, 0.64}, LINE = {0.27, 0.29, 0.35},
    KNOB = {0.21, 0.22, 0.28}, KDOT = {0.90, 0.88, 0.82},
  },
  day = {}, dark = nil, t = 0,
}
THEMEX.live = { PAPER = PAPER, INK = INK, NAVY = NAVY, RED = RED, DIM = DIM, LINE = LINE,
                KNOB = THEMEX.knob, KDOT = THEMEX.kdot }
for k, t in pairs(THEMEX.live) do THEMEX.day[k] = { t[1], t[2], t[3] } end
local function applyTheme(force)
  local now = reaper.time_precise()
  if not force and now - THEMEX.t < 0.5 then return end
  THEMEX.t = now
  local d = false   -- After Hours retired
  if d == THEMEX.dark then return end
  THEMEX.dark = d
  local src = d and THEMEX.night or THEMEX.day
  for k, t in pairs(THEMEX.live) do local v = src[k]; t[1], t[2], t[3] = v[1], v[2], v[3] end
  if TOOL_THEME then TOOL_THEME(d) end
end

local function sc(v) return math.floor(v * S + 0.5) end
local function col(c, a) gfx.set(c[1], c[2], c[3], a or 1) end
local function font(sz, bold) gfx.setfont(1, FONT, sc(sz + (FONT_UP or 0)), bold and string.byte("b") or 0) end
local function frameBorder(ink, line)
  local t = math.max(2, math.floor(2 * S + 0.5))
  col(ink)
  gfx.rect(0, 0, gfx.w, t, 1); gfx.rect(0, gfx.h - t, gfx.w, t, 1)
  gfx.rect(0, 0, t, gfx.h, 1); gfx.rect(gfx.w - t, 0, t, gfx.h, 1)
  local i = math.floor(6 * S + 0.5)
  col(line); gfx.rect(i, i, gfx.w - 2 * i, gfx.h - 2 * i, 0)
end

local function hline(x, y, w, t, c) col(c); gfx.rect(sc(x), sc(y), sc(w), math.max(1, sc(t or 1)), 1) end

local function text(s, x, y, sz, c, align, track, bold)
  font(sz, bold); col(c)
  track = sc(track or 0)
  local w = 0
  if track == 0 then w = gfx.measurestr(s)
  else for ch in s:gmatch(".") do w = w + gfx.measurestr(ch) + track end; w = w - track end
  local px = sc(x)
  if align == "r" then px = px - w elseif align == "c" then px = px - w / 2 end
  gfx.y = sc(y)
  if track == 0 then gfx.x = px; gfx.drawstr(s)
  else for ch in s:gmatch(".") do gfx.x = px; gfx.drawstr(ch); px = px + gfx.measurestr(ch) + track end end
  return w / S
end

local M = { x = 0, y = 0, down = false, prev = false }
local active, dragY0, dragV0
local lastKey, lastT = nil, 0
local editReq, doAction = nil, nil
local info, infoT = "", 0
local helpOpen = false

local STAFF = {
  "Michael Scott", "Dwight Schrute", "Jim Halpert", "Pam Beesly", "Ryan Howard",
  "Andy Bernard", "Angela Martin", "Kevin Malone", "Oscar Martinez", "Stanley Hudson",
  "Phyllis Vance", "Meredith Palmer", "Creed Bratton", "Kelly Kapoor", "Toby Flenderson",
  "Darryl Philbin", "Erin Hannon",
}
local sender = ""
local function newSender()
  local prev = sender
  repeat sender = STAFF[math.random(#STAFF)] until sender ~= prev
end

local function interact(key, x, y, w, h)
  if helpOpen and key ~= "help" then return false, false end
  local hov = M.x >= sc(x) and M.x < sc(x + w) and M.y >= sc(y) and M.y < sc(y + h)
  if hov and M.pressed then
    local now = r.time_precise()
    if lastKey == key and now - lastT < 0.32 then editReq, lastKey = key, nil
    else lastKey, lastT = key, now end
    active, dragY0, dragV0 = key, M.y, P[key]
  end
  return hov, active == key
end

-- LABEL: ............ value unit
local function row(key, label, unit, y, step, wstep, fmt)
  local x, w = 24, W - 48
  local hov, act = interact(key, x, y, w, 24)
  if act and M.down and M.y ~= dragY0 then
    setP(key, dragV0 + (dragY0 - M.y) / S * step * (M.shift and 0.2 or 1))
  end
  if hov and M.wheel ~= 0 then setP(key, P[key] + (M.wheel > 0 and 1 or -1) * wstep) end
  local lw = text(label .. ":", x, y + 5, 12, INK, nil, 1, true)
  local vs = (fmt and fmt(P[key]) or fmtN(P[key])) .. (unit and (" " .. unit) or "")
  local vw = text(vs, x + w, y + 4, 14, (hov or act) and RED or NAVY, "r")
  col(LINE)
  for dx = x + lw + 8, x + w - vw - 8, 5 do gfx.rect(sc(dx), sc(y + 15), math.max(1, sc(1)), math.max(1, sc(1)), 1) end
  hline(x, y + 23, w, 1, LINE)
end

-- o = { drag, fine, wheel, wheelFine, loL, hiL, fmt }
local function knob(key, cx, cy, R, o)
  local hov, act = interact(key, cx - R - 14, cy - R - 14, (R + 14) * 2, (R + 14) * 2)
  if act and M.down and M.y ~= dragY0 then
    setP(key, dragV0 + (dragY0 - M.y) / S * (M.shift and o.fine or o.drag), M.shift)
  end
  if hov and M.wheel ~= 0 then
    setP(key, P[key] + (M.wheel > 0 and 1 or -1) * (M.shift and o.wheelFine or o.wheel))
  end
  local lo, hi = LIM[key][1], LIM[key][2]
  local t = (P[key] - lo) / (hi - lo)
  local a0, a1 = math.rad(-135), math.rad(135)
  local a = a0 + t * (a1 - a0)
  local X, Y, RR = sc(cx), sc(cy), sc(R)
  for i = 0, 9 do
    local ta = a0 + i / 9 * (a1 - a0)
    local r1, r2 = RR + sc(7), RR + sc((i == 0 or i == 9) and 14 or 11)
    col(i / 9 <= t + 1e-6 and NAVY or LINE)
    gfx.line(X + math.sin(ta) * r1, Y - math.cos(ta) * r1, X + math.sin(ta) * r2, Y - math.cos(ta) * r2, 1)
  end
  col(LINE); gfx.arc(X, Y, RR + sc(3), a0, a1, 1)
  col(NAVY); for k = 0, sc(2), 0.5 do gfx.arc(X, Y, RR + sc(2) + k, a0, a, 1) end
  col(THEMEX.knob, (hov or act) and 0.85 or 1); gfx.circle(X, Y, RR - sc(3), 1, 1)
  local dr = (RR - sc(3)) * 0.7
  col(THEMEX.kdot); gfx.circle(X + math.sin(a) * dr, Y - math.cos(a) * dr, sc(3), 1, 1)
  text(o.loL, cx - R - 12, cy + R + 6, 10, DIM, "c")
  text(o.hiL, cx + R + 12, cy + R + 6, 10, DIM, "c")
  text(o.fmt(P[key]), cx, cy + R + 2, 16, act and RED or NAVY, "c", 0, true)
end

local function check(key, label, x, y, w)
  local hov = interact(key, x, y - 2, w or 64, 18)
  if hov and M.pressed then P[key] = not P[key] end
  text("[ ]", x, y, 12, INK)
  if P[key] then text("x", x + 7.5, y, 12, NAVY, nil, 0, true) end
  text(label, x + 24, y, 11, P[key] and INK or DIM, nil, 1)
end

local function stamp(label, x, y, w, h)
  local hov, act = interact("action", x, y, w, h)
  local pressed = act and M.down
  if pressed then col(RED); gfx.rect(sc(x), sc(y), sc(w), sc(h), 1) end
  local c = pressed and PAPER or RED
  local a = hov and 1 or 0.88
  col(c, a)
  for k = 0, 1 do gfx.rect(sc(x) + k, sc(y) + k, sc(w) - 2 * k, sc(h) - 2 * k, 0) end
  gfx.rect(sc(x + 4), sc(y + 4), sc(w - 8), sc(h - 8), 0)
  text(label, x + w / 2, y + h / 2 - 9, 16, c, "c", 7, true)
  if act and M.released and hov then doAction = M.shift and "shift" or "normal" end
end

local function attachment()
  local label = helpOpen and "ATTACHMENT (1) v" or "ATTACHMENT (1) >"
  font(10)
  local lw = gfx.measurestr(label) / S
  local hov = interact("help", W - 24 - lw, 86, lw, 16)
  if hov and M.pressed then helpOpen = not helpOpen; active = nil end
  text(label, W - 24, 89, 10, (hov or helpOpen) and RED or DIM, "r")
end

local function note()
  if not helpOpen then return end
  local x, y, w = 30, 118, W - 60
  local LH = 13 + (FONT_UP or 0)
  local h = #HELP * LH + 38
  col(INK, 0.12); gfx.rect(sc(x + 3), sc(y + 4), sc(w), sc(h), 1)
  col(NOTE); gfx.rect(sc(x), sc(y), sc(w), sc(h), 1)
  col(INK, 0.08); gfx.rect(sc(x), sc(y), sc(w), sc(18), 1)
  local ly = y + 28
  for i, ln in ipairs(HELP) do
    if ln ~= "" then text(ln, x + 14, ly, 11, i == 1 and THEMEX.noteRed or THEMEX.noteInk, nil, 0, i == 1) end
    ly = ly + LH
  end
  local hov = M.x >= sc(x) and M.x < sc(x + w) and M.y >= sc(y) and M.y < sc(y + h)
  if hov and M.pressed and active ~= "help" then helpOpen = false end
end

local function header()
  col(PAPER); gfx.rect(0, 0, gfx.w, gfx.h, 1)
  frameBorder(INK, LINE)
  text("INTEROFFICE MEMO", 24, 20, 13, INK, nil, 3, true)
  text(os.date("%m/%d/%y"), W - 24, 21, 11, DIM, "r")
  hline(24, 42, W - 48, 2, INK)
  if sender == "" then newSender() end
  text("FROM:", 24, 52, 11, DIM, nil, 1); text(sender, 78, 51, 12, INK)
  text("RE:", 24, 70, 11, DIM, nil, 1);   text(info, 78, 69, 12, INK)
  text("SUBJ:", 24, 88, 11, DIM, nil, 1); text(TOOL, 78, 87, 12, INK)
  attachment()
  hline(24, 108, W - 48, 1, INK); hline(24, 111, W - 48, 1, INK)
end

local function footer(y)
  local cc = (status ~= "" and r.time_precise() - statusT < 6) and status or "-"
  local cw = text("cc:", 24, y, 11, DIM)
  text(cc, 24 + math.max(26, cw + 6), y, 11, NAVY)
  hline(24, y + 20, W - 48, 1, LINE)
  text("Regional Manager: Michael Scott", W - 24, y + 26, 9, DIM, "r")
end

local function edit(k)
  local ok, s = r.GetUserInputs(TOOL, 1, NAMES[k] .. ",extrawidth=60", fmtN(P[k]))
  if ok then local v = tonumber(s); if v then setP(k, v, true) end end
  M.prev, active = false, nil
end

local function loop()
  local ch = gfx.getchar()
  if ch < 0 then return end
  if TOOL_KEY and TOOL_KEY(ch) then ch = 0 end
  if ch == 27 then
    if helpOpen then helpOpen = false else gfx.quit(); return end
  end
  if ch == 63 or ch == 26161 then helpOpen = not helpOpen end
  if ch == 13 then doAction = (gfx.mouse_cap & 8 == 8) and "shift" or "normal" end

  S = ((gfx.ext_retina and gfx.ext_retina > 0) and gfx.ext_retina or 1) * (UI_SCALE or 1)
  M.x, M.y = gfx.mouse_x, gfx.mouse_y
  M.down = gfx.mouse_cap & 1 == 1
  M.pressed = M.down and not M.prev
  M.released = (not M.down) and M.prev
  M.rdown = gfx.mouse_cap & 2 == 2
  M.rpressed = M.rdown and not M.rprev
  M.shift = gfx.mouse_cap & 8 == 8
  M.wheel = gfx.mouse_wheel; gfx.mouse_wheel = 0

  local now = r.time_precise()
  if now - infoT > 0.25 then infoT = now; info = TOOL_INFO() end

  applyTheme()
  header()
  TOOL_FRAME()
  note()

  if M.released then active = nil end
  M.prev, M.rprev = M.down, M.rdown
  gfx.update()

  if editReq then
    local k = editReq; editReq = nil
    if NAMES[k] then edit(k) end
  end
  if doAction then
    local mode = doAction; doAction = nil
    TOOL_ACTION(mode); save(); newSender()
  end
  if TOOL_POST then TOOL_POST() end
  r.defer(loop)
end

