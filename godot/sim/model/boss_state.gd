class_name BossState
extends RefCounted
## Stato di un boss: fase, attacco in corso e tempi. Il comportamento viene tutto da GameData.BOSSES[id].

var id := "organaro"
## Fase corrente, da 1.
var phase := 1
## Attacco in corso ("" = nessuno).
var attack := ""
## Tick trascorsi nell'attacco in corso.
var at := 0
## Tick alla prossima scelta di attacco.
var next := 80
var last := ""
var transition := 0
var angle := 0.0
var aim_x := 0.0
var aim_y := 1.0
## Bersaglio a terra (balzo) o ripetizione in corso (cariche).
var tx := 0.0
var ty := 0.0
var rep := 0
var hit := false
## Movimento: strada fatta sul percorso della fase (px), pozza verso cui sta andando (canali del battistero) e posto
## in cui era all'ultimo cambio di fase (dove resta il leggio del Corale).
var roam := 0.0
## Raggio rotante in corso (per il disegno): {ang, len, on} o null.
var beam: Variant = null
## Proiettili in orbita attorno al boss, in attesa di partire.
var orbit: Array = []
## Varco del muro (y) e lato da cui parte.
var gap_y := 0.0
var side := 1
## Boss rifatti in Godot (def.gd): posizione nel ciclo della fase, attacco legato in arrivo (combo),
## tick di sfinimento dopo un attacco pesante, forma da disegnare e stanza al buio.
var slot := 0
var chain := ""
var spent := 0
var form := 1
var dark := false
## Acquasantiera: pozze benedette visibili (fase 2), riflessi nella stanza (fase 3) e gocce della Scia in attesa
## di schizzare ({x, y, t, ax, ay, speed, damage, look}).
var pools_on := false
var shine := false
var trail: Array = []
## Corale: stalli del coro in scena (fase 2) e rigo inciso sul pavimento (fase 3).
var stalls_on := false
var staff_on := false
## Sagrestano: chiavi lasciate dal mazzo, in attesa di partire ({pr, at, speed}).
var keys: Array = []
## Cantoria: il lamento del soprano caduto (fase 2).
var lament_on := false
var lament_x := 0.0
var lament_y := 0.0
var lament_t0 := 0

## Ottonaio (sim/ottonaio.gd): canne in arrivo ({x, y, at, out}), ordine di nascita, turno del canone (ultima che ha
## suonato, tick della prossima salva, fermo durante Tempra e scala), canne accordate nell'attacco, inizio dei canali (-1 = vuoti).
var sow: Array = []
## Tromba che sa smettere (sim/trophies.gd): piegato e non ancora toccato; tick in cui è stato risparmiato (-1 = mai).
var sparing := false
var spared := -1
var cane_seq := 0
var canon_last := 0
var canon_at := 0
var canon_hold := false
var tuned_n := 0
var channels_t0 := -1

## Trombettiere (sim/trombettiere.gd): corse che le reclute devono ripetere ({at, wait, dx, dy, ticks, speed, damage}), getti
## che rimbalzano ({pts, t0, at, act, damage, hit}), note accordate in volo, e il fiato: sta soffiando, glielo hanno spezzato.
var orders: Array = []
var jets: Array = []
var shots: Array = []
var blowing := false
var broke := false

## Ventilabro (sim/ventilabro.gd): vento dalla bocca in px/s (negativo tira), respiro corto in corso, valvole a terra
## ({x, y, t0, at, v}), valvole inghiottite (angolo da cui usciranno), note da restituire ({pipe, x, t0, at, n, friendly, sent}),
## tick dei prossimi getti dagli squarci (0 = fermi) e loro turno, riparo dell'Apnea ({x, y, r, t0, at, blast, ob}) e l'ultimo usato.
var wind := 0.0
var gusty := false
var valves: Array = []
var eaten: Array = []
var returns: Array = []
var rips_at := 0
var rip_n := 0
var shelter := {}
var shelter_last := -1

