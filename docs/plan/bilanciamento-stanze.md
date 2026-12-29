# Bilanciamento di oggetti, Forme e stanze

Richiesta dell'utente (2026-12-22): troppi oggetti e troppe Forme per run, il gioco diventa facile. Le stanze vanno
ripensate, con varietà e segreti in stile Isaac ma a tema. Obiettivo: circa **24 oggetti e 1–2 Forme** per run vinta.

## Fase 1 — il taglio (fatta, 2026-12-22)

| Cosa | Prima | Adesso |
|---|---|---|
| Combattimento normale | Timbro 28, reliquia 28, Note 20, cura 15, Partitura 9 | Note 46, cura 21, Partitura 16, chiave 13, reliquia 4 |
| Élite e maledetta | come sopra | reliquia 45, Note 30, Partitura 25 |
| Porte del Timbro | in ogni bioma | tolte (resta la stanza iniziale del primo bioma) |
| Stanza iniziale | un oggetto in ogni bioma | oggetto solo nel primo; poi Note |
| Bottega | 3 reliquie | 2 (la seconda è il banco del Timbro) |
| Prezzo delle reliquie | 55 / 95 / 150 | 75 / 125 / 200 |
| Anticamera | come la Bottega | solo cura e chiavi, più la fonte |
| Segreta | 35% dei combattimenti, sempre una reliquia | 35%, al più una per bioma; 60% reliquia, 40% Note e una chiave |
| Evento "?" | a chiave, al più 3 per bioma | senza chiave, al più 2 |
| Forme | senza limite | al più 2 per run (`FORM_MAX` in `relics.json`), sempre a 3 oggetti |
| Note di ricompensa | 30 + 4 per profondità | 20 + 2 per profondità |

Costanti in `sim/run/map_gen.gd` (pesi), `data/json/economy.json` (prezzi e Note), `data/json/relics.json` (Forme).

### Misure (bot, seed SIM0–SIM23, senza contare le Dissonanze)

| | Oggetti | Forme | Vittorie |
|---|---|---|---|
| Prima, run vinte | 59 | 5,9 | 15 su 24 |
| Adesso, bot normale | 9,7 (muore prima) | 0,3 | 0 su 24 |
| Adesso, bot che non muore, run finite (19 su 24) | **23** | **1,5** | — |
| Prova: vita di nemici e boss al 75% | — | — | 2 su 24 |
| Prova: vita di nemici e boss al 55% | — | — | 5 su 24 |

Le due prove sulla vita **non sono nel gioco**. Cinque run del bot che non muore si fermano nel Silenzio, senza finire.

## Fase 2 — obiettivo e ricalibrazione dei nemici (fatta, 2026-12-22)

### Quale percentuale di vittorie

Dati per run (Mega Crit, maggio 2026, 240 milioni di run di Slay the Spire 2): 25% in tutto, 16% alla difficoltà base;
9% alla base nel primo Slay the Spire. È l'unica fonte ufficiale trovata con vittorie per run. Le percentuali dei
traguardi Steam (Hades: 46,5% ha completato una fuga; Risk of Rain 2: 52,1% ha finito il gioco) contano i giocatori che
ci sono riusciti almeno una volta, non le run.

**Obiettivo: 20–25% di run vinte alla difficoltà base.** Con il 20% costante la prima vittoria arriva in mediana entro
4 run e nel 90% dei casi entro 11. È una scelta di progetto, non una regola del genere. Chi è esperto vincerà di più: per
lui c'è il Contrappunto. Il bot fa da giocatore medio **per ipotesi**: va corretto con le run di persone vere.

### Curva

`data/json/difficulty.json`, applicata in `EnemySys.create`. I danni dei nemici non cambiano (fino alla fase 3).

