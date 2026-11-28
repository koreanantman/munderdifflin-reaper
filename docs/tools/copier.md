# Copier

Audio to MIDI. Result: a MIDI item on a new track `<track>_COPY NN` below the source track,
take named `<name>_copy_<mode>`. Source: `src/copier/`. ExtState: `BK_Copier`.

## Controls
- MODE (click = menu, wheel = cycle): ALL, CHORDS, MELODY, BASS, HITS.
- SENSITIVITY 1-10 (default 5). MIN NOTE 10-2000 ms (default 60); in HITS it is the minimum gap.
- Max 180 s analysed per item. Velocity follows loudness.

## Modes
| Mode | How | Notes |
|---|---|---|
| ALL | FFT peaks per frame (11025 Hz, 2048 window zero-padded to 4096, hop 256), tracked over time | every partial, overtones included; sensitivity widens range (15-45 dB under frame max) and voices (3-12) |
| CHORDS | harmonic grouping of the frame's peaks (salience over 6 harmonics, greedy pick, harmonics removed) | fundamentals only; voices 1-6 by sensitivity |
| BASS | CHORDS picks, keep the lowest | one note at a time |
| MELODY | YIN (16 kHz, window 512, 40-2000 Hz), 5-frame median, hysteresis 0.6 st / 3 frames | monophonic only; chords give wrong notes |
| HITS | spectral flux onsets (window 1024, hop 128), local-average threshold | note 36 on each hit, timing within about 10 ms in tests |

Tests: `tests/copier_modes.lua` (synthetic E2, C-E-G chord, G6, A4; drum hits).
Original user feedback that drove the rewrite: v1 (YIN + octave knob) gave empty or very sparse
MIDI. Empty MIDI was the accessor start-time bug (see architecture.md).
