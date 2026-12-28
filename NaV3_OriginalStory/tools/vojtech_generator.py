"""Pan Vojtěch (majitel herny, Emin táta, 1997) ve stejném stylu jako nový D. a pan Kroupa.
   python vojtech_generator.py <výstupní složka>"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(HERE, 'lide_generator.py')).read().split('def kroupa():')[0])
hips, ch, hd, P = base(dict(knit=('#3560a8', .8, 0), knit2=('#27487f', .85, 0), shirt=('#f1ead8', .6, 0), tie=('#e0a020', .5, 0), gold=('#ffcf4a', .3, .8), skin=('#eab890', .6, 0), skin2=('#d49a72', .65, 0), hair=('#5a3820', .9, 0), hair2=('#43290f', .9, 0), pants=('#2c3350', .85, 0), belt=('#3a2212', .6, 0), boot=('#2a180e', .35, 0), pink=('#ff9ad0', .5, 0), red=('#c0282c', .5, 0)))
hips.box((0, 0, .90), (.48, .30, .12), 'pants', bev=.014); hips.box((0, 0, .972), (.50, .32, .045), 'belt'); hips.box((0, -.164, .972), (.07, .014, .045), 'gold')
ch.box((0, 0, 1.225), (.52, .29, .48), 'knit', bev=.022); ch.box((0, 0, 1.012), (.53, .30, .045), 'knit2', bev=.006)
ch.box((0, -.146, 1.36), (.15, .014, .20), 'shirt', bev=.003); ch.box((0, -.156, 1.33), (.052, .014, .22), 'tie', bev=.004); ch.box((0, -.160, 1.435), (.062, .020, .045), 'tie', bev=.006)
for s in (-1, 1):
    ch.box((s * .078, -.152, 1.36), (.035, .016, .24), 'knit2', (0, s * .30, 0), .004); ch.box((s * .062, -.140, 1.462), (.085, .05, .035), 'shirt', (0, s * .35, 0), .006); ch.box((s * .15, -.148, 1.10), (.12, .014, .11), 'knit2', bev=.004)
ch.box((-.155, -.154, 1.33), (.11, .012, .05), 'gold', bev=.004); ch.box((-.155, -.161, 1.33), (.085, .006, .012), 'red')      # jmenovka majitele
ch.box((.15, -.158, 1.165), (.05, .010, .06), 'pink', bev=.006)                                                              # Emina kresba v kapse
ch.box((0, 0, 1.485), (.16, .15, .07), 'skin2')
face(hd, 'skin', 'skin2', 'hair')
for s in (-1, 1):
    hd.box((s * .080, -.170, 1.770), (.090, .020, .022), 'hair2', (0, -s * .10, 0)); hd.box((s * .168, .02, 1.755), (.03, .24, .15), 'hair', bev=.01); hd.box((s * .150, -.09, 1.635), (.055, .16, .09), 'hair', bev=.01)
hd.box((0, -.150, 1.545), (.30, .05, .05), 'hair', bev=.012); hd.box((0, -.176, 1.632), (.17, .022, .022), 'hair', bev=.006)       # krátký vous a knír
hd.box((0, .02, 1.872), (.365, .33, .075), 'hair', bev=.02); hd.box((0, .145, 1.76), (.36, .06, .22), 'hair2', bev=.012); hd.box((.05, -.13, 1.875), (.26, .10, .075), 'hair', (.2, .10, 0), .016); hd.box((-.12, -.135, 1.86), (.12, .08, .06), 'hair2', (.2, -.25, 0), .014)
lid_mouth(hd, P, 'skin'); limbs(P, ch, hips, 'knit', 'shirt', 'skin', 'pants', 'boot', .165); out(P, 'pan_vojtech_nav4os')
