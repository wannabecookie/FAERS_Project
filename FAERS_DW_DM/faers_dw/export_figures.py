# export_figures.py - saves every chart of the executed notebooks as PNG files in mining/output/figures/
# File names: <notebook>_<nn>_<section>.png, e.g. h2_05_b1-1-loss-curve.png
# run_pipeline.py calls this after the notebooks; after a manual run use:  python export_figures.py
import base64
import json
import re

import config

NOTEBOOKS = ["h1_signal.ipynb", "h2_serious.ipynb"]


def slug(text):
    # "### B1.1 Loss curve 📉" -> "b1-1-loss-curve"
    text = re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")
    return text[:50].rstrip("-") or "figure"


def main():
    out_dir = config.PROJECT_DIR / "mining" / "output" / "figures"
    out_dir.mkdir(parents=True, exist_ok=True)
    for old in out_dir.glob("h[12]_*.png"):     # start clean, so renamed charts leave no stale files
        old.unlink()
    total = 0
    for nb_name in NOTEBOOKS:
        nb = json.loads((config.PROJECT_DIR / "mining" / nb_name).read_text(encoding="utf-8"))
        prefix = nb_name.split("_")[0]          # h1 or h2
        heading, count = "", 0
        for cell in nb["cells"]:
            if cell["cell_type"] == "markdown":
                # remember the latest heading (the one closest to the chart), to name the charts below it
                for line in "".join(cell["source"]).splitlines():
                    if line.startswith("#"):
                        heading = line.lstrip("#").strip()
                continue
            for output in cell.get("outputs", []):
                png = output.get("data", {}).get("image/png")
                if png:
                    count += 1
                    path = out_dir / f"{prefix}_{count:02d}_{slug(heading)}.png"
                    path.write_bytes(base64.b64decode(png))
                    print("saved", path.relative_to(config.PROJECT_DIR))
        if count == 0:
            print(f"{nb_name}: no charts found (run the notebook and save it first)")
        total += count
    print(f"{total} charts saved to {out_dir.relative_to(config.PROJECT_DIR)}")


if __name__ == "__main__":
    main()
