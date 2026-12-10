import os, struct, zlib

out_dir = os.path.dirname(os.path.abspath(__file__))

# Palette harmonized with Candy Dessert World
PALETTE = {
    '.': (0, 0, 0, 0),
    'O': (0x43, 0x4A, 0x5F, 255), # #434A5F Outline / Eyes / Mouth
    # Cream / White
    'W': (0xFF, 0xFF, 0xFF, 255), # #FFFFFF Pure White (Highlights / Fangs / Glint)
    'C': (0xF8, 0xF2, 0xEF, 255), # #F8F2EF Warm Cream
    'E': (0xE7, 0xDA, 0xD4, 255), # #E7DAD4 Cream Shadow
    # Pastel Pink
    'H': (0xFF, 0xEC, 0xEE, 255), # #FFECEE Pastel Pink Highlight
    'P': (0xFF, 0xC4, 0xCA, 255), # #FFC4CA Pastel Pink Base
    'S': (0xE8, 0x9C, 0xA3, 255), # #E89CA3 Pastel Pink Shadow
    # Strawberry Pink
    'M': (0xFF, 0x6B, 0x8B, 255), # #FF6B8B Strawberry Light
    'R': (0xFF, 0x4D, 0x79, 255), # #FF4D79 Strawberry Base
    'D': (0xD9, 0x26, 0x56, 255), # #D92656 Strawberry Shadow
    # Jet Flame Accent (Dash)
    'Y': (0xFE, 0xE4, 0x81, 255), # #FEE481 Yellow Flame Core
    'K': (0xF4, 0x82, 0x43, 255), # #F48243 Orange Flame
}

def new_buf(w, h):
    return [['.' for _ in range(w)] for _ in range(h)]

def put(buf, x, y, ch):
    h = len(buf); w = len(buf[0])
    if 0 <= x < w and 0 <= y < h:
        buf[y][x] = ch

