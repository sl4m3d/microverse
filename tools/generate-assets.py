from pathlib import Path
import math
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets"


def svg(path: Path, width: int, height: int, body: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">'
        f'<rect width="{width}" height="{height}" fill="none"/>{body}</svg>',
        encoding="utf-8",
    )


def wav(path: Path, seconds: float, seed: int, kind: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    rate = 22050
    frames = int(seconds * rate)
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(rate)
        data = bytearray()
        for i in range(frames):
            t = i / rate
            envelope = min(1.0, i / (rate * 0.05), (frames - i) / (rate * 0.08))
            if kind == "music":
                value = 0.09 * (math.sin(2 * math.pi * 174 * t) + 0.5 * math.sin(2 * math.pi * 261 * t))
            elif kind == "water":
                noise = math.sin(2 * math.pi * (520 + 90 * math.sin(t * 1.7)) * t)
                value = 0.05 * noise
            elif kind == "placement":
                value = 0.16 * math.sin(2 * math.pi * (330 + seed * 8) * t) * math.exp(-3 * t)
            elif kind == "discovery":
                value = 0.13 * math.sin(2 * math.pi * (440 + seed * 24) * t) * math.exp(-2.2 * t)
            else:
                value = 0.10 * math.sin(2 * math.pi * (520 + seed * 20) * t) * math.exp(-5 * t)
            sample = int(max(-1, min(1, value * envelope)) * 32767)
            data.extend(struct.pack("<h", sample))
        out.writeframes(data)


logo = (
    '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
    '<stop stop-color="#70c9bb"/><stop offset="1" stop-color="#4f8c66"/></linearGradient></defs>'
    '<circle cx="256" cy="256" r="230" fill="#17364a"/>'
    '<path d="M256 58l171 99v198l-171 99-171-99V157z" fill="url(#g)"/>'
    '<path d="M256 91l137 79v158l-137 79-137-79V170z" fill="#8fd58a" stroke="#e9f4ca" stroke-width="10"/>'
    '<g fill="#fff9cf"><circle cx="256" cy="208" r="28"/><circle cx="210" cy="278" r="20"/><circle cx="302" cy="278" r="20"/></g>'
    '<path d="M256 236c-38 27-49 71-35 104h70c14-33 3-77-35-104z" fill="#d9f86a"/>'
)
svg(ASSETS / "branding" / "icon.svg", 512, 512, logo)

splash = (
    '<defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="#74b7c8"/><stop offset="1" stop-color="#d5ead8"/></linearGradient></defs>'
    '<rect width="2048" height="1536" fill="url(#sky)"/>'
    '<circle cx="1650" cy="300" r="150" fill="#fff7be" opacity=".85"/>'
    '<path d="M0 1120Q420 870 820 1120T2048 1090V1536H0z" fill="#4e9b69"/>'
    '<g fill="#6ebd72" stroke="#3e7852" stroke-width="8"><ellipse cx="1024" cy="1050" rx="620" rx2="620" ry="190"/></g>'
    '<ellipse cx="1024" cy="1050" rx="620" ry="190" fill="#8fc66f"/>'
    '<g fill="#dff0a5"><circle cx="820" cy="980" r="18"/><circle cx="1260" cy="1010" r="18"/><circle cx="1110" cy="900" r="18"/></g>'
    '<circle cx="1024" cy="760" r="55" fill="#dff66b"/><circle cx="930" cy="770" r="38" fill="#65d5c4"/><circle cx="1120" cy="770" r="38" fill="#f4ef75"/>'
)
svg(ASSETS / "branding" / "loading.svg", 2048, 1536, splash)

menu = (
    '<defs><linearGradient id="b" x2="0" y2="1"><stop stop-color="#65a7bc"/><stop offset=".65" stop-color="#b9d7c2"/><stop offset="1" stop-color="#557f54"/></linearGradient></defs>'
    '<rect width="2048" height="1536" fill="url(#b)"/>'
    '<path d="M0 1180Q470 920 920 1160T2048 1120V1536H0z" fill="#6b9d62"/>'
    '<ellipse cx="1024" cy="1050" rx="770" ry="270" fill="#86b875"/>'
    '<g fill="#4e854f"><circle cx="360" cy="950" r="110"/><circle cx="1600" cy="920" r="130"/><circle cx="1300" cy="1120" r="90"/></g>'
)
svg(ASSETS / "branding" / "menu-background.svg", 2048, 1536, menu)

icon_names = {
    "nature": '<circle cx="32" cy="32" r="24" fill="#75ad56"/><path d="M32 16c-12 9-15 22-7 34h14c8-12 5-25-7-34z" fill="#d9efa0"/>',
    "buildings": '<rect x="10" y="20" width="44" height="34" rx="5" fill="#e6b86b"/><path d="M6 22L32 6l26 16z" fill="#b95d45"/>',
    "terrain": '<circle cx="32" cy="32" r="24" fill="#73b66c"/><path d="M8 37h48v15H8z" fill="#d2be79"/>',
    "save": '<rect x="9" y="8" width="46" height="48" rx="5" fill="#e6edf0"/><path d="M18 8h28v18H18z" fill="#65a7bc"/><rect x="22" y="38" width="20" height="18" fill="#fff"/>',
    "pause": '<rect x="10" y="8" width="16" height="48" rx="4" fill="#fff"/><rect x="38" y="8" width="16" height="48" rx="4" fill="#fff"/>',
    "settings": '<circle cx="32" cy="32" r="10" fill="#fff"/><path d="M28 5h8l3 10 8 4 10-3 4 7-7 7 1 9 9 6-4 8-11-2-7 6-1 11h-8l-3-10-8-4-10 3-4-7 7-7-1-9-9-6 4-8 11 2z" fill="#e8edf0"/>',
    "discoveries": '<path d="M32 5l7 18 19 1-15 12 5 19-16-10-16 10 5-19L6 24l19-1z" fill="#f1d96a"/>',
    "creature": '<circle cx="32" cy="32" r="24" fill="#dff66b"/><circle cx="24" cy="27" r="3" fill="#17364a"/><circle cx="40" cy="27" r="3" fill="#17364a"/><path d="M24 39q8 8 16 0" fill="none" stroke="#17364a" stroke-width="4"/>',
}
for name, body in icon_names.items():
    svg(ASSETS / "icons" / f"{name}.svg", 64, 64, body)

for name, kind, seconds, seed in (
    ("ambient", "music", 12.0, 1),
    ("water", "water", 8.0, 2),
    ("placement", "placement", 1.0, 3),
    ("discovery", "discovery", 2.0, 5),
    ("ui", "ui", 0.35, 4),
):
    wav(ASSETS / "audio" / f"{name}.wav", seconds, seed, kind)
