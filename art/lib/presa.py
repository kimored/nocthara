"""Misure condivise fra i pugnali e le mani che li impugnano. Metri, nel disegno della lama: x verso il filo, y verso il pomo."""
import numpy as np
ANE, ANR, ANT = (.0035, .0340), .0180, .0050   # anello del pomo: centro, raggio medio, spessore. Ci passa l'indice
MAN = (-.066, .0215)                           # manico: dalla guardia all'anello, tre dita
RM = .0128                                     # raggio del manico
grx = lambda y: -.0107 * (1 - ((np.asarray(y) - .006) / .072) ** 2)   # il manico s'incurva all'indietro: con lama e anello disegna una falce
