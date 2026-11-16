#!/usr/bin/env python3
"""Write adaptive sRGB catalog colors and audit foreground/background contrast."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / 'ShopList/Resources/Assets.xcassets'
# Light, dark. Pastels are surfaces; readable ink is a separate semantic color.
COLORS = {
    'ThemePrimary': ('246341', 'A6DCB2'), 'ThemeOnPrimary': ('FFFFFF', '242521'),
    'ThemeAccent': ('AD3F20', 'FFAD8B'), 'ThemeOnAccent': ('FFFFFF', '2C211C'),
    'ThemeBackground': ('FFF9EE', '242521'), 'ThemeSurface': ('FFFFFF', '30332D'),
    'ThemeText': ('293B2D', 'F6F1E7'), 'ThemeSecondaryText': ('5E675B', 'C2C8B9'),
    'ThemeBorder': ('DDE4D8', '58614F'), 'ThemeSuccess': ('DCEE9B', '485B2F'),
    'ThemeSuccessText': ('3F5313', 'EDFFC9'), 'ThemeError': ('A53629', 'FFB8A6'),
    'CategoryProduce': ('E8F3DA', '35462C'), 'CategoryProduceInk': ('3A5A24', 'C3E69F'),
    'CategoryDairy': ('E6F1FB', '273E50'), 'CategoryDairyInk': ('285571', 'ABD5F5'),
    'CategoryMeat': ('FCE9E3', '543630'), 'CategoryMeatInk': ('813E35', 'FFBCAC'),
    'CategoryBakery': ('FFF0C9', '50432C'), 'CategoryBakeryInk': ('785817', 'F9DC99'),
    'CategoryPantry': ('F0E6D9', '463D33'), 'CategoryPantryInk': ('6E5035', 'E3CAB0'),
    'CategoryFrozen': ('DFF4F1', '294342'), 'CategoryFrozenInk': ('245C59', 'A1DDDA'),
    'CategoryHousehold': ('EFE8F9', '41374E'), 'CategoryHouseholdInk': ('5D4879', 'D5C0F1'),
    'CategoryOther': ('EBEDE8', '3B4039'), 'CategoryOtherInk': ('52604E', 'CFD6C8'),
}

def components(hex_value):
    return [int(hex_value[i:i + 2], 16) / 255 for i in (0, 2, 4)]

def luminance(hex_value):
    values = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in components(hex_value)]
    return sum(v * w for v, w in zip(values, (0.2126, 0.7152, 0.0722)))

def contrast(a, b):
    lighter, darker = sorted((luminance(a), luminance(b)), reverse=True)
    return (lighter + 0.05) / (darker + 0.05)

def write():
    CATALOG.mkdir(parents=True, exist_ok=True)
    (CATALOG / 'Contents.json').write_text(json.dumps({'info': {'author': 'xcode', 'version': 1}}, indent=2) + '\n')
    for name, variants in COLORS.items():
        entries = []
        for mode, value in zip(('light', 'dark'), variants):
            r, g, b = components(value)
            entry = {'idiom': 'universal', 'color': {'color-space': 'srgb', 'components': {'red': f'{r:.6f}', 'green': f'{g:.6f}', 'blue': f'{b:.6f}', 'alpha': '1.000'}}}
            if mode == 'dark':
                entry['appearances'] = [{'appearance': 'luminosity', 'value': 'dark'}]
            entries.append(entry)
        path = CATALOG / (name + '.colorset')
        path.mkdir(exist_ok=True)
        (path / 'Contents.json').write_text(json.dumps({'colors': entries, 'info': {'author': 'xcode', 'version': 1}}, indent=2) + '\n')

def audit():
    # Audit the actual checked-in catalog, allowing palette edits in Xcode too.
    palette = {}
    for path in CATALOG.glob('*.colorset'):
        entries = json.loads((path / 'Contents.json').read_text())['colors']
        values = []
        for entry in entries:
            c = entry['color']['components']
            values.append(''.join(f'{round(float(c[key]) * 255):02X}' for key in ('red', 'green', 'blue')))
        palette[path.stem] = values
    pairs = [('ThemeOnPrimary', 'ThemePrimary'), ('ThemeOnAccent', 'ThemeAccent'), ('ThemeSuccessText', 'ThemeSuccess'),
             ('ThemeSuccessText', 'ThemeSurface'), ('ThemeSecondaryText', 'CategoryOther')]
    for ink in ('ThemeText', 'ThemeSecondaryText', 'ThemePrimary', 'ThemeAccent', 'ThemeError'):
        pairs += [(ink, surface) for surface in ('ThemeBackground', 'ThemeSurface')]
    for name in ('Produce', 'Dairy', 'Meat', 'Bakery', 'Pantry', 'Frozen', 'Household', 'Other'):
        pairs += [('Category' + name + 'Ink', 'Category' + name), ('Category' + name + 'Ink', 'ThemeSurface')]
    minimum = 100
    for ink, surface in pairs:
        for index, mode in enumerate(('light', 'dark')):
            ratio = contrast(palette[ink][index], palette[surface][index])
            minimum = min(minimum, ratio)
            assert ratio >= 4.5, f'{ink} / {surface} in {mode}: {ratio:.2f}:1'
    print(f'{len(pairs) * 2} text/checkbox color pairs pass AA; minimum {minimum:.2f}:1')

if __name__ == '__main__':
    import sys
    if '--audit-only' not in sys.argv:
        write()
    audit()
