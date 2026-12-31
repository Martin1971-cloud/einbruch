# Feine Strähnen auf der gemessenen Form: Richtung und Farbe aus den Vorlagen.
zz = random.Random(5)
huelle_bvh = BVHTree.FromPolygons([v.co.copy() for v in frisur.data.vertices], [list(f.vertices) for f in frisur.data.polygons])
RECHTS = [Vector((vz if a == 0 else 0, vz if a == 1 else 0, 0)) for a, vz in ACHSE]


def richtung(p, n, vorher):
    d = Vector((0, 0, 0))
    wunsch = Vector((0.8 if p.x > 0.035 else -0.8, 0.25, -1.0)).normalized()  # vom Scheitel weg nach unten
    pa = np.array((p,))
    for i in range(4):
        w_ = max(0.0, n.dot(Vector(NAH[i]))) ** 3
        if w_ < 0.02:
            continue
        u, v = bildpunkt(pa, i)
        if not V[i]["haar"][v[0], u[0]]:
            w_ *= 0.1
        r = RECHTS[i] * float(V[i]["du"][v[0], u[0]]) - Vector((0, 0, 1)) * float(V[i]["dv"][v[0], u[0]])
        if r.dot(vorher if vorher.length else wunsch) < 0:
            r = -r
        d += r * w_
    if n.dot(Vector(ZUR_KAMERA)) > 0.3:  # vom Porträt gesehen: dessen Laufrichtung gilt
        u, v = fotopunkt(pa)
        if FOTO["haar"][v[0], u[0]]:
            Rk = drehung(*KAMERA[:3])
            r = Vector(Rk[:, 0]) * float(FOTO["du"][v[0], u[0]]) - Vector(Rk[:, 1]) * float(FOTO["dv"][v[0], u[0]])
            if r.dot(vorher if vorher.length else wunsch) < 0:
                r = -r
            d += r * 2.0
    d += wunsch * 0.2 + vorher * 1.1
    d -= n * d.dot(n)
    return d.normalized() if d.length > 1e-6 else (wunsch - n * wunsch.dot(n)).normalized()


# Richtungsfeld einmal je Punkt bestimmen und glätten: so liegen die Strähnen gekämmt statt verfilzt
hv = frisur.data.vertices
feld_r = [richtung(v.co.copy(), v.normal.copy(), Vector((0, 0, 0))) for v in hv]
nachbarn = [[] for _ in hv]
for e in frisur.data.edges:
    a_, b_ = e.vertices
    nachbarn[a_].append(b_); nachbarn[b_].append(a_)
for _ in range(25):
    feld_r = [(d + sum((feld_r[j] if feld_r[j].dot(d) >= 0 else -feld_r[j] for j in nachbarn[i]), Vector((0, 0, 0))) * 0.5).normalized() for i, d in enumerate(feld_r)]
ecken_f = [list(f.vertices) for f in frisur.data.polygons]


def lauf(start, vz, schritte):
    p, d, punkte = start.copy(), Vector((0, 0, 0)), []
    for _ in range(schritte):
        q, n, fi, _a = huelle_bvh.find_nearest(p)
        neu = feld_r[min(ecken_f[fi], key=lambda j: (hv[j].co - q).length_squared)] * vz
        if d.length and neu.dot(d) < 0:
            neu = -neu
        neu = neu - n * neu.dot(n)
        d = (neu.normalized() + d * 0.8).normalized()
        p = q + d * 0.0032
        q, n, _f, abstand = huelle_bvh.find_nearest(p)
        if (p - q).length > 0.004:
            break
        punkte.append((q.copy(), n.copy()))
    return punkte


flaechen_h = list(frisur.data.polygons)
summen = np.cumsum([f.area for f in flaechen_h])
orte, normalen, streifen, ton = [], [], [], []
for s_ in range(9000):
    f = flaechen_h[int(np.searchsorted(summen, zz.random() * summen[-1]))]
    start = f.center.copy()
    kette = lauf(start, -1, zz.randint(8, 18))[::-1] + [(start, f.normal.copy())] + lauf(start, 1, zz.randint(12, 30))
    if len(kette) < 6:
        continue
    hoch, hell, breit = zz.uniform(0.0003, 0.0016), zz.uniform(0.85, 1.18), zz.uniform(0.0004, 0.0009)
    erster = len(orte)
    for j, (p, n) in enumerate(kette):
        u = j / (len(kette) - 1)
        quer = (kette[min(j + 1, len(kette) - 1)][0] - kette[max(j - 1, 0)][0]).cross(n)
        quer = quer.normalized() * breit * max(0.15, math.sin(math.pi * (0.08 + 0.87 * u))) if quer.length else quer
        mitte = p + n * hoch * (0.4 + 0.6 * math.sin(math.pi * u))
        orte += [mitte - quer, mitte + quer]; normalen += [n, n]; ton += [hell, hell]
    streifen += [(erster + 2 * j, erster + 2 * j + 1, erster + 2 * j + 3, erster + 2 * j + 2) for j in range(len(kette) - 1)]
me2 = bpy.data.meshes.new("straehnen"); me2.from_pydata(orte, [], streifen); me2.update()
farben2 = farbe_aus_vorlage(np.array(orte), np.array(normalen)) * np.array(ton)[:, None]
me2.color_attributes.new("vorlage", "FLOAT_COLOR", "POINT").data.foreach_set("color", np.c_[farben2, np.ones(len(orte))].astype(np.float32).ravel())
me2.materials.append(m)
straehnen = bpy.data.objects.new("straehnen", me2); bpy.context.scene.collection.objects.link(straehnen)
print("STRAEHNEN %d, Dreiecke %d" % (s_ + 1, 2 * len(streifen)))
HAARTEILE.append(straehnen)
