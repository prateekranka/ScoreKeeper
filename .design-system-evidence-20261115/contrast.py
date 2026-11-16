import json
import sys
import re
from pathlib import Path
from itertools import combinations

ROOT = Path(__file__).parent
sys.path.insert(0, str(ROOT / 'vendor'))
from coloraide import Color
from palette_search_lib import MATRICES, sim

def srgb(h):
    return [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]

def luminance(c):
    v = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c]
    return sum(x*y for x, y in zip(v, (.2126, .7152, .0722)))

def ratio(a, b):
    low, high = sorted((luminance(a), luminance(b)))
    return (high + .05) / (low + .05)

snapshot = json.loads((ROOT / 'canvas-tokens.json').read_text())
tokens = {token['name']: token for token in snapshot['tokens']}
data = {theme: [((tokens[f'--pc-seat-{i}'].get('themes', {}).get('dark') if theme == 'dark' else None) or tokens[f'--pc-seat-{i}']['value']).lstrip('#') for i in range(1, 16)] for theme in ('light', 'dark')}
assert data == json.loads((ROOT / 'palette.json').read_text())
assert tokens['--pc-band-mix']['value'] == '35%'
assert tokens['--pc-band-mix']['themes']['dark'] == '35%'
known = Color('lab', [50, 2.6772, -79.7751]).delta_e(Color('lab', [50, 0, -82.7485]), method='2000', space='lab')
assert abs(known - 2.0425) < .0001, known
failed = False
for theme in ('light', 'dark'):
    paper = srgb((tokens['--pc-paper'].get('themes', {}).get(theme) or tokens['--pc-paper']['value']).lstrip('#'))
    ink = srgb((tokens['--pc-ink'].get('themes', {}).get(theme) or tokens['--pc-ink']['value']).lstrip('#'))
    print('\n' + theme + ': 35% seat colour on paper; both primary and secondary band text use full ink')
    for i, value in enumerate(data[theme], 1):
        color = srgb(value)
        band = [0.35 * a + 0.65 * b for a, b in zip(color, paper)]
        text = ratio(ink, band)
        graphic = ratio(color, paper)
        ok = text >= 7
        failed |= not ok
        print(f'{i:2} #{value} ink={text:.3f}:1 secondary={text:.3f}:1 graphic={graphic:.3f}:1 {"PASS" if ok else "FAIL"} {"edge required" if graphic < 3 else ""}')
    for name, matrix in MATRICES.items():
        colors = [sim(value, matrix) for value in data[theme]]
        value, a, b = min((colors[a].delta_e(colors[b], method='2000'), a+1, b+1) for a,b in combinations(range(15), 2))
        print(f'{name} minimum ΔE2000={value:.3f} seats={a},{b}')
for theme in ('light', 'dark'):
    def value(name):
        token = tokens[name]
        return srgb((token.get('themes', {}).get(theme) or token['value']).lstrip('#'))
    print('\n' + theme + ': common semantic text pairs')
    pairs = [(text, surface) for text in ('--pc-ink', '--pc-ink-muted', '--pc-blue-text', '--pc-stamp-text') for surface in ('--pc-paper', '--pc-paper-card', '--pc-paper-sunken', '--pc-paper-elevated')]
    pairs += [('--pc-on-yellow', '--pc-yellow'), ('--pc-on-primary', '--pc-blue'), ('--pc-on-primary', '--pc-red')]
    for text, surface in pairs:
        result = ratio(value(text), value(surface))
        ok = result >= 4.5
        failed |= not ok
        print(f'{text} on {surface}: {result:.3f}:1 {"PASS" if ok else "FAIL"}')
print('\nComponent CSS declarations with an explicit text and solid background token:')
seen = set()
for path in sorted((ROOT / 'component-snapshot').glob('*.json')):
    component = json.loads(path.read_text())
    css = component.get('css', '')
    for selector, declarations in re.findall(r'([^{}]+)\{([^{}]+)\}', css):
        foreground = re.search(r'(?:^|;)\s*color\s*:\s*var\((--pc-[\w-]+)\)', declarations)
        background = re.search(r'(?:^|;)\s*background(?:-color)?\s*:\s*var\((--pc-[\w-]+)\)', declarations)
        if not foreground or not background:
            continue
        text, surface = foreground.group(1), background.group(1)
        key = (component['name'], selector.strip(), text, surface)
        if key in seen or text not in tokens or surface not in tokens:
            continue
        seen.add(key)
        for theme in ('light', 'dark'):
            def resolve(name):
                token = tokens[name]
                raw = token.get('themes', {}).get(theme) or token['value']
                while raw.startswith('var('):
                    token = tokens[raw[4:-1]]
                    raw = token.get('themes', {}).get(theme) or token['value']
                if not re.fullmatch(r'#[0-9a-fA-F]{6}', raw):
                    return None
                return srgb(raw[1:])
            fg, bg = resolve(text), resolve(surface)
            if fg is None or bg is None:
                print(f"{component['name']} {selector.strip()} {theme}: UNRESOLVED {text} on {surface}")
                continue
            result = ratio(fg, bg)
            failed |= result < 4.5
            print(f"{component['name']} {selector.strip()} {theme}: {text} on {surface} {result:.3f}:1 {'PASS' if result >= 4.5 else 'REVIEW'}")
print('Explicit declaration scan does not resolve inherited backgrounds, gradients, opacity or all variants; manual coverage remains required.')
if failed:
    raise SystemExit(1)
