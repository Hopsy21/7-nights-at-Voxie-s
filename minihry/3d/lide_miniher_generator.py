"""Lidé pro nové 3D minihry (Ema, Anička, fanoušek, kluk z oslavy, pan Vojtěch, hlídač) ve stylu D. a pana Kroupy.
   python lide_miniher_generator.py <výstupní složka>   (Blender modul bpy)
Klouby: hips, chest, head, mouth, lid_L/R, arm_L/R, forearm_L/R, leg_L/R, shin_L/R. Děti se ve hře zmenší a dostanou větší hlavu."""
import sys, os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'); OUT_ = os.path.abspath(sys.argv[1]); sys.argv = ['x', OUT_]
T_ = os.path.abspath(os.path.join(ROOT, 'NaV3_OriginalStory', 'tools')); __file__ = os.path.join(T_, 'lide_generator.py')
exec(open(__file__).read().split('def kroupa():')[0])
OUT = OUT_

def girl(name, dress, dress2, hair, hair2, bow, tail=False, flowers=False):
    hips, ch, hd, P = base(dict(dress=(dress, .75, 0), dress2=(dress2, .8, 0), white=('#f6f0e6', .7, 0), skin=('#f2c39c', .6, 0), skin2=('#e2a67e', .65, 0), hair=(hair, .85, 0), hair2=(hair2, .9, 0), bow=(bow, .5, 0), sock=('#f6f0e6', .8, 0), shoe=('#a8283c', .35, 0), gold=('#ffcf4a', .4, .5), blush=('#f0a088', .7, 0)))
    ch.box((0, 0, 1.24), (.42, .26, .44), 'dress', bev=.022); ch.box((0, 0, 1.03), (.435, .275, .05), 'dress2', bev=.008)
    ch.box((0, -.02, 1.455), (.30, .27, .045), 'white', bev=.012); ch.box((0, 0, 1.485), (.14, .14, .07), 'skin2'); ch.box((0, -.142, 1.40), (.05, .02, .05), 'gold', bev=.008)
    # sukně ze tří rozšiřujících se pater
    for i, (w, z, m) in enumerate(((.47, .965, 'dress'), (.55, .865, 'dress'), (.62, .765, 'dress'), (.635, .715, 'white'))): hips.box((0, 0, z), (w, w * .72, .115 if m != 'white' else .03), m, bev=.02)
    if flowers:
        for a, z in ((-.2, .80), (0, .84), (.2, .79)): hips.box((a, -.62 * .36 - .003, z), (.04, .012, .04), 'gold', (0, .78, 0), .004)
    face(hd, 'skin', 'skin2', 'hair')
    for s in (-1, 1):
        hd.box((s * .118, -.166, 1.650), (.060, .008, .034), 'blush', bev=.004); hd.box((s * .078, -.170, 1.768), (.080, .016, .016), 'hair2', (0, s * .1, 0)); hd.box((s * .078, -.172, 1.746), (.082, .010, .012), 'hair2')
        hd.box((s * .178, .02, 1.70), (.045, .25, .30), 'hair', bev=.016); hd.box((s * .170, .06, 1.50), (.075, .16, .22), 'hair', (0, -s * .08, 0), .018)
    hd.box((0, .03, 1.875), (.39, .35, .085), 'hair', bev=.024); hd.box((0, .165, 1.66), (.385, .075, .42), 'hair2', bev=.02); hd.box((0, .165, 1.44), (.32, .07, .16), 'hair2', bev=.02)
    for i, x in enumerate((-.125, -.042, .042, .125)): hd.box((x, -.158, 1.842 - .008 * (i % 2)), (.088, .045, .072), 'hair', (.1, (.12, .05, -.05, -.12)[i], 0), .010)
    if tail:
        for s in (-1, 1): hd.box((s * .245, .06, 1.60), (.10, .11, .30), 'hair', (0, -s * .22, 0), .03); hd.box((s * .215, .05, 1.765), (.07, .09, .06), 'bow', bev=.014)
    else:
        for s in (-1, 1): hd.box((s * .085, .02, 1.955), (.14, .07, .105), 'bow', (0, s * .28, 0), .018); hd.box((s * .062, .055, 1.88), (.05, .03, .12), 'bow', (0, s * .3, 0), .008)
        hd.box((0, .015, 1.948), (.055, .085, .062), 'bow', bev=.014)
    lid_mouth(hd, P, 'skin'); D = {}
    for s, n in ((-1, 'L'), (1, 'R')):
        x = s * .275; a = Part('arm_' + n, (x, 0, 1.43), ch); f = Part('forearm_' + n, (x, 0, 1.17), a); l = Part('leg_' + n, (s * .115, 0, .87), hips); k = Part('shin_' + n, (s * .115, 0, .47), l); P += [a, f, l, k]
        a.box((x, 0, 1.375), (.165, .20, .17), 'dress', bev=.04); a.box((x, 0, 1.285), (.150, .185, .03), 'white', bev=.006); a.box((x, 0, 1.215), (.105, .125, .13), 'skin', bev=.014); f.box((x, 0, 1.05), (.10, .12, .24), 'skin', bev=.014); f.box((x, -.005, .905), (.10, .125, .085), 'skin2', bev=.018); f.box((x - s * .045, -.065, .915), (.035, .045, .06), 'skin2')
        l.box((s * .115, 0, .66), (.145, .16, .42), 'skin', bev=.016); k.box((s * .115, 0, .36), (.135, .15, .24), 'skin', bev=.014); k.box((s * .115, 0, .185), (.150, .165, .17), 'sock', bev=.012); k.box((s * .115, -.045, .05), (.17, .30, .10), 'shoe', bev=.026); k.box((s * .115, -.05, .115), (.155, .05, .025), 'shoe', bev=.006)
    out(P, name)

