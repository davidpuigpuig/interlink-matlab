"""Build validation_pairs.csv and visibility_tles.csv: predict from one TLE, compare with a later TLE of the same satellite.

Usage: python build_validation_pairs.py <folder with the unzipped CelesTrak archive files>
Archive: https://celestrak.org/NORAD/archives/ (needs: pip install sgp4 numpy)

The reference position is the later TLE evaluated at its own epoch with the standard
SGP4/SDP4 library, in the TEME frame. The library prediction from the first TLE is stored too.
"""
import csv
import math
import sys
from pathlib import Path

from sgp4.api import Satrec

SATELLITES = [("TRMM", "trmm.txt"), ("ISS (Zarya)", "zarya.txt"), ("Terra", "terra.txt"),
              ("LAGEOS 1", "lageos-1.txt"), ("GPS IIA-20", "gps2a-20.txt"), ("GOES 12", "goes-12.txt")]
VISIBILITY_PAIR = ("TRMM", "Terra")  # their 2004 TLEs go to visibility_tles.csv
HORIZONS_H = [6, 12, 24, 48, 72, 120, 168]
STARTS = 120          # start TLEs per satellite, spread over 2004
TOLERANCE = 0.25      # accepted relative distance to the nominal horizon


def load(path):
    lines = path.read_text().splitlines()
    sets = {}
    for l1, l2 in zip(lines, lines[1:]):
        if l1.startswith("1 ") and l2.startswith("2 ") and l1[18:20] == "04":
            sat = Satrec.twoline2rv(l1, l2)
            sets[round(sat.jdsatepoch + sat.jdsatepochF, 6)] = sat
    return [sets[k] for k in sorted(sets)]


def minutes(a, b):
    return ((b.jdsatepoch - a.jdsatepoch) + (b.jdsatepochF - a.jdsatepochF)) * 1440


def position(sat, tsince):
    error, r, v = sat.sgp4_tsince(tsince)
    if error:
        raise ValueError(f"SGP4 error {error} for {sat.satnum}")
    return r, v


def main(folder):
    out = csv.writer(open(Path(__file__).with_name("validation_pairs.csv"), "w", newline=""), lineterminator="\n")
    out.writerow("sat horizon_h tsince_min epoch_jd i raan e omega M n_rad_s bstar "
                 "ref_x ref_y ref_z ref_vx ref_vy ref_vz lib_x lib_y lib_z".split())
    vis = csv.writer(open(Path(__file__).with_name("visibility_tles.csv"), "w", newline=""), lineterminator="\n")
    vis.writerow("sat epoch_jd i raan e omega M n_rad_s bstar".split())
    for number, (name, file) in enumerate(SATELLITES, 1):
        tles = load(Path(folder) / file)
        count = 0
        for start in tles[:: max(1, len(tles) // STARTS)]:
            for h in HORIZONS_H:
                later = min(tles, key=lambda t: abs(minutes(start, t) - h * 60))
                dt = minutes(start, later)
                if abs(dt - h * 60) > TOLERANCE * h * 60:
                    continue
                r, v = position(later, 0.0)
                p, _ = position(start, dt)
                out.writerow([number, h, f"{dt:.6f}", f"{start.jdsatepoch + start.jdsatepochF:.8f}",
                              *(repr(x) for x in (start.inclo, start.nodeo, start.ecco, start.argpo, start.mo,
                                                  start.no_kozai / 60, start.bstar)),
                              *(f"{x:.6f}" for x in r), *(f"{x:.9f}" for x in v), *(f"{x:.6f}" for x in p)])
                count += 1
        if name in VISIBILITY_PAIR:
            for t in tles:
                vis.writerow([number, f"{t.jdsatepoch + t.jdsatepochF:.8f}",
                              *(repr(x) for x in (t.inclo, t.nodeo, t.ecco, t.argpo, t.mo, t.no_kozai / 60, t.bstar))])
        print(name, "TLEs in 2004:", len(tles), "pairs:", count,
              "period [min]: %.1f" % (2 * math.pi / tles[0].no_kozai))


if __name__ == "__main__":
    main(sys.argv[1])
