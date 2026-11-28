# Stapler

Lines up the first transient of every selected item ("layers") and optionally staggers them.
Source: `src/stapler/`. ExtState: `BK_Stapler`.

- Control: OFFSET knob 0-100 ms (drag 1 ms, shift 0.01 ms, typed to 0.01). Button: **STAMP!**
- Items are sorted by track number, then position. The first one is the anchor and never moves
  ("It has seniority").
- Onset = first sample at or above 30% of the item's own peak (about -10 dB), searched in the
  first 10 s at the source sample rate, all channels.
- Layer i is moved to `anchor + (i-1) * offset - onset_i`.
- Slow attacks are detected a bit late (threshold is relative to peak). Possible future option:
  a sensitivity or "use item start" toggle.
