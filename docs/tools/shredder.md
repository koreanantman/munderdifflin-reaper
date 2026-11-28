# Shredder

Grinds selected audio items into random fragments for quick raw material ("gacha" for sounds).
Source: `src/shredder.lua` (standalone; has its own copy of the memo UI). ExtState: `BK_Shredder`.

## Controls
| Param | Default | Range | Notes |
|---|---|---|---|
| COUNT | 24 | 1-512 | fragments to make |
| MIN / MAX | 60 / 450 ms | 5-10000 / 5-20000 | fragment length (source time); MIN pushes MAX and vice versa |
| GAP | 120 ms | 0-5000 | spacing on the new track |
| REVERSE | 25 % | 0-100 | chance a fragment is reversed |
| STRENGTH | 4.0 | 1-10, 3 decimals typed | depth of all randomisation, curve `(s/10)^1.3` |
| PITCH / SPEED / GAIN / PAN | on/on/on/off | toggles | which parameters move |

SHRED (stamp) or Enter = new track. Shift+click / Shift+Enter = re-roll (deletes the last
SHRED track unless the sources live on it).

## What happens per fragment
1. Source item picked weighted by length (several selected items = pool).
2. Start position: up to 12 tries to avoid silence (peak < 0.004 = about -48 dBFS, read at a
   low sample rate through a take accessor).
3. New item on a track inserted below the first source track, named `<track>_SHRED NN`;
   take named `<source>_shrNN` (`_rev` when reversed).
4. Reverse first (action 41051 on that item alone), then:
5. SPEED: stretch markers, 2-6 segments, random rate per segment + random slopes; preserve pitch
   off so it behaves like varispeed.
6. PITCH: static `D_PITCH` (up to ±12 st at full strength) + take pitch envelope (±3 st).
7. Peak of the finished fragment is measured at full rate; gain envelope (or a static trim when
   GAIN is off) keeps it under **-0.3 dBFS** (`CEIL_DB`).
8. GAIN / PAN / PITCH envelopes: 2-8 points, shape "slow start/end", values cluster around a
   random centre. Envelopes are created with actions 40693 / 40694 / 41612 on the selected new items.
9. 6 ms fades in/out.

## Known limits / unverified
- Whether take accessors include pitch-shift/stretch processing when measuring peaks: unverified,
  so heavy settings could in theory overshoot the ceiling slightly.
- Stretch markers on reversed takes: logic reads back the first marker's srcpos so it works in
  either timebase; not confirmed in REAPER.