| | Navata | Canneto | Biblioteca | Campanile | Silenzio |
|---|---|---|---|---|---|
| Vita dei nemici (`enemyHpByBiome`) | ×1,05 | ×1 | ×1,35 | ×0,55 | ×1 |
| Vita di boss e mini-boss (`bossHpByBiome`) | ×0,8 | ×0,7 | ×0,9 | ×0,5 | ×0,4 |
| Morti del bot fra chi ci arriva | 19% | 28% | 25% | 31% | 25% |

Crescita della vita per stanza (`hpPerLayer`): da 10% a 5%.

**Misura finale:** 21 vittorie su 96 (22%; intervallo al 95%: 15–31%), seed SIM400–SIM495, mai usati per tarare. Nelle run
vinte 22,5 oggetti, 1,6 Forme, circa 15 minuti. Una run si è fermata perché il bot non raggiunge l'ultimo Copista.

Con 24 run l'incertezza è di circa ±16 punti: per confrontare due curve ne servono almeno 96.

## Fase 3 — Reliquiario e segrete variabili (fatta, 2026-12-22)

**Reliquiario** (`reliquary`): tre teche, se ne apre una e le altre si chiudono. Una teca è del Timbro di cui hai più
oggetti e non ancora la Forma. Nome ed effetto si leggono avvicinandosi. È offerto una volta per bioma, dalla scelta 2–4 in
poi (`RELIQUARY_FROM`); se lo scarti sparisce. Senza chiave nel primo bioma, a chiave dagli altri: se la porta chiusa
fosse l'unica uscita aspetta la stanza dopo, e all'ultima scelta si apre senza chiave.

**Segrete** (sempre al più una per bioma, `SECRET_WEIGHTS`):

| Contenuto | Peso | Cosa c'è |
|---|---|---|
| Tesoro | 40 | reliquia almeno rara (30% unica) e Note |
| Note e chiave | 25 | due mucchi di Note e una chiave |
| Agguato | 20 | 2–3 élite; la crepa si chiude finché non sono sconfitte, poi reliquia e Note |
| Frammento di storia | 15 | un foglio (8 testi, 2 per bioma, in `fragments.json`): lo tieni (una Partitura) o lo bruci (30 Note) |

**Bilanciamento.** Il Reliquiario prende il posto di altre stanze: gli oggetti restano circa 23 senza togliere altro. Le
vittorie però salivano al 32–35%, e la sola vita dei nemici non bastava a riportarle giù. I danni dei nemici non crescevano
con i biomi: ora sì, poco (`damageByBiome`, pericoli della stanza compresi). **Questi numeri sostituiscono quelli della fase 2.**

| | Navata | Canneto | Biblioteca | Campanile | Silenzio |
|---|---|---|---|---|---|
| Danni subiti | ×1,1 | ×1,15 | ×1,35 | ×1 | ×1 |
| Vita dei nemici | ×1,1 | ×1,1 | ×1,5 | ×0,6 | ×1,1 |
| Vita di boss e mini-boss | ×0,85 | ×0,75 | ×1 | ×0,55 | ×0,4 |
| Morti del bot fra chi ci arriva | 21% | 31% | 17% | 28% | 18% |

**Misura finale:** 50 vittorie su 192 (26%; intervallo al 95%: 20–33%), seed SIM800–SIM991. Nelle run vinte 23,3 oggetti e
2,0 Forme (il massimo), circa 13 minuti. 96 run non bastano: due gruppi con la stessa curva o quasi hanno dato 25% e 15%.

Prove a schermo: `room=reliquary`, `room=secret segreta=relic|notes|ambush|lore`.

## Fase 4 — Offertorio (fatta, 2026-12-22)

**Offertorio** (`offering`): una cassetta dove spendere le Note. Ogni offerta costa di più e dà sempre qualcosa. Appare
dalla terza scelta, al più una volta per bioma, senza chiave; se la scarti sparisce. Valori in `economy.json` (`offering…`).

