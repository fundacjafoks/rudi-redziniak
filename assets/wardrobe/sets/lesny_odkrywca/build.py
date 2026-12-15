#!/usr/bin/env python3
"""Buduje wariant stroju Leśny Odkrywca z istniejących warstw Rudiego.

Nie zmienia bazowych grafik ani produkcyjnego rigu. Tworzy osobny rig
lisek_rig_lesny_odkrywca.tscn oraz podgląd PNG do oceny przed wdrożeniem.
Wymaga: pillow, numpy, opencv-python-headless.
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
LAYER_ROOT = ROOT / "assets/characters/lisek/sprites/layers"
SOURCE = LAYER_ROOT / "_rozdzielone"
VARIANT = "lesny_odkrywca"
OUTPUT = LAYER_ROOT / f"_rozdzielone_{VARIANT}"
RIG_DIR = ROOT / "assets/characters/lisek/animations/rig"
CANVAS = (1024, 1024)

SHIRT_PARTS = {
    "torso_clothes", "left_upper_arm", "right_upper_arm",
    "left_forearm", "right_forearm",
}
PANTS_PARTS = {
    "left_upper_leg", "left_lower_leg",
    "right_upper_leg", "right_lower_leg",
}


def recolor(image: np.ndarray, kind: str) -> np.ndarray:
    rgba = image.copy()
    rgb = rgba[..., :3]
    alpha = rgba[..., 3]
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV_FULL).astype(np.float32)
    hue = hsv[..., 0] / 255.0 * 360.0
    sat = hsv[..., 1] / 255.0
    value = hsv[..., 2] / 255.0

    if kind == "shirt":
        mask = (hue >= 55) & (hue <= 125) & (sat >= 0.18) & (alpha > 0)
        target_hue = 128.0  # głęboka leśna zieleń
        target_sat = np.clip(sat * 0.85 + 0.08, 0.35, 0.82)
        target_value = np.clip(value * 0.88 + 0.04, 0.0, 1.0)
    else:
        mask = (hue >= 15) & (hue <= 65) & (sat >= 0.07) & (sat <= 0.62) & (value >= 0.25) & (alpha > 0)
        target_hue = 218.0  # grafit z chłodnym, granatowym tonem
        target_sat = np.clip(sat * 0.42 + 0.12, 0.16, 0.34)
        target_value = np.clip(value * 0.58, 0.12, 0.62)

    hsv[..., 0] = np.where(mask, target_hue / 360.0 * 255.0, hsv[..., 0])
    hsv[..., 1] = np.where(mask, target_sat * 255.0, hsv[..., 1])
    hsv[..., 2] = np.where(mask, target_value * 255.0, hsv[..., 2])
    rgba[..., :3] = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2RGB_FULL)
    return rgba


def remove_original_tie(rgba: np.ndarray) -> np.ndarray:
    rgb = rgba[..., :3].copy()
    alpha = rgba[..., 3]
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV_FULL).astype(np.float32)
    hue = hsv[..., 0] / 255.0 * 360.0
    sat = hsv[..., 1] / 255.0
    tie = ((hue > 185) & (hue < 250) & (sat > 0.30) & (alpha > 0)).astype(np.uint8)
    tie = cv2.morphologyEx(tie, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
    count, labels, stats, _ = cv2.connectedComponentsWithStats(tie, 8)
    if count < 2:
        return rgba
    largest = max(range(1, count), key=lambda idx: stats[idx, cv2.CC_STAT_AREA])
    tie = (labels == largest).astype(np.uint8)
    mask = cv2.dilate(tie, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11)))
    mask = (mask > 0) & (alpha > 0)
    if not np.any(mask):
        return rgba
    fill = rgb.copy()
    visible = (alpha > 0) & (~mask)
    if np.any(visible):
        fill[alpha == 0] = rgb[visible].mean(axis=0).astype(np.uint8)
    repaired = cv2.inpaint(
        cv2.cvtColor(fill, cv2.COLOR_RGB2BGR),
        mask.astype(np.uint8) * 255,
        9,
        cv2.INPAINT_TELEA,
    )
    rgb[mask] = cv2.cvtColor(repaired, cv2.COLOR_BGR2RGB)[mask]
    return np.dstack((rgb, alpha))


def main() -> None:
    meta_path = SOURCE / "pozycje_rozdzielone.json"
    if not meta_path.is_file():
        raise SystemExit(f"Brak warstw źródłowych: {meta_path}")
    metadata = json.loads(meta_path.read_text(encoding="utf-8"))
    OUTPUT.mkdir(parents=True, exist_ok=True)
    output_layers = {}

    for name, info in metadata["layers"].items():
        if name == "background":
            continue
        source_file = SOURCE / info["file"]
        if not source_file.is_file():
            raise SystemExit(f"Brak warstwy: {source_file}")
        rgba = np.array(Image.open(source_file).convert("RGBA"))
        if name == "torso_clothes":
            rgba = remove_original_tie(rgba)
        if name in SHIRT_PARTS:
            rgba = recolor(rgba, "shirt")
        elif name in PANTS_PARTS:
            rgba = recolor(rgba, "pants")
        output_name = f"{name}.png"
        Image.fromarray(rgba, "RGBA").save(OUTPUT / output_name)
        output_layers[name] = {**info, "file": output_name}

    out_meta = {"canvas": metadata.get("canvas", list(CANVAS)), "layers": output_layers}
    (OUTPUT / "pozycje_rozdzielone.json").write_text(
        json.dumps(out_meta, ensure_ascii=False, indent=2), encoding="utf-8"
    )

    # Złóż podgląd w tych samych współrzędnych co oryginalne warstwy.
    preview = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    for name, info in sorted(output_layers.items(), key=lambda pair: pair[1].get("z_order", 0)):
        layer = Image.open(OUTPUT / info["file"]).convert("RGBA")
        if layer.size == CANVAS:
            preview.alpha_composite(layer)
        else:
            canvas_layer = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
            canvas_layer.alpha_composite(layer, (int(info["x"]), int(info["y"])))
            preview.alpha_composite(canvas_layer)
    preview.save(ROOT / "build" / "wardrobe" / "lesny_odkrywca_preview.png")

    subprocess.run(
        [sys.executable, str(RIG_DIR / "generuj_scene.py"), str(ROOT / "assets/characters/lisek"), VARIANT],
        cwd=ROOT,
        check=True,
    )
    scene = RIG_DIR / f"lisek_rig_{VARIANT}.tscn"
    textures = RIG_DIR / f"tekstury_{VARIANT}"
    if not scene.is_file() or not textures.is_dir():
        raise SystemExit("Generator nie utworzył osobnej sceny rigu i tekstur.")
    print(f"WARDROBE_SET_OK: {scene.relative_to(ROOT)}")


if __name__ == "__main__":
    (ROOT / "build/wardrobe").mkdir(parents=True, exist_ok=True)
    main()
