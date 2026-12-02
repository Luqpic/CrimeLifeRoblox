"""Stand-in pictures for the casino jackpot reels (2026-12-02; developer: "instead of words, use icons and numbers";
picker "Flow prompts, stand-ins until then"). One SVG per symbol on a 64 x 64 box, rendered at 4x (256 px, transparent)
by headless Chrome. The 7 is not here: the reels draw it as a number. usage: python3 symbols.py -> <name>.html + .png"""
import subprocess, os
OUT = "#0B0E1C"
S = {
"BAR": f'''<path d="M16 28 L22 17 L42 17 L48 28 Z" fill="#FFE27A" stroke="{OUT}" stroke-width="4.5" stroke-linejoin="round"/>
<path d="M8 47 L16 28 L48 28 L56 47 Z" fill="#F0B429" stroke="{OUT}" stroke-width="4.5" stroke-linejoin="round"/>
<path d="M20 22 L28 22" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.85"/>
<path d="M17 41 L47 41" stroke="#B9860F" stroke-width="3" stroke-linecap="round"/>''',
"CHERRY": f'''<path d="M33 8 C30 20 22 28 19 36 M33 8 C37 20 43 28 45 36" fill="none" stroke="#2E8B2E" stroke-width="4.5" stroke-linecap="round"/>
<path d="M33 8 C40 6 46 9 48 14 C42 15 37 13 33 8 Z" fill="#4CB84C" stroke="{OUT}" stroke-width="3" stroke-linejoin="round"/>
<circle cx="19" cy="43" r="12" fill="#E8263A" stroke="{OUT}" stroke-width="4.5"/>
<circle cx="45" cy="43" r="12" fill="#E8263A" stroke="{OUT}" stroke-width="4.5"/>
<circle cx="15" cy="39" r="3.5" fill="#FFFFFF" opacity="0.75"/><circle cx="41" cy="39" r="3.5" fill="#FFFFFF" opacity="0.75"/>''',
"BELL": f'''<path d="M32 7 C19 7 17 21 17 31 C17 39 11 43 10 47 L54 47 C53 43 47 39 47 31 C47 21 45 7 32 7 Z" fill="#FFC83D" stroke="{OUT}" stroke-width="4.5" stroke-linejoin="round"/>
<circle cx="32" cy="53" r="5.5" fill="#FFC83D" stroke="{OUT}" stroke-width="4"/>
<path d="M24 16 C21 21 21 27 21 31" fill="none" stroke="#FFF1B8" stroke-width="3.5" stroke-linecap="round" opacity="0.85"/>''',
"LEMON": f'''<path d="M6 33 C6 22 18 15 32 15 C46 15 58 22 58 33 C58 44 46 50 32 50 C18 50 6 44 6 33 Z" fill="#FFE347" stroke="{OUT}" stroke-width="4.5"/>
<path d="M6 33 L2 33 M58 33 L62 33" stroke="{OUT}" stroke-width="4.5" stroke-linecap="round"/>
<path d="M18 26 C22 22 28 21 33 21" fill="none" stroke="#FFFFFF" stroke-width="3.5" stroke-linecap="round" opacity="0.8"/>''',
"STAR": f'''<path d="M32 5 L40 22 L59 24 L45 37 L49 56 L32 46 L15 56 L19 37 L5 24 L24 22 Z" fill="#FFC83D" stroke="{OUT}" stroke-width="4.5" stroke-linejoin="round"/>
<path d="M32 15 L36 25" stroke="#FFF1B8" stroke-width="3.5" stroke-linecap="round" opacity="0.85"/>''',
"GRAPE": f'''<path d="M32 4 L32 12" stroke="#2E8B2E" stroke-width="4.5" stroke-linecap="round"/>
<g fill="#8A4FD8" stroke="{OUT}" stroke-width="4">
<circle cx="22" cy="22" r="9"/><circle cx="42" cy="22" r="9"/><circle cx="32" cy="35" r="9"/>
<circle cx="22" cy="48" r="8"/><circle cx="42" cy="48" r="8"/></g>
<g fill="#FFFFFF" opacity="0.7"><circle cx="19" cy="19" r="2.5"/><circle cx="39" cy="19" r="2.5"/><circle cx="29" cy="32" r="2.5"/></g>''',
"DIAMOND": f'''<path d="M16 10 L48 10 L59 25 L32 57 L5 25 Z" fill="#5BD0F5" stroke="{OUT}" stroke-width="4.5" stroke-linejoin="round"/>
<path d="M5 25 L59 25 M23 10 L32 57 L41 10" fill="none" stroke="{OUT}" stroke-width="2.5" stroke-linejoin="round"/>
<path d="M16 10 L23 25 L32 10 L41 25 L48 10" fill="none" stroke="{OUT}" stroke-width="2.5" stroke-linejoin="round"/>
<path d="M12 22 L18 14" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" opacity="0.85"/>''',
}
CHROME = "/Applications/Google Chrome Dev.app/Contents/MacOS/Google Chrome Dev"
here = os.path.dirname(os.path.abspath(__file__))
for name, body in S.items():
    html = os.path.join(here, f"{name}.html")
    open(html, "w").write(f'<!doctype html><html><head><style>html,body{{margin:0;background:transparent}}</style></head><body>'
        f'<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 64 64">{body}</svg></body></html>')
    png = os.path.join(here, f"{name}.png")
    subprocess.run([CHROME, "--headless", "--disable-gpu", "--hide-scrollbars", f"--screenshot={png}",
        "--window-size=256,256", "--default-background-color=00000000", "file://" + html], check=True,
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print(name, os.path.getsize(png))
