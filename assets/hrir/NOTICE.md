# Head model for binaural audio

`sadie-ii-d2-7.1.wav` comes from the SADIE II database, subject D2 (KEMAR dummy head).

- **Copyright:** 2018, University of York (AudioLab, Department of Electronic Engineering)
- **License:** [Apache License 2.0](LICENSE)
- **Source:** [D2_48K_24bit_256tap_FIR_SOFA.sofa](https://sofacoustics.org/data/database/sadie/D2_48K_24bit_256tap_FIR_SOFA.sofa)
- **Paper:** [doi.org/10.3390/app8112029](https://doi.org/10.3390/app8112029)

## Changes

- Reduced to the seven speaker directions of a 7.1 layout, with a left and a right ear channel for each.
- Mirrored the left side to the right, and used the left ear for both ears of the centre speaker, so that both sides match.
- Added a neutral pair for the subwoofer channel.
- Rescaled and saved as a 48 kHz WAV file.

Channel pairs are in this order: FL, FR, FC, LFE, BL, BR, SL, SR.