def draw_rocket_beast(dx=0, dy=0, fin_flap=0, dash_mode=False, flame_phase=0):
    # Logical 48x32 canvas -> upscaled 2x Nearest Neighbor to 96x64
    b = new_buf(48, 32)

    # 1. Main organic aerodynamic rocket body (x=10..42, y=7..24), facing RIGHT
    # Nosecone is pointed around x=42..44, y=15..16
    for y in range(7, 25):
        # Organic tapered profile
        dist_y = abs(y - 15.5)
        if dist_y > 8.5:
            continue
        x_start = 10 + int((dist_y ** 1.4) * 0.18)
        # Pointed aerodynamic nose on the right
        if dash_mode:
            x_end = 45 - int((dist_y ** 1.25) * 1.15)
        else:
            x_end = 43 - int((dist_y ** 1.25) * 1.15)

        for x in range(x_start, x_end + 1):
            # Outline border
            is_edge = (x == x_start or x == x_end or y == 7 or y == 24)
            # Check vertical neighbors for organic rounded outline
            dist_up = abs((y - 1) - 15.5)
            dist_dn = abs((y + 1) - 15.5)
            end_up = (45 if dash_mode else 43) - int((dist_up ** 1.25) * 1.15)
            end_dn = (45 if dash_mode else 43) - int((dist_dn ** 1.25) * 1.15)
            if y == 7 or y == 24 or x > end_up or x > end_dn:
                is_edge = True

            if is_edge:
                put(b, x + dx, y + dy, 'O')
            else:
                # Candy stripe & shading bands:
                # Nosecone (x >= 33): Strawberry Pink
                # Middle body: Pastel Pink with Cream diagonal candy stripe!
                # Belly (y >= 20): Cream
                if x >= 33:
                    if y <= 11: put(b, x + dx, y + dy, 'M')
                    elif y >= 20: put(b, x + dx, y + dy, 'D')
                    else: put(b, x + dx, y + dy, 'R')
                elif y >= 21:
                    put(b, x + dx, y + dy, 'E' if y >= 23 else 'C')
                else:
                    # Diagonal cream candy stripe across body
                    stripe = (x + y) % 10 in (0, 1, 2)
                    if stripe:
                        put(b, x + dx, y + dy, 'W' if y <= 11 else 'C')
                    else:
                        if y <= 10: put(b, x + dx, y + dy, 'H')
                        elif y >= 19: put(b, x + dx, y + dy, 'S')
                        else: put(b, x + dx, y + dy, 'P')

    # Top specular shine on body
    for x in range(16, 31):
        put(b, x + dx, 9 + dy, 'W' if x < 24 else 'H')

    # 2. Rear Candy-Wrapper Fins (top fin, bottom fin, center tail)
    # Top wrapper fin (x=4..13, y=3..9)
    top_fy = 3 + fin_flap
    top_fin = [
        '..OOOOOO....',
        '.OHPPPPSO...',
        'OHPPPPPPSO..',
        'OPPPPPPPSO..',
        '.OOOOOOO....',
    ]
    for ry, row in enumerate(top_fin):
        for rx, ch in enumerate(row):
            if ch != '.':
                put(b, 4 + rx + dx, top_fy + ry + dy, ch)

    # Bottom wrapper fin (x=4..13, y=22..27)
    bot_fy = 22 - fin_flap
    bot_fin = [
        '.OOOOOOO....',
        'OPPPPPPPSO..',
        'ORRRRRDDSO..',
        '.ODDDDDO....',
        '..OOOOO.....',
    ]
    for ry, row in enumerate(bot_fin):
        for rx, ch in enumerate(row):
            if ch != '.':
                put(b, 4 + rx + dx, bot_fy + ry + dy, ch)

    # Rear nozzle / wrapper knot (x=8..11, y=12..19)
    for y in range(12, 20):
        put(b, 8 + dx, y + dy, 'O')
        put(b, 9 + dx, y + dy, 'D' if y > 16 else 'R')
        put(b, 10 + dx, y + dy, 'O' if (y == 12 or y == 19) else 'M')

    # 3. Fierce Monster Face at front-right (x=28..39, y=11..20)
    # Angry slanted eye
    eye_x = 31 if not dash_mode else 32
    # Brow & eye socket
    put(b, eye_x - 1 + dx, 11 + dy, 'O')
    put(b, eye_x + dx,     12 + dy, 'O')
    put(b, eye_x + 1 + dx, 12 + dy, 'O')
    put(b, eye_x + 2 + dx, 13 + dy, 'O')
    # Glowing white/yellow fierce eye
    put(b, eye_x + dx,     13 + dy, 'W')
    put(b, eye_x + 1 + dx, 13 + dy, 'O')
    put(b, eye_x + dx,     14 + dy, 'Y' if dash_mode else 'W')
    put(b, eye_x + 1 + dx, 14 + dy, 'O')
    put(b, eye_x + 2 + dx, 14 + dy, 'O')

    # Jagged fierce monster mouth with sharp white fangs (x=31..39, y=17..20)
    mx = 32 if not dash_mode else 33
    for x in range(mx, mx + 7):
        put(b, x + dx, 17 + dy, 'O')
        put(b, x + dx, 18 + dy, 'O')
        put(b, x + dx, 19 + dy, 'O')
    # Sharp fangs!
    put(b, mx + 1 + dx, 17 + dy, 'W')
    put(b, mx + 3 + dx, 17 + dy, 'W')
    put(b, mx + 5 + dx, 17 + dy, 'W')
    put(b, mx + 2 + dx, 19 + dy, 'W')
    put(b, mx + 4 + dx, 19 + dy, 'W')

    # 4. Dash Exhaust Jet (only in dash_mode)
    if dash_mode:
        jet_len = 6 + (flame_phase % 2) * 2
        for x in range(8 - jet_len, 8):
            t = (8 - x)
            half_h = 3 if t <= 2 else (2 if t <= 5 else 1)
            for y in range(16 - half_h, 16 + half_h):
                if abs(y - 15.5) >= half_h - 0.5 or x == 8 - jet_len:
                    put(b, x, y + dy, 'K')
                elif t <= 3:
                    put(b, x, y + dy, 'W')
                else:
                    put(b, x, y + dy, 'Y')

    return b

# --- Build 4 IDLE frames (each 96x64) ---
idle_frames = [
    draw_rocket_beast(dx=0, dy=0,  fin_flap=0, dash_mode=False),
    draw_rocket_beast(dx=0, dy=-1, fin_flap=1, dash_mode=False),
    draw_rocket_beast(dx=0, dy=-1, fin_flap=0, dash_mode=False),
    draw_rocket_beast(dx=0, dy=1,  fin_flap=0, dash_mode=False),
]

