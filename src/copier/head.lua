-- @description Copier
-- @author Byungkyu Lee
-- @version 2.1
-- @changelog Size and lettering follow the Munder Difflin card
-- @about Turns audio into MIDI notes on a new track.
--   Modes: ALL (every spectral peak), CHORDS (harmonic grouping), MELODY (YIN),
--   BASS (lowest fundamental), HITS (spectral-flux onsets -> note 36 triggers).
--   Drag a value up/down (Shift = fine), wheel nudges, double-click to type. Enter = copy.

local r = reaper
local SEC, TOOL = "BK_Copier", "Copier"
local W, H = 300, 428
local P   = { sens = 5, minnote = 60, mode = 1 }
local LIM = { sens = {1, 10}, minnote = {10, 2000} }
local Q   = { sens = 2, minnote = 0 }
local QF  = { sens = 3, minnote = 0 }
local NAMES = { sens = "Sensitivity (1-10)", minnote = "Min note (ms)" }
local MODES = {
  { key = "ALL",    info = "every peak it hears, overtones too" },
  { key = "CHORDS", info = "fundamentals only, several at once" },
  { key = "MELODY", info = "one clean note at a time" },
  { key = "BASS",   info = "the lowest fundamental only" },
  { key = "HITS",   info = "note 36 (kick) on every hit" },
}
local HELP = {
  "ATTACHMENT 1 OF 1",
  "Re: How to use the Copier",
  "",
  "Select audio item(s). Press COPY.",
  "MIDI lands on a new track below.",
  "",
  "MODE (click to choose):",
  "  ALL ..... everything, overtones too",
  "  CHORDS .. root notes, chords OK",
  "  MELODY .. one note at a time",
  "  BASS .... lowest note only",
  "  HITS .... note 36 on every hit",
  "",
  "SENSITIVITY  how much it hears",
  "MIN NOTE ... shorter = ignored",
  "             (HITS: min gap)",
  "",
  "ENTER copies. ESC goes home.",
  "Please do not unplug anything.",
}
local FONT_UP = 1     -- +1 pt on every text size
local UI_SCALE = tonumber(reaper.GetExtState("BK_Office", "ui_scale")) or 1.265  -- set on the Munder Difflin card
local TOOL_FRAME, TOOL_INFO, TOOL_ACTION, TOOL_POST