def boy(name, shirt, shirt2, pants, hair, hair2, boot, cap=None, face_print=None):
    hips, ch, hd, P = base(dict(shirt=(shirt, .75, 0), shirt2=(shirt2, .75, 0), skin=('#eeb88e', .6, 0), skin2=('#dc9c72', .65, 0), hair=(hair, .9, 0), hair2=(hair2, .9, 0), pants=(pants, .9, 0), boot=(boot, .5, 0), white=('#f6f0e6', .6, 0), cap=(cap or '#ff2bd6', .6, 0), teal=('#37c8a3', .6, 0), gold=('#ffcf4a', .4, .3)))
    hips.box((0, 0, .90), (.44, .27, .12), 'pants', bev=.014); ch.box((0, 0, 1.21), (.46, .27, .52), 'shirt', bev=.022); ch.box((0, 0, .985), (.468, .278, .04), 'shirt2', bev=.004); ch.box((0, 0, 1.485), (.15, .15, .07), 'skin2')
    if face_print:      # Squirm na tričku
        ch.box((0, -.141, 1.25), (.20, .012, .19), 'teal', bev=.02); [ch.box((s * .045, -.150, 1.275), (.045, .008, .055), 'white') for s in (-1, 1)]; [ch.box((s * .045, -.156, 1.27), (.018, .006, .026), 'black') for s in (-1, 1)]; ch.box((0, -.150, 1.195), (.09, .008, .018), 'white'); ch.box((0, -.146, 1.365), (.08, .012, .045), 'cap')
    else:
        for z in (1.12, 1.30): ch.box((0, 0, z), (.466, .276, .06), 'shirt2', bev=.004)
    face(hd, 'skin', 'skin2', 'hair')
    for s in (-1, 1): hd.box((s * .080, -.170, 1.775), (.085, .018, .020), 'hair2', (0, s * .14, 0)); hd.box((s * .168, .02, 1.76), (.03, .22, .14), 'hair', bev=.01)
    hd.box((0, .155, 1.74), (.36, .06, .24), 'hair2', bev=.012)
    if cap:             # kšiltovka kšiltem dozadu
        hd.box((0, .01, 1.885), (.385, .37, .11), 'cap', bev=.035); hd.box((0, .245, 1.845), (.28, .16, .022), 'cap', (-.12, 0, 0), .006); hd.box((0, 0, 1.948), (.04, .04, .02), 'gold'); hd.box((0, -.172, 1.845), (.24, .03, .05), 'hair', bev=.008)
    else:
        hd.box((0, .03, 1.875), (.37, .33, .09), 'hair', bev=.02); [hd.box((x, -.155, 1.845 - .012 * (i % 2)), (.085, .05, .075), 'hair', (.1, (-.35, .2, -.25, .4)[i], 0), .008) for i, x in enumerate((-.13, -.05, .04, .12))]
    lid_mouth(hd, P, 'skin'); limbs(P, ch, hips, 'shirt', 'shirt2', 'skin', 'pants', 'boot', .135); out(P, name)

