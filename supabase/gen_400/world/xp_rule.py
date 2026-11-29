SIDE_XP_DIV = 12


def side_xp(L):
    return round(0.4 * (100 * L + 12 * L * L) / SIDE_XP_DIV)
