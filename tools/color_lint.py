#!/usr/bin/env python3
"""Reject authored color literals outside the single palette; verify text contrast."""
from pathlib import Path
import re
ROOT = Path(__file__).resolve().parents[1]
palette = ROOT / 'game/scripts/theme_colors.gd'
errors = []
for folder in ['scripts', 'shaders', 'themes', 'scenes']:
    for path in (ROOT / 'game' / folder).rglob('*'):
        if not path.is_file() or path == palette or path.suffix not in ['.gd', '.gdshader', '.tres', '.tscn']:
            continue
        for line_no, line in enumerate(path.read_text().splitlines(), 1):
            if re.search(r'\bColor\s*\(|#[0-9a-fA-F]{6,8}\b|source_color\s*=|(?:ALBEDO|EMISSION)\s*=\s*vec[34]\s*\(', line):
                errors.append(f'{path.relative_to(ROOT)}:{line_no}: color outside palette')
colors = dict(re.findall(r'const (\w+) := Color\("([a-f0-9]{6})"\)', palette.read_text()))
def luminance(value):
    rgb = [int(value[i:i+2], 16) / 255 for i in [0, 2, 4]]
    linear = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in rgb]
    return sum(v*w for v, w in zip(linear, [.2126, .7152, .0722]))
for foreground, background in [('WHITE', 'NAVY'), ('WHITE', 'PANEL'), ('MUTED', 'PANEL'), ('YELLOW', 'NAVY'), ('NAVY', 'TEAL')]:
    values = sorted([luminance(colors[foreground]), luminance(colors[background])])
    contrast = (values[1] + .05) / (values[0] + .05)
    assert contrast >= 4.5, (foreground, background, contrast)
    print(f'{foreground}/{background}: {contrast:.2f}:1')
if errors:
    raise SystemExit('\n'.join(errors))
print('PASS centralized authored colors and specified text pairs at WCAG AA')