def father():
    hips, ch, hd, P = base(dict(shirt=('#3f66b8', .75, 0), shirt2=('#30508f', .8, 0), vest=('#6a4a2c', .85, 0), vest2=('#543820', .85, 0), tie=('#c02a4a', .5, 0), skin=('#e2ae88', .6, 0), skin2=('#cc8f68', .65, 0), hair=('#4a3020', .9, 0), hair2=('#37220f', .9, 0), pants=('#2a3050', .9, 0), boot=('#2a1a12', .35, 0), belt=('#1a120c', .5, 0), gold=('#e0b040', .3, .9), white=('#f1ead8', .6, 0), lens=('#cfe4ff', .1, .2)))
    hips.box((0, 0, .90), (.48, .28, .12), 'pants', bev=.014); hips.box((0, 0, .972), (.49, .29, .045), 'belt'); hips.box((0, -.148, .972), (.07, .014, .045), 'gold')
    ch.box((0, 0, 1.225), (.51, .28, .48), 'shirt', bev=.02); ch.box((0, 0, 1.17), (.522, .292, .34), 'vest', bev=.018); ch.box((0, -.150, 1.33), (.17, .014, .24), 'white', bev=.004); ch.box((0, -.158, 1.28), (.07, .014, .27), 'tie', bev=.006); ch.box((0, -.160, 1.435), (.085, .022, .05), 'tie', bev=.008)
    for s in (-1, 1): ch.box((s * .10, -.150, 1.445), (.10, .024, .05), 'shirt2', (0, s * .35, 0)); ch.box((s * .10, -.154, 1.30), (.06, .012, .25), 'vest2', (0, s * .24, 0), .004)
    for z in (1.18, 1.10, 1.02): ch.box((.055, -.156, z), (.022, .012, .022), 'gold', bev=.004)
    ch.box((-.15, -.153, 1.22), (.10, .012, .02), 'vest2'); ch.box((0, 0, 1.485), (.17, .16, .07), 'skin2')
    face(hd, 'skin', 'skin2', 'hair')
    for s in (-1, 1):   # knír, obočí, brýle, kotlety
        hd.box((s * .05, -.186, 1.632), (.095, .030, .030), 'hair', (0, s * .16, 0), .008); hd.box((s * .078, -.170, 1.776), (.092, .020, .022), 'hair2', (0, -s * .10, 0)); hd.box((s * .168, .02, 1.75), (.032, .22, .17), 'hair', bev=.01)
        for dx, dz, w, h in ((0, .040, .108, .012), (0, -.040, .108, .012), (.050, 0, .012, .085), (-.050, 0, .012, .085)): hd.box((s * .078 + dx, -.182, 1.715 + dz), (w, .010, h), 'belt', bev=.002)
        hd.box((s * .150, -.09, 1.735), (.056, .19, .012), 'belt', bev=.002)
    hd.box((0, -.184, 1.72), (.05, .010, .012), 'belt', bev=.002)
    hd.box((0, .03, 1.875), (.365, .32, .08), 'hair', bev=.022); hd.box((-.04, -.13, 1.872), (.28, .09, .075), 'hair', (.15, .06, 0), .016); hd.box((0, .15, 1.75), (.355, .06, .22), 'hair2', bev=.012)
    lid_mouth(hd, P, 'skin'); D = limbs(P, ch, hips, 'shirt', 'white', 'skin', 'pants', 'boot', .165); D['L'][1].box((-.335, 0, .935), (.155, .198, .025), 'gold', bev=.004); out(P, 'mh_father')