# --- Build 4 DASH frames (each 96x64) ---
dash_frames = [
    draw_rocket_beast(dx=0,  dy=0, fin_flap=1, dash_mode=True, flame_phase=0),
    draw_rocket_beast(dx=1,  dy=0, fin_flap=1, dash_mode=True, flame_phase=1),
    draw_rocket_beast(dx=0,  dy=0, fin_flap=1, dash_mode=True, flame_phase=0),
    draw_rocket_beast(dx=-1, dy=0, fin_flap=1, dash_mode=True, flame_phase=1),
]

# --- Build 6 SMOKE frames (each 24x24, gummy candy puffs in cream & pastel pink) ---
def new_24():
    return [['.' for _ in range(24)] for _ in range(24)]

def circle_24(b, cx, cy, r, ch):
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            if (x - cx)**2 + (y - cy)**2 <= r*r:
                put(b, x, y, ch)

def outline_puff(b, circles, main_col='C', hi_col='W', shad_col='P'):
    for cx, cy, r in circles:
        circle_24(b, cx, cy, r + 1, 'O')
    for cx, cy, r in circles:
        circle_24(b, cx, cy, r, main_col)
    # Pink bottom-right shadow & white top-left shine
    for cx, cy, r in circles:
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if (x - cx)**2 + (y - cy)**2 <= r*r:
                    if (x - cx) + (y - cy) > r * 0.45:
                        put(b, x, y, shad_col)
                    elif (x - cx) + (y - cy) < -r * 0.4:
                        put(b, x, y, hi_col)

smoke_frames = []
# Frame 0: Small tight emerging puff
s0 = new_24()
outline_puff(s0, [(14, 12, 3), (11, 13, 2)], 'C', 'W', 'P')
smoke_frames.append(s0)

# Frame 1: Expanding twin gummy clouds
s1 = new_24()
outline_puff(s1, [(13, 11, 4), (9, 13, 3), (15, 14, 3)], 'C', 'W', 'P')
smoke_frames.append(s1)

# Frame 2: Big billowing candy cloud
s2 = new_24()
outline_puff(s2, [(12, 10, 5), (8, 13, 4), (16, 13, 4), (12, 15, 4)], 'H', 'W', 'S')
smoke_frames.append(s2)

# Frame 3: Splitting into drifting puffs
s3 = new_24()
outline_puff(s3, [(7, 9, 3), (15, 10, 3), (10, 15, 3)], 'C', 'W', 'P')
smoke_frames.append(s3)

# Frame 4: Smaller separated candy bubbles
s4 = new_24()
outline_puff(s4, [(6, 8, 2), (16, 9, 2), (9, 16, 2)], 'P', 'H', 'S')
smoke_frames.append(s4)

# Frame 5: Tiny fading wisps
s5 = new_24()
for x, y, ch in [(5, 7, 'C'), (6, 7, 'W'), (17, 8, 'P'), (17, 9, 'S'), (8, 17, 'C'), (9, 17, 'H')]:
    put(s5, x, y, ch)
smoke_frames.append(s5)

def write_png(path, width, height, rgba_rows):
    def chunk(tag, data):
        return struct.pack('>I', len(data)) + tag + data + struct.pack('>I', zlib.crc32(tag + data) & 0xFFFFFFFF)
    ihdr = struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0)
    raw = bytearray()
    for row in rgba_rows:
        raw.append(0)
        for r, g, b, a in row:
            raw.extend((r, g, b, a))
    idat = zlib.compress(bytes(raw), 9)
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n')
        f.write(chunk(b'IHDR', ihdr))
        f.write(chunk(b'IDAT', idat))
        f.write(chunk(b'IEND', b''))

def save_upscaled_sheet(filename, logical_frames, scale=2):
    fw = len(logical_frames[0][0]) * scale
    fh = len(logical_frames[0]) * scale
    total_w = fw * len(logical_frames)
    rows = []
    for y in range(len(logical_frames[0])):
        row = []
        for fr in logical_frames:
            for ch in fr[y]:
                row.extend([PALETTE[ch]] * scale)
        for _ in range(scale):
            rows.append(row)
    p = os.path.join(out_dir, filename)
    write_png(p, total_w, fh, rows)
    print(f'Saved {filename}: {total_w}x{fh} ({len(logical_frames)} frames of {fw}x{fh})')

save_upscaled_sheet('candy_rocket_idle.png', idle_frames, scale=2)
save_upscaled_sheet('candy_rocket_dash.png', dash_frames, scale=2)
save_upscaled_sheet('candy_rocket_smoke.png', smoke_frames, scale=1)
