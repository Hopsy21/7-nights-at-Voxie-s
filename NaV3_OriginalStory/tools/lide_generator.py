"""Pan Kroupa a hasič pro 3. hru ve stejném stylu jako nový D. (velké čisté kostky, pár poznávacích znaků).
   python lide_generator.py <výstupní složka>"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__)); _o = sys.argv[1]; sys.argv = ['x', '', _o]
exec(open(os.path.join(HERE, 'stiny_a_D_generator.py')).read().split('def human(shadow)')[0])
def lid_mouth(hd, P, skin):
    for s, n in ((-1, 'L'), (1, 'R')):
        l = Part('lid_' + n, (s * .078, -.170, 1.715), hd); l.box((s * .078, -.172, 1.715), (.084, .014, .060), skin, bev=.002); P.append(l)
    m = Part('mouth', (0, -.163, 1.600), hd); m.box((0, -.164, 1.590), (.13, .012, .022), 'lip', bev=.002); P.append(m)
def base(cols):
    reset(); random.seed(5)
    for n, (c, r, m) in cols.items(): mat(n, c, r, m)
    mat('eye', '#f4f0e6', .3); mat('iris', '#2a1c12', .3); mat('lip', '#5a1f1c', .6); mat('black', '#0b0a0d', .5)
    hips = Part('hips', (0, 0, .90)); ch = Part('chest', (0, 0, .92), hips); hd = Part('head', (0, 0, 1.50), ch); return hips, ch, hd, [hips, ch, hd]
def limbs(P, ch, hips, sleeve, cuff, hand, pants, boot, w=.16):
    D = {}
    for s, n in ((-1, 'L'), (1, 'R')):
        x = s * (.17 + w); a = Part('arm_' + n, (x, 0, 1.43), ch); f = Part('forearm_' + n, (x, 0, 1.17), a); l = Part('leg_' + n, (s * .12, 0, .87), hips); k = Part('shin_' + n, (s * .12, 0, .47), l); P += [a, f, l, k]
        a.box((x, 0, 1.32), (.155, .205, .29), sleeve, bev=.018); f.box((x, 0, 1.07), (.145, .19, .24), sleeve, bev=.016); f.box((x, 0, .955), (.155, .20, .035), cuff, bev=.006); f.box((x, -.005, .895), (.115, .150, .10), hand, bev=.016); f.box((x - s * .055, -.075, .905), (.04, .05, .07), hand)
        l.box((s * .12, 0, .67), (.21, .24, .41), pants, bev=.014); k.box((s * .12, 0, .29), (.195, .225, .37), pants, bev=.014); k.box((s * .12, -.045, .05), (.20, .33, .10), boot, bev=.022); D[n] = (a, f, l, k)
    return D
def face(hd, skin, skin2, hair):
    hd.box((0, 0, 1.685), (.34, .32, .34), skin, bev=.018)
    for s in (-1, 1):
        hd.box((s * .078, -.162, 1.715), (.075, .010, .052), 'eye'); hd.box((s * .078, -.168, 1.713), (.032, .008, .040), 'iris'); hd.box((s * .178, 0, 1.69), (.025, .07, .08), skin2)
    hd.box((0, -.180, 1.665), (.062, .055, .06), skin2, bev=.014)
def out(P, name):
    o = {}; [p.done(o) for p in P]; export(name)
def kroupa():
    hips, ch, hd, P = base(dict(suit=('#5a2a86', .62, 0), suit2=('#3c1a5e', .7, 0), lapel=('#7a3fb0', .5, 0), shirt=('#f1ead8', .6, 0), vest=('#b8902c', .45, .3), gold=('#ffcf4a', .25, .95), skin=('#e0ad86', .6, 0), skin2=('#cf9068', .65, 0), hair=('#8d8a88', .85, 0), hair2=('#6d6a69', .9, 0), pants=('#2a1a3a', .85, 0), boot=('#120c10', .25, .1), metal=('#c9ccd4', .25, .95), tie=('#c0282c', .5, 0), rose=('#ff3a5a', .5, 0), ring=('#ffd860', .2, 1)))
    hips.box((0, 0, .90), (.50, .31, .12), 'pants', bev=.014); hips.box((0, 0, .975), (.52, .33, .05), 'boot'); hips.box((0, -.170, .975), (.08, .014, .05), 'gold')
    ch.box((0, 0, 1.225), (.54, .30, .48), 'suit', bev=.024); ch.box((0, -.045, 1.12), (.46, .31, .26), 'suit', bev=.05)            # bříško
    ch.box((0, -.155, 1.33), (.20, .030, .26), 'shirt', bev=.004); ch.box((0, -.196, 1.13), (.22, .022, .24), 'vest', bev=.006)
    for z in (1.20, 1.13, 1.06): ch.box((0, -.212, z), (.026, .016, .026), 'gold', bev=.006)
    for s in (-1, 1):
        ch.box((s * .125, -.166, 1.33), (.075, .026, .29), 'lapel', (0, s * .22, 0), .004); ch.box((s * .150, -.200, 1.10), (.085, .028, .26), 'suit2', (0, -s * .06, 0), .006); ch.box((s * .21, 0, 1.478), (.17, .29, .035), 'lapel', (0, s * .10, 0), .008); ch.box((s * .20, .11, .95), (.17, .09, .16), 'suit2', bev=.01)
    ch.box((0, -.176, 1.435), (.05, .03, .042), 'tie'); [ch.box((s * .055, -.176, 1.435), (.065, .026, .072), 'tie', (0, s * .15, 0)) for s in (-1, 1)]       # motýlek
    ch.box((-.17, -.172, 1.37), (.05, .02, .05), 'rose', (0, .7, 0)); ch.box((-.17, -.182, 1.37), (.022, .012, .022), 'gold', (0, .2, 0)); ch.box((0, 0, 1.485), (.17, .16, .07), 'skin2')
    ch.tube([(.03, -.214, 1.13), (.08, -.222, 1.075), (.14, -.220, 1.085), (.17, -.214, 1.12)], .006, 'gold')       # řetízek hodinek
    face(hd, 'skin', 'skin2', 'hair')
    for s in (-1, 1): hd.box((s * .06, -.186, 1.632), (.115, .032, .036), 'hair', (0, s * .20, 0), .008); hd.box((s * .125, -.184, 1.640), (.05, .026, .024), 'hair', (0, -s * .75, 0), .006); hd.box((s * .082, -.170, 1.772), (.10, .022, .024), 'hair2', (0, -s * .16, 0)); hd.box((s * .155, -.03, 1.70), (.045, .16, .16), 'hair', bev=.01); hd.box((s * .105, -.166, 1.655), (.055, .010, .040), 'skin2', bev=.004)
    hd.box((0, .02, 1.865), (.355, .31, .05), 'hair', bev=.016); hd.box((-.03, -.12, 1.875), (.30, .10, .055), 'hair', (.25, .08, 0), .014); hd.box((0, .14, 1.76), (.352, .06, .20), 'hair2', bev=.012)
    # monokl s řetízkem
    for i in range(10):
        a = i * math.tau / 10; hd.box((.078 + .052 * math.cos(a), -.178, 1.715 + .052 * math.sin(a)), (.034, .012, .010), 'gold', (0, -a - math.pi / 2, 0), .002)
    hd.tube([(.13, -.176, 1.70), (.165, -.16, 1.62), (.16, -.14, 1.54)], .004, 'gold')
    lid_mouth(hd, P, 'skin'); D = limbs(P, ch, hips, 'suit', 'shirt', 'skin', 'pants', 'boot', .175)
    a, f, l, k = D['L']; x = -.345
    for i in range(12): t = i * math.tau / 12; f.box((x + .04 * math.cos(t), -.07, .845 + .04 * math.sin(t)), (.024, .008, .008), 'metal', (0, -t - math.pi / 2, 0), .002)     # svazek klíčů
    for i, c in enumerate(('metal', 'gold', 'metal', 'gold')): f.box((x - .036 + i * .024, -.07, .765 - .012 * (i % 2)), (.014, .008, .085), c, (0, (i - 1.5) * .16, 0), .002); f.box((x - .036 + i * .024 + .012, -.07, .735 - .012 * (i % 2)), (.018, .008, .012), c, bev=.001)
    f = D['R'][1]; f.box((.345, -.005, .872), (.125, .16, .018), 'ring', bev=.004)
    out(P, 'pan_kroupa_nav3os')
def hasic():
    hips, ch, hd, P = base(dict(coat=('#23252e', .85, 0), coat2=('#17181f', .9, 0), refl=('#e6f03a', .4, 0), silver=('#d4d8de', .3, .4), skin=('#d8a480', .6, 0), skin2=('#c08a66', .65, 0), hair=('#3a2a20', .9, 0), helm=('#e0b018', .3, .1), helm2=('#a87c0c', .35, .1), glove=('#5a3a22', .8, 0), boot=('#0c0c0e', .4, 0), red=('#c02020', .35, .1), metal=('#b0b4bc', .3, .9)))
    hips.box((0, 0, .90), (.50, .30, .12), 'coat2', bev=.014); ch.box((0, 0, 1.21), (.54, .31, .52), 'coat', bev=.022); ch.box((0, 0, 1.03), (.552, .322, .05), 'refl', bev=.004); ch.box((0, 0, 1.03), (.556, .326, .018), 'silver', bev=.002); ch.box((0, 0, 1.31), (.552, .322, .05), 'refl', bev=.004); ch.box((0, 0, 1.31), (.556, .326, .018), 'silver', bev=.002)
    ch.box((0, -.160, 1.2), (.05, .014, .46), 'coat2'); ch.box((0, 0, 1.485), (.24, .22, .08), 'coat2', bev=.012); [ch.box((s * .11, .20, 1.24), (.17, .15, .42), 'red', bev=.05) for s in (-1, 1)]; ch.box((0, .20, 1.47), (.10, .06, .05), 'metal')
    for s in (-1, 1): ch.box((s * .16, -.162, 1.26), (.045, .016, .44), 'coat2')
    face(hd, 'skin', 'skin2', 'hair'); hd.box((0, .13, 1.72), (.35, .08, .24), 'coat2', bev=.01); hd.box((0, .01, 1.865), (.42, .42, .09), 'helm', bev=.03); hd.box((0, .02, 1.925), (.34, .36, .07), 'helm', bev=.03); hd.box((0, .01, 1.965), (.05, .36, .03), 'helm2', bev=.008); hd.box((0, .0, 1.826), (.46, .50, .022), 'helm2', bev=.008); hd.box((0, -.205, 1.89), (.10, .02, .085), 'silver', bev=.006); hd.box((0, -.218, 1.89), (.05, .012, .045), 'red', bev=.004)
    lid_mouth(hd, P, 'skin'); D = limbs(P, ch, hips, 'coat', 'refl', 'glove', 'coat2', 'boot', .175)
    for n in 'LR': x = -.12 if n == 'L' else .12; D[n][3].box((x, 0, .22), (.205, .235, .05), 'refl', bev=.004)
    out(P, 'hasic_nav3os')
kroupa(); hasic()
def kostra_D():
    """Kostra D., která zbyde z Hollow Hare: spálená uniforma, odznak hlídače a klíč z roku 1997. Klouby jako u D."""
    hips, ch, hd, P = base(dict(bone=('#d8ceb0', .7, 0), bone2=('#a5987a', .8, 0), char=('#1a1512', .95, 0), cloth=('#2c3442', .95, 0), gold=('#e8b040', .25, .95), steel=('#8d8f96', .35, .9), rust=('#6a3a1e', .7, .5), cord=('#5a1414', .8, 0), hole=('#050404', .9, 0)))
    hips.box((0, .02, .88), (.30, .16, .09), 'bone', bev=.02)
    for s in (-1, 1): hips.box((s * .12, .01, .92), (.13, .13, .15), 'bone', (0, s * .35, 0), .025); hips.box((s * .12, -.03, .87), (.08, .08, .08), 'bone2', bev=.02)
    hips.box((0, 0, .965), (.36, .22, .035), 'char', (0, .03, 0)); hips.box((.03, -.115, .965), (.07, .014, .045), 'gold')
    for i in range(9): ch.box((0, .07, .96 + i * .057), (.075, .075, .042), 'bone' if i % 2 else 'bone2', bev=.012); ch.box((0, .12, .96 + i * .057), (.02, .05, .03), 'bone2')
    ch.box((0, -.125, 1.29), (.05, .025, .26), 'bone', bev=.008)
    for i in range(6):
        z = 1.42 - i * .062; w = (.13, .165, .185, .19, .18, .15)[i]; dr = .02 * i
        for s in (-1, 1):
            if (i, s) in ((2, 1), (4, -1)): ch.tube([(0, .08, z), (s * w, .06, z - .01), (s * w * 1.05, -.01, z - .03)], .013, 'bone2'); continue      # zlomená žebra od zámků
            ch.tube([(0, .08, z), (s * w * .8, .09, z), (s * w * 1.06, 0, z - .02 - dr * .3), (s * w * .7, -.115, z - .035 - dr * .3), (s * .03, -.125, z - .04)], .013, 'bone')
    for s in (-1, 1): ch.tube([(s * .03, -.11, 1.46), (s * .17, -.04, 1.475), (s * .29, 0, 1.455)], .014, 'bone'); ch.box((s * .16, .10, 1.36), (.13, .02, .16), 'bone2', (0, s * .25, 0), .008)
    ch.box((-.205, -.02, 1.36), (.12, .25, .20), 'cloth', (0, .12, 0), .01); ch.box((.24, .0, 1.44), (.14, .22, .06), 'cloth', (0, -.2, 0), .01); ch.box((-.16, .04, 1.12), (.14, .20, .16), 'char', (0, .15, .1), .01)
    ch.box((-.17, -.155, 1.385), (.085, .014, .095), 'gold', (0, .12, 0)); ch.box((-.17, -.164, 1.385), (.045, .008, .05), 'steel', (0, .12, 0))                                      # odznak
    ch.tube([(-.07, -.10, 1.47), (-.03, -.15, 1.30), (.01, -.165, 1.18)], .005, 'cord'); ch.tube([(.07, -.10, 1.47), (.04, -.15, 1.30), (.01, -.165, 1.18)], .005, 'cord')
    ch.box((.01, -.170, 1.10), (.018, .010, .12), 'gold', bev=.002); ch.box((.01, -.170, 1.165), (.06, .010, .05), 'gold', bev=.01); [ch.box((.032, -.170, 1.05 + i * .022), (.028, .010, .012), 'gold', bev=.001) for i in range(2)]    # klíč
    for x, z, a in ((.10, 1.24, .7), (-.08, 1.16, -.5), (.13, 1.33, -.9)): ch.box((x, -.09, z), (.016, .20, .016), 'rust', (.2, 0, a), .003); ch.box((x, -.19, z + .02), (.045, .02, .045), 'steel', (0, 0, a), .006)    # zaseknuté pružinové zámky
    hd.box((0, .02, 1.74), (.27, .29, .22), 'bone', bev=.05); hd.box((0, -.05, 1.63), (.20, .18, .10), 'bone', bev=.02)
    for s in (-1, 1): hd.box((s * .062, -.125, 1.72), (.078, .03, .066), 'hole', (0, s * .1, 0), .015); hd.box((s * .062, -.118, 1.768), (.10, .04, .022), 'bone2', (0, s * .12, 0)); hd.box((s * .10, -.10, 1.655), (.06, .08, .035), 'bone2', bev=.01)
    hd.box((0, -.138, 1.665), (.036, .02, .045), 'hole', (0, 0, 0), .006)
    for i in range(7): hd.box((-.066 + i * .022, -.137, 1.592), (.017, .016, .030), 'bone', bev=.003)
    hd.box((.06, .06, 1.83), (.10, .012, .05), 'hole', (0, .3, .4))
    hd.box((0, .03, 1.865), (.33, .33, .06), 'char', (.06, .05, 0), .014); hd.box((0, -.165, 1.835), (.26, .11, .016), 'hole', (.2, 0, 0)); hd.box((0, -.136, 1.872), (.06, .014, .05), 'gold', (0, .05, 0))      # čepice
    jw = Part('jaw', (0, .02, 1.60), hd); jw.box((0, -.05, 1.535), (.17, .16, .035), 'bone', bev=.01); [jw.box((s * .085, .0, 1.565), (.022, .10, .09), 'bone2', bev=.006) for s in (-1, 1)]; [jw.box((-.055 + i * .022, -.128, 1.562), (.016, .014, .024), 'bone', bev=.003) for i in range(6)]; P.append(jw)
    for s, n in ((-1, 'L'), (1, 'R')):
        x = s * .30; a = Part('arm_' + n, (x, 0, 1.43), ch); f = Part('forearm_' + n, (x, 0, 1.17), a); l = Part('leg_' + n, (s * .12, 0, .87), hips); k = Part('shin_' + n, (s * .12, 0, .47), l); P += [a, f, l, k]
        a.tube([(x, 0, 1.43), (x, 0, 1.18)], .019, 'bone'); a.box((x, 0, 1.44), (.06, .06, .06), 'bone', bev=.02); a.box((x, 0, 1.18), (.055, .05, .045), 'bone2', bev=.012)
        for q in (-1, 1): f.tube([(x + q * .016, 0, 1.17), (x + q * .012, 0, .95)], .010, 'bone')
        f.box((x, 0, .93), (.055, .05, .04), 'bone2', bev=.01)
        for i in range(4): f.tube([(x - .024 + i * .016, -.005, .91), (x - .028 + i * .019, -.015, .85), (x - .028 + i * .019, -.035, .81)], .0065, 'bone')
        if s < 0: a.box((x, 0, 1.33), (.11, .12, .17), 'cloth', (0, .05, .1), .01); f.box((x, 0, .975), (.075, .07, .025), 'hole')
        l.tube([(s * .12, 0, .87), (s * .115, 0, .48)], .024, 'bone'); l.box((s * .12, 0, .47), (.075, .07, .055), 'bone', bev=.016); l.box((s * .12, 0, .72), (.14, .15, .20 if s > 0 else .12), 'char', (0, .1 * s, 0), .012)
        k.tube([(s * .12, -.01, .46), (s * .12, 0, .10)], .020, 'bone'); k.tube([(s * .145, .015, .45), (s * .14, .015, .10)], .010, 'bone2'); k.box((s * .12, -.04, .05), (.15, .28, .09), 'hole', bev=.02)
    out(P, 'kostra_D_nav3os')
kostra_D()
def tomas():
    """Malý Tomáš (pan Kroupa jako kluk, 1997): ve hře se zmenší na dětskou výšku, proto větší hlava a boty."""
    hips, ch, hd, P = base(dict(shirt=('#3a86d0', .75, 0), stripe=('#f1ead8', .7, 0), purple=('#5a2a86', .7, 0), gold=('#ffcf4a', .4, .4), skin=('#f0bf98', .6, 0), skin2=('#dfa178', .65, 0), hair=('#5a3a22', .9, 0), hair2=('#442a18', .9, 0), pants=('#34456e', .9, 0), boot=('#f1ead8', .6, 0), red=('#c0282c', .6, 0)))
    hips.box((0, 0, .90), (.44, .27, .12), 'pants', bev=.014); ch.box((0, 0, 1.21), (.46, .27, .52), 'shirt', bev=.022)
    for z in (1.08, 1.24, 1.40): ch.box((0, 0, z), (.466, .276, .06), 'stripe', bev=.004)
    ch.box((0, -.142, 1.17), (.15, .012, .15), 'gold', bev=.006); [ch.box((s * .055, -.142, 1.262), (.045, .012, .045), 'gold', bev=.004) for s in (-1, 1)]; [ch.box((s * .035, -.151, 1.19), (.022, .008, .026), 'black') for s in (-1, 1)]; ch.box((0, -.151, 1.13), (.07, .008, .014), 'black')      # Voxie na tričku
    ch.box((0, 0, 1.485), (.15, .15, .07), 'skin2')
    for s in (-1, 1): ch.box((s * .15, -.02, 1.44), (.05, .30, .10), 'purple', bev=.008); ch.box((s * .15, .15, 1.2), (.05, .02, .44), 'purple')
    ch.box((0, .19, 1.20), (.32, .13, .38), 'purple', bev=.03); ch.box((0, .262, 1.13), (.22, .03, .16), 'gold', bev=.01)      # školní batoh ve fialové a zlaté
    face(hd, 'skin', 'skin2', 'hair')
    for s in (-1, 1): hd.box((s * .080, -.170, 1.775), (.085, .018, .020), 'hair2', (0, s * .14, 0)); hd.box((s * .115, -.166, 1.645), (.055, .008, .03), 'skin2', bev=.004); hd.box((s * .168, .02, 1.76), (.03, .22, .14), 'hair', bev=.01)
    hd.box((0, .03, 1.875), (.37, .33, .09), 'hair', bev=.02); hd.box((0, .155, 1.76), (.36, .06, .22), 'hair2', bev=.012)
    for i, x in enumerate((-.13, -.05, .04, .12)): hd.box((x, -.155, 1.845 - .012 * (i % 2)), (.085, .05, .075), 'hair', (.1, (-.35, .2, -.25, .4)[i], 0), .008)
    hd.box((.05, .08, 1.945), (.05, .05, .10), 'hair', (.35, .4, 0), .008)
    lid_mouth(hd, P, 'skin'); limbs(P, ch, hips, 'shirt', 'stripe', 'skin', 'pants', 'boot', .135); out(P, 'tomas_nav3os')
tomas()
