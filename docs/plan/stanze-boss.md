# Stanze dedicate dei boss (Navata)

Ogni boss e mini-boss della Navata ha la sua stanza, `boss_<id>`, costruita attorno a lui. Per ora solo il primo livello: gli altri biomi usano ancora la stanza comune (`bossRoom`).

## Regola del movimento

**Come si muove un boss lo decidono la sua storia e ciò che rappresenta.** Chi è legato a un oggetto sta fermo finché non se ne stacca; chi è libero gira per la stanza.

| Boss | Stanza | Legato | Libero |
| --- | --- | --- | --- |
| Organaro | cattedrale: l'organo riempie la parete, condotti e grate nel pavimento | fase 1: scorre sulla panca solo lungo la tastiera | fasi 2–3: galleggia |
| Acquasantiera | battistero: conchiglia, gradini, quattro vasche e canali | fase 1: ferma nel fonte; fase 2: si sposta solo col Tuffo | fase 3: l'acqua scivola ovunque |
| Corale | coro: stalli, rigo intarsiato alle altezze delle corsie, pedana del leggio | fase 1: il libro è sul leggio | fasi 2–3: vola |
| Sagrestano | sacrestia: armadi, chiavi, guide della Serrata a x 165 e 315 | mai | cammina, ti raggiunge e ti gira attorno |
| Cantoria | navata con lo squarcio da cui si è staccata la tribuna | mai | vola per tutta la stanza |

I tipi di `move` sono descritti sopra `_idle_move` in `sim/boss_sys.gd`. `DRIFT` dice quanto ci si muove durante un attacco. `flies` in `bosses_gd.json`: passa sopra arredi e acqua.

## Com'è fatto

- **Arte**: `art/aseprite/navata_boss_rooms.lua` dipinge fondali 480×270 e strati (`_lit`, bocche dell'organo accese; `_water`, canali pieni) in `godot/assets/env/`.
- **Dati**: `room` in `bosses_gd.json`, template in `rooms_gd.json`. Le misure dei fondali (rotaia, vasche, stalli, guide) sono quelle dei dati: se cambiano gli uni vanno cambiati gli altri.
- **`block`**: mobile già dipinto nel fondale; ferma chi cammina, non i colpi.
- **Vista**: `NavataEnv.backdrop()`; canali e canne in `boss_view.gd`.
- **Test**: `test_stanza_dedicata` e `test_movimento_secondo_il_boss` in `test_bosses.gd`.
