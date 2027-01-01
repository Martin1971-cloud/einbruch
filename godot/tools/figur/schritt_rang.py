# Dienstgrad und Dienstart, die keine 3D-Vorlage haben: Uniform umfärben, Schulterklappen, Mützenband.
linear = lambda farbe: (np.array(farbe) / 255.0) ** 2.2


def farben_von(o):
    feld = np.empty(len(o.data.vertices) * 4, np.float32)
    o.data.color_attributes["vorlage"].data.foreach_get("color", feld)
    return feld.reshape(-1, 4)


def umfaerben(farben, wo, ziel):
    """Neuer Farbton bei gleicher Schattierung: helle Knöpfe und Abzeichen behalten ihre Farbe."""
    srgb = farben[:, :3] ** (1 / 2.2) * 255
    hell_ = srgb.mean(1)
    stoff = wo & (hell_ < 1.6 * np.median(hell_[wo]))
    farben[stoff, :3] = linear(np.clip(np.outer(hell_[stoff] / np.median(hell_[stoff]), ziel), 0, 255))


stoff_farben = farben_von(anzug)
co = np.array([v.co for v in anzug.data.vertices])
teil = np.zeros(len(co), np.int32)
anzug.data.attributes["teil"].data.foreach_get("value", teil)
muetze_farben = farben_von(frisur)
p_haar = np.array([v.co for v in frisur.data.vertices])
zeile = (H_haar - p_haar[:, 2]) / PX
if RANG["uniform"]:
    umfaerben(stoff_farben, teil == 0, RANG["uniform"])
    umfaerben(muetze_farben, zeile < 28, RANG["uniform"])
if RANG["klappen"]:
    oben = np.array([v.normal.z for v in anzug.data.vertices]) > 0.45
    klappe = oben & (np.abs(co[:, 0]) > 0.11) & (np.abs(co[:, 0]) < 0.19) & (co[:, 2] > 0.74 * H) & (np.abs(co[:, 1] - knochen["upperarm_l"][0].y) < 0.035)
    stoff_farben[klappe, :3] = linear(RANG["klappen"])
if RANG["band"]:
    vorn_ = p_haar[:, 1] < knochen["head"][0].y
    muetze_farben[vorn_ & (zeile > 22) & (zeile < 26), :3] = linear(RANG["band"])
anzug.data.color_attributes["vorlage"].data.foreach_set("color", stoff_farben.ravel())
frisur.data.color_attributes["vorlage"].data.foreach_set("color", muetze_farben.ravel())
