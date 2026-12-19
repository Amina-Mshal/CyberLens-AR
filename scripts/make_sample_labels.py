"""Generates printable SAMPLE router/switch labels (fictional vendors + one real-brand test label).
Usage: python scripts/make_sample_labels.py   (needs Pillow)"""
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "mobile_app" / "assets" / "sample_labels"
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

LABELS = {
    "label_acmenet_ax3000": ("AcmeNet", ["Wi-Fi 6 Router", "Model: AX-3000", "HW Ver: 1.2", "FW: 1.3.0", "S/N: ACX30001234567", "MAC: 00:1A:2B:3C:4D:5E", "Input: DC 12V 1.5A"]),
    "label_contoso_cs2408": ("Contoso Networks", ["24-Port Managed Switch", "Model No.: CS-2408", "Hardware Version: 2.0", "Firmware Version: 3.0.5", "Serial No: CT2408998877", "Input: 100-240V~ 50/60Hz"]),
    "label_globex_gx100": ("Globex", ["Broadband Gateway", "Model: GX-100", "Rev: 1.0", "S/N: GX100554433A", "MAC: A4:11:22:33:44:55", "Input: DC 9V 1A"]),
    "label_tplink_archer_c7_TESTLABEL": ("TP-Link", ["AC1750 Wireless Dual Band Router", "Model: Archer C7", "Ver: 5.0", "S/N: 22A3456789012", "MAC: 50:C7:BF:00:00:00", "Input: 12V 1.5A"]),
}


def make(name, brand, lines, noisy=False):
    W, H = 760, 420
    img = Image.new("RGB", (W, H), (236, 236, 232))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((10, 10, W - 10, H - 10), 18, outline=(40, 40, 40), width=4)
    d.text((34, 26), brand, font=ImageFont.truetype(BOLD, 44), fill=(10, 30, 90))
    y = 100
    for l in lines:
        d.text((36, y), l, font=ImageFont.truetype(FONT, 28), fill=(20, 20, 20))
        y += 42
    x = 520
    random.seed(name)
    for _ in range(46):
        w = random.choice((2, 3, 5)); d.rectangle((x, 300, x + w, 380), fill=(0, 0, 0)); x += w + random.choice((2, 3))
    d.text((W - 190, 24), "SAMPLE / TEST LABEL", font=ImageFont.truetype(FONT, 16), fill=(160, 0, 0))
    if noisy:
        img = img.rotate(3, expand=True, fillcolor=(120, 120, 120)).filter(ImageFilter.GaussianBlur(1.2))
    return img


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for n, (b, l) in LABELS.items():
        make(n, b, l).save(OUT / f"{n}.png")
    make("noisy", "AcmeNet", LABELS["label_acmenet_ax3000"][1], noisy=True).save(OUT / "label_acmenet_ax3000_noisy.png")
    print("written to", OUT)