- **Prezzo:** 25, poi +15 a ogni offerta; +50% per ogni bioma dopo il primo (Campanile: 63, 100, 138…).
- **Reliquia:** 5% alla prima offerta, +5% a ognuna, certa all'ottava. Poi la cassetta è piena.
- **Altrimenti:** 20 di vita (55), una chiave (25) o una Partitura (20). A vita piena niente cure, solo le altre due.
- L'esito dipende dal seed della stanza e dal numero dell'offerta: uscire o ricaricare non lo cambia.

**Misura:** 48 vittorie su 192 (25%; intervallo al 95%: 19–32%), seed SIM1200–SIM1391. Morti per bioma 26/23/22/26/22%.
Nelle run vinte 22,5 oggetti, 2,0 Forme, 1,9 Offertori. Le Note avanzate scendono da circa 1390 a 895. La curva dei nemici
non è cambiata. Prova a schermo: `room=offering notes=400`.

**Stanze scartate** (2026-12-22): ogni stanza scartata sparisce per il bioma, ora anche élite e maledetta. Resta sempre
offribile solo il combattimento normale. Una stanza visitata può tornare entro i suoi limiti (evento: due; élite e maledetta
senza limite). Misura su SIM1400–SIM1591: 51 vittorie su 192 (27%; 21–33%), 21,8 oggetti, circa 800 Note avanzate.

## Boss del Canneto (2026-12-28)

Coi boss rifatti il bot vinceva il 15% delle run e moriva nel 64% dei casi arrivato al Canneto. Due cause diverse:

**1. Il bot non vedeva gli attacchi.** Per i boss del Campanile sapeva schivare, per quelli del Canneto no: quelle morti misuravano lui, non il gioco.
Ora `away`/`hurry` di Trombettiere, Timpanista, Fanfara e Ottonaio leggono gli stessi avvisi di chi gioca, con 14 tick di ritardo
(`Trombettiere.REACT`). Non accorda le canne e non smorza i timpani.

**2. La Fanfara era davvero troppo dura**: anche schivando uccideva nel 55–65% degli scontri, perché ventagli, muri, canne e corse si sommano.
È l'unico boss cambiato: vita 28000 → 22000, note piccole 10 → 8, onda 14 → 12, canne ogni 8 battiti invece di 4.

| Morti per scontro | Prima | Bot che schiva | Verifica finale |
|---|---|---|---|
| Timpanista | 84% | 20% | 10% |
| Fanfara | 76% | 62% | 33% |
| Trombettiere | 63% | 7% | 4% |
| Ottonaio | 29% | 33% (13% da quando vede *Canne vive*) | 20% |
| Ventilabro | 4% | 2% | 8% |

**Verifica** su 288 seed mai usati per tarare (SIM5000–SIM5287), 50–60 scontri per boss: morti per bioma 30/31/31/29%, **65 vittorie (23%; 18–28%)**.
È vicino al 26% della fase 3. Prima: 384 seed (SIM3000–SIM3383).

**Restano da guardare:** il Rilegatore (Biblioteca, 45%: *Punto* fa il 62% dei danni) e il Sagrestano (Navata, 23%). Per quelli non si sa ancora se sia
il bot che non vede il colpo. Il Trombettiere, al 4%, per un giocatore attento può risultare facile: da confermare giocando.

Per rifare le misure: `-s res://tools/scontri.gd -- runs=6 from=5000 [fino=1] [semi=3,8]`, una riga per scontro con vita, durata e danni per attacco.

## Da fare

1. **Difficoltà:** confrontare il 27% del bot con run di giocatori veri. Rifare la misura dopo ogni stanza nuova.
2. **Note:** ne avanzano ancora circa 900, anche perché nel Silenzio non c'è dove spenderle. Restano: meno Note dai nemici
   negli ultimi biomi, o qualcosa da comprare prima del finale.
3. **Altre stanze:** Prova del Coro, Fonderia delle Campane, Sala del Metronomo, Confessionale,
   La Nota Mancante; Fonte con la scelta fra cura e togliere una Dissonanza.