## Timpanista (sim/timpanista.gd): colpi in arrivo o in corso ({side, t0, at, damage, tuned, hit}), onde da terra ({x, y, r,
## damage, hit, seen}), sequenza (-1 sinistra, 1 destra, 0 terra) e tick del suo primo colpo, smorzate nella sequenza e in
## tutto per lato, timpano sfondato (0 nessuno), onde già parate da ogni caldaia, e la pausa di cui ha paura.
var strikes: Array = []
var pulses: Array = []
var seq: Array = []
var seq_at := 0
var damped := 0
var damps := [0, 0]
var torn := 0
var boil := [0, 0]
var pause := false

## Fanfara (sim/fanfara.gd): posto sulla strada (px; in fase 3 radianti), verso, gesto in corso, dove è stata negli ultimi due
## battiti ([x, y, versoX, versoY, gesto]), corse ({x0, y0, dx, dy, len, t0, at, end, speed, damage, hit, hit2, echo}), ventagli
## che la seconda fila deve rifare, muri annunciati ({y, gap, side, t0, at}), strumenti a terra che si rialzano, tick
## d'ascolto rimasti e ciclo in cui si è già fermata ad ascoltare.
var road := 0.0
var head := [1.0, 0.0]
var act := 0
var trace: Array = []
var runs: Array = []
var fans: Array = []
var walls: Array = []
var calls: Array = []
var listen := 0
var heard := -1
## Gran Bibliotecario (sim/bibliotecario.gd): cerchi di silenzio suoi, tick senza parole rimasti, Voce puntata, il libro
## (bersaglio in w.enemies), quando è comparso, su quale banco, quanti colpi ha preso e la Voce che chiude (-1: il sigillo),
## righe di parole ({gaps, gap, t0, at, echo, ...}), lampada in giro ({from, to, ang, half, on}) e cassetti aperti (x).
var circles: Array = []
var mute := 0
var pick := -1
var book: Enemy = null
var book_at := 0
var desk := 0
var book_hits := 0
var book_hp := 0.0
var book_last := -99
var taken := -1
var rows: Array = []
var lamp := {}
var opened: Array = []
## Rilegatore (sim/rilegatore.gd): punti piantati ([x, y], il filo va dall'uno all'altro), nodi, quanti angoli (o tirate del
## Cucito stretto) ha già chiuso, lunghezza della carica in arrivo, fili grandi (angoli, in ordine) e giri di filo addosso.
var stitches: Array = []
var knots: Array = []
var pulled := 0
var run_len := 0.0
var spokes: Array = []
var wraps := 0
## Palinsesto (sim/palinsesto.gd): tratti dell'ultimo attacco (restano a terra, sbiaditi), fascia raschiata [y0, y1], note da
## leggere ({x, y, got, n}), se lo hai appena letto, coppia di Due stesure e verso della canzone in arrivo, file di note in
## volo ({x, y, at, prs, ...}) e note d'oro rimaste sul pavimento ({x, y, verse, n, t}).
var strokes: Array = []
var band: Array = []
var reads: Array = []
var read := false
var draft := 0
var verse := 0
var song: Array = []
var inked: Array = []
## Amanuense (sim/amanuense.gd): colpi visti nell'osservazione, disegni a terra ({shape, x, y, dx, dy, fire, done, ...}), la nota
## che manca ({n, at}) e perché è fermo: macchiato o col verso intero (true), oppure l'ha scordata (false).
var blows: Array = []
var sketches: Array = []
var missing := {}
var stained := false
## Quante volte gli hai dato la nota che gli manca; andandosene ha lasciato la penna a te.
var given := 0
var pen := false
## Indice (sim/indice.gd): riquadro in cui sta (-1 = da decidere) e tick dell'ultimo salto, lettere scritte (-1 = elenco chiuso)
## e tick da cui se ne può cancellare un'altra, tappe del Rimando o della lettura, dove si è piantata la mano ({x, y, dx, dy}),
## perché è fermo ("incastrato", "senza_voce", "stanco", "si_contraddice", "condanna") e dove sei passato negli ultimi tick.
var tile := -1
var hop_at := -99
var letters := -1
var erased_at := 0
var cards: Array = []
var stuck := {}
var outcome := ""
var steps: Array = []
## Campanone (sim/campanone.gd): angolo e lunghezza della corda, battaglio a terra (bersaglio in w.enemies), da quando e per quanto,
## colpi presi, il suo volo di ritorno (tick di partenza, -1 = no; da dove; rimandato da te?) e quanto la stordisce; curva della
## rotolata (un punto per pixel), a che punto è e quando è cominciata, e ciclo in cui si è già incastrata.
var swing := 0.0
var rope := 62.0
var tongue: Enemy = null
var tongue_at := 0
var tongue_hold := 0
var tongue_hits := 0
var tongue_hp := 0.0
var tongue_last := -99
var fly_at := -1
var fly_from := Vector2.ZERO
var sent := false
var stun := 0
var path := PackedVector2Array()
var path_i := 0
var path_at := 0
var caught := -1
## Contrappeso (sim/contrappeso.gd): dov'eri un tick fa, lunghezza della catena adesso, pilastro in cui si è impigliata (INF = no),
## zona a terra che lo segue. Usa anche path (la strada dell'Oscillazione), path_at (quando ha toccato il muro) e caught.
var was := Vector2.INF
var leash := 120.0
var snag := Vector2.INF
var mark := {}
## Carillonista (sim/carillonista.gd): il Motivo (lastre in ordine), lastre che vibrano ({p, t, h, done}), risposte date, e il
## saltello: a che punto del battito è, quanto si sposta a tick, da dove è partito il salto. Usa anche mark, rep e outcome.
var tune: Array = []
var rung: Array = []
var answers := 0
var hop_t := 0
var hop_by := Vector2.ZERO
var hop_from := Vector2.ZERO
## Orologio Rovescio (sim/orologio.gd): gli aghi ({from, list: [partenza, angolo, strada], speed, legs, hold, n, damage, back}),
## le orme lasciate all'andata ({c, at, got}), le lancette del pavimento, la corsa in atto, lo spicchio libero di Tredici e l'ora
## verso cui si sposta. Usa anche hop_t, hop_from, answers (orme ricalcate), rep e outcome.
var flow := {}
var prints: Array = []
var hands: Array = []
var rush := {}
var thirteen := {}
var hour := 0
## Scampanio (sim/scampanio.gd): l'ordine in cui suonano le corsie, le file del Giro in corso ({row, swap}), i rintocchi ({at, lane,
## warn, row, done, mine}), da quanti tick stai sotto ogni corda, le corde già tirate, la striscia del Barcollo. Usa anche roam,
## answers (corde tirate nel Rumore, per il Richiamo) e outcome.
var order: Array = []
var bell_rows: Array = []
var bell_hits: Array = []
var hold: Array = []
var pulls: Array = []
var lean := {}
## Silenzio (sim/silenzio.gd): le linee in campo ({kind: bar, crown, swell, reeds; n: tick, negativo = avviso; ...}), la pausa del
## Punto coronato, dove riposa la nota fra una passata e l'altra, l'Ombra e le sue righe. Usa anche answers, rep, tile e outcome.
var lines: Array = []
var halt := 0
var rest := {"vert": false, "side": 0}
var shade := {}
var rays: Array = []
## Prima Voce (sim/prima_voce.gd): i segni dei colpi suoi e delle sue Voci ({kind, n: tick, negativo = avviso, who, ...}), dov'è stata
## negli ultimi tick (da lì le sue Voci), la nota accesa ({at, n, dim, lit, spent, foe}), quanti Strumenti ha già suonato, i posti
## delle sue Voci quando cantano una parte loro e quanto ci sono arrivate, da quanti tick rifà la tua strada, chi tiene il raggio
## che sta cercando. Usa anche trace, act, angle, hop_from, order, rep, answers e outcome.
var cues: Array = []
var lit := {}
var part := 0
var seats: Array = []
var seat_k := 0.0
var follow := -999
var beat_aim := false
var beam_who := 0
## Ultimo tick in cui si è mossa: se resta stordita, tutti i suoi tempi slittano di altrettanto.
var seen := -1


func _init(boss_id := "organaro") -> void:
	id = boss_id


func def() -> Dictionary:
	return GameData.BOSSES[id]