def guard():
    hips, ch, hd, P = base(dict(shirt=('#2a4a86', .8, 0), shirt2=('#1f3868', .85, 0), pants=('#20242e', .9, 0), cap=('#1a2850', .6, 0), gold=('#ffd050', .3, .8), skin=('#e4b18c', .6, 0), skin2=('#cc936c', .65, 0), hair=('#5a3a20', .9, 0), hair2=('#432a16', .9, 0), boot=('#101014', .35, 0), belt=('#0f0f14', .5, 0), white=('#f1ead8', .6, 0), radio=('#26282e', .5, .1), led=('#ff4030', .4, 0)))
    hips.box((0, 0, .90), (.48, .28, .12), 'pants', bev=.014); hips.box((0, 0, .972), (.495, .295, .055), 'belt', bev=.006); hips.box((0, -.150, .972), (.08, .014, .05), 'gold'); hips.box((.21, -.10, .93), (.08, .09, .14), 'radio', bev=.01); hips.box((-.22, -.08, .94), (.07, .10, .10), 'belt', bev=.01)
    ch.box((0, 0, 1.225), (.51, .285, .48), 'shirt', bev=.02); ch.box((0, -.148, 1.28), (.07, .014, .32), 'belt', bev=.004); ch.box((0, -.152, 1.44), (.08, .02, .05), 'belt', bev=.006)
    for s in (-1, 1): ch.box((s * .10, -.146, 1.448), (.10, .026, .05), 'shirt2', (0, s * .35, 0)); ch.box((s * .20, 0, 1.478), (.13, .22, .02), 'shirt2'); ch.box((s * .21, 0, 1.492), (.07, .10, .012), 'gold', bev=.003); ch.box((s * .15, -.147, 1.28), (.13, .014, .12), 'shirt2', bev=.004)
    ch.box((-.15, -.158, 1.385), (.085, .014, .09), 'gold', (0, .78, 0), .01); ch.box((.15, -.156, 1.365), (.12, .010, .030), 'white'); ch.box((0, 0, 1.485), (.17, .16, .07), 'skin2')
    ch.box((-.215, -.12, 1.42), (.05, .05, .09), 'radio', bev=.008); ch.box((-.215, -.148, 1.445), (.016, .006, .016), 'led')
    face(hd, 'skin', 'skin2', 'hair'); [hd.box((s * .078, -.170, 1.770), (.090, .018, .020), 'hair2', (0, s * .06, 0)) for s in (-1, 1)]; hd.box((0, .04, 1.77), (.356, .28, .17), 'hair', bev=.01); hd.box((0, .145, 1.68), (.350, .06, .20), 'hair2', bev=.01)
    hd.box((0, 0, 1.895), (.42, .40, .085), 'cap', bev=.03); hd.box((0, 0, 1.845), (.375, .355, .035), 'belt'); hd.box((0, -.225, 1.835), (.30, .13, .018), 'belt', (.18, 0, 0), .006); hd.box((0, -.200, 1.895), (.075, .014, .06), 'gold', bev=.008)
    lid_mouth(hd, P, 'skin'); limbs(P, ch, hips, 'shirt', 'shirt2', 'skin', 'pants', 'boot', .165); out(P, 'mh_guard')

girl('mh_ema', '#ea78b4', '#c9508e', '#6a3a1c', '#54290f', '#ff4a9a', flowers=True)
girl('mh_anicka', '#5a90e0', '#3d6cb8', '#e8c860', '#cfa840', '#ffffff', tail=True)
boy('mh_fan', '#7a3fd0', '#5a2aa0', '#3a4a78', '#5a3418', '#432410', '#ff2bd6', cap='#37c8a3', face_print=True)
boy('mh_kid', '#e8a030', '#f6e0a0', '#3f5a3a', '#2a1a14', '#1c100c', '#f1ead8')
father(); guard()
