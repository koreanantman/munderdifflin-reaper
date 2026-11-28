# Munder Difflin (business card)

`src/munderdifflin.lua`. A business card on a desk. Three faces, switched with a horizontal
flip (card rendered into an offscreen buffer and squashed with `gfx.blit`).

- Front: MUNDER DIFFLIN / office tools for REAPER, **Byungkyu Lee**, *Assistant to the Regional
  Manager*, tool list, "Built with Claude." / *I mostly said "make it bigger."*,
  links "Orientation >" (also click the logo) and "turn over >".
- Orientation (English only): welcome-packet text, one line per tool, sign-off
  "Complaints go to HR. HR is one guy. He sits in the annex."
- Back (Settings): Size (-/+ 5%, 90-160%, the card resizes immediately, tools on next open),
  Lettering (Typewriter / Clean), Custom dials (Clear 5-9), Windows (Reset positions).
- Opened by Reception's 0 or run directly.
- Sized in larger layout units (W 560) with `BASE = 0.8`: after a screenshot showed the first
  version was far too small.
