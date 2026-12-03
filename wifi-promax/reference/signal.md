# Reading 4G/LTE signal numbers

| Metric | Excellent | Good | Fair | Poor | What it means |
|---|---|---|---|---|---|
| **RSRP** (dBm) | > −80 | −80 to −90 | −90 to −100 | < −100 | How loud the tower is. Fix: placement, external antenna |
| **SINR** (dB) | > 20 | 13 to 20 | 0 to 13 | < 0 | Signal vs. noise/interference. **Best predictor of speed.** Fix: band lock, different cell, placement/direction |
| **RSRQ** (dB) | > −10 | −10 to −15 | −15 to −20 | < −20 | Quality incl. cell load |
| **RSSI** (dBm) | | | | | Total received power incl. noise — mostly ignore |

## Patterns
- **Strong RSRP + bad SINR** → you're between two cells/sectors (often same tower, adjacent PCIs like 286/287) or a busy band. Band test usually gives 2–5× gains.
- **Weak RSRP + OK SINR** → too far/obstructed. Move router higher/near a window facing the tower; external antenna.
- **Good SINR + slow only at evenings** → tower congestion. Band lock to a less-loaded band, or schedule big downloads off-peak (monitor's hour-of-day chart shows this).
- **SINR swings a lot** between samples → take ≥6 samples per band; decide on averages, retest winners.

## Band test decision rule
Lock a band only if it beats the original by **>30% download in ≥2 runs** and its average SINR is higher. Otherwise restore the original mask.
