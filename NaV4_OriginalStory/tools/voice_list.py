#!/usr/bin/env python3
"""Seznam vět k nahrání pro NaV4. Zapíše data/mini_voices.json a VOICELINES_NAV4.txt (hra bere soubory z voice/ podle jména)."""
import json, os, re
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def J(p): return json.load(open(os.path.join(R, p), encoding='utf8'))
src = open(os.path.join(R, 'scripts/mini_data.gd'), encoding='utf8').read()
S = r'"((?:[^"\\]|\\.)*)"'
title = dict(re.findall(S + r': ' + S, src.split('const TITLE')[1].split('}')[0]))
WHO = {'E': 'ema', 'F': 'vojtech', 'B': 'hollow', 'G': 'd', 'A': 'anicka', 'K': 'dite', 'C': 'cocoa', 'V': 'voxie'}
NAME = {'ema': 'EMA', 'vojtech': 'PAN VOJTĚCH', 'hollow': 'HOLLOW BUNNY (D. v kostýmu)', 'd': 'D. (bez kostýmu)', 'anicka': 'ANIČKA', 'dite': 'DÍTĚ NA OSLAVĚ', 'cocoa': 'COCOA', 'voxie': 'VOXIE', 'kazeta': 'KAZETA (strana B)',
        'vox': 'NIGHTMARE VOXIE', 'bun': 'NIGHTMARE HOLLOW BUNNY', 'dj': 'DJ REWIND', 'dn': 'DARK NIGHTTIME'}
TONE = {'ema': 'Holčička, 9 let, tichá a zvědavá. V noci šeptá, bojí se, ale nekřičí.', 'vojtech': 'Hodný unavený táta, klidný hluboký hlas.', 'hollow': 'Milý hlas z dětské show, ale až moc klidný. Trochu dutý, jako zevnitř kostýmu.',
        'd': 'Muž, zdvořilý, pod tím vztek. Mluví potichu.', 'anicka': 'Holčička, 9 let, veselá, rychlá. Na konci vyděšená.', 'dite': 'Kluk nebo holka kolem 8 let.', 'cocoa': 'Robotický hlas, pod ním je slyšet Ema. Trhaně.', 'voxie': 'Veselý moderátor herny.', 'kazeta': 'Dětský hlas, sám pozpátku. Stačí přečíst, jak je to napsané, nebo nahrát „three / two / one“ a otočit.',
        'vox': 'Starý, chraplavý, hluboký. Zkažený gramofon, pomalu.', 'bun': 'Šeptá těsně u ucha. Hravý a krutý.', 'dj': 'Přehnaně veselý DJ z dětské kazety.', 'dn': 'Hluboký, zpomalený, zasekává se jako deska.'}
nv, out, seen = J('data/nightmare_voices.json'), {}, {}
by = {}
for f, (w, k, t) in nv.items(): by.setdefault(w, {}).setdefault('Během noci', []).append((f, t))
for blk in re.finditer(r'\n\t\t"(\w+)": return \[(.*?)\]\]', src, re.S):
    k, body, n = blk[1], blk[2], 0
    for m in re.finditer(r'\["(say|whisper)", (?:"(\w)", )?' + S + r'(?:, (' + S + r'))?', body):
        t = m[3].replace('\\"', '"'); w = WHO.get(m[2])
        if m[1] == 'whisper': w = 'vojtech' if k == 'pit' else 'hollow'
        if m[2] == 'N' and t.startswith('...'): w = 'kazeta'
        if w is None or m[4]: continue
        if (w, t) in seen: continue
        n += 1; f = 'm_%s_%02d_%s.wav' % (k, n, w); seen[(w, t)] = f
        out[f] = [w, k, t]; by.setdefault(w, {}).setdefault('Minihra ' + title[k], []).append((f, t))
json.dump(out, open(os.path.join(R, 'data/mini_voices.json'), 'w', encoding='utf8'), ensure_ascii=False, indent=0)
en = dict(re.findall(S + r': ' + S, open(os.path.join(R, 'scripts/en.gd'), encoding='utf8').read()))
mini_en = {q[1]: q[0] for q in re.findall(r'\["say", "\w", ' + S + ', ' + S, src)}
E0 = {f: t for t, f in re.findall(S + r': "(e\d\.wav)"', open(os.path.join(R, 'scripts/audio.gd'), encoding='utf8').read())}
old = []
for t, v in J('data/audio.json')['voice'].items():
    if not v['f'].startswith('kt'): old.append((v['f'], E0.get(v['f']) or mini_en.get(t) or en.get(t, '?'), t))
L = ['7 NIGHTS AT VOXIE\'S #4 · VOICELINES K NAHRÁNÍ', '', 'Jak na to:', '- Každou větu ulož pod názvem, který je u ní napsaný (stačí mp3 nebo wav).', '- Všechno dej do jednoho zipu a pošli. Hra si je podle názvu sama přiřadí.', '- Nemusíš všechno najednou. Co chybí, zůstane jen jako titulek.', '']
tot = 0
missing = lambda f: not any(os.path.exists(os.path.join(R, 'voice', f[:-4] + e)) for e in ('.wav', '.mp3'))
for w in ['vox', 'bun', 'dj', 'dn', 'ema', 'anicka', 'vojtech', 'hollow', 'd', 'cocoa', 'dite', 'kazeta']:
    g = {s: [q for q in v if missing(q[0])] for s, v in by.get(w, {}).items()}
    c = sum(map(len, g.values())); tot += c
    if not c: continue
    L += ['=' * 64, '%s · počet vět: %d' % (NAME[w], c), 'Jak mluví: ' + TONE[w], '=' * 64]
    for s, v in g.items():
        if v: L += ['', '[' + s + ']'] + ['%-26s %s' % (f[:-4], t) for f, t in v]
    L.append('')
    print(w, c)
L += ['=' * 64, 'NEPOVINNÉ · %d starších vět je nahraných česky' % len(old), 'Když je chceš anglicky jako zbytek hry, nahraj tyhle:', '=' * 64, ''] + ['%-26s %s   (%s)' % ('en_' + f[:-4], e, c) for f, e, c in old]
L.insert(2, 'Celkem chybí %d vět.\n' % tot)
open(os.path.join(R, 'VOICELINES_NAV4.txt'), 'w', encoding='utf8').write('\n'.join(L) + '\n')
print('celkem', tot, 'otazniky', sum(e == '?' for _, e, _ in old))
