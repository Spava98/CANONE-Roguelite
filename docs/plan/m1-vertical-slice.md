# M1 — Vertical slice: la Navata Allagata

## Obiettivo

Trasformare la sandbox di M0 in una run vera: un bioma completo dall'ingresso al boss, in 10–12 minuti, con build che cambiano da una run all'altra. Riferimento: piano generale §3, §4 e §7 (riga M1).

**Criteri di accettazione della milestone**
- Una run va dall'ingresso al boss in 10–12 minuti e finisce con vittoria o morte, poi si riparte.
- Stesso seed → stessa mappa, stesse porte, stesse ricompense offerte, a prescindere da come gioca il giocatore (test automatico).
- Due run consecutive con seed diversi producono build riconoscibilmente diverse.
- Il feel approvato in M0 non peggiora: nessun parametro di `src/game/tuning.ts` cambia senza motivo.

**Fuori scope per M1** (arrivano in M2+): Fusioni, Dissonanze, Partiture e Fiato, parata del Diapason, elite, eventi, stanze segrete, hub e meta-progressione, altri Strumenti.

**Vincoli da M0**
- La simulazione resta deterministica e senza rendering né audio (`src/game/sim`); niente `Math.random` nella sim.
- I contenuti vanno in `src/data/`, i testi in `src/data/i18n/` in italiano e inglese.
- Ogni stream RNG ha un compito: `map` per la mappa, `loot` per ricompense e negozio, `spawn` per le ondate, `combat` per il combattimento.

---

## Step 1 — Bus degli eventi ed effetti delle build

Introdurre il bus degli eventi di combattimento (`onHit`, `onKill`, `onDash`, `onEchoAct`, `onChord`, `onDamageTaken`, `onRoomClear`) e una libreria di effetti riutilizzabili (esplosione, proiettile extra, applica stato, cura, modificatore di statistica). Gli effetti possono emettere eventi a loro volta: coefficiente di proc e profondità massima impediscono i loop.

Accettazione: una catena uccisione → esplosione → uccisione si ferma al limite di profondità; le statistiche del giocatore (danno, velocità, ricarica dello scatto, ritardo delle Voci) passano da modificatori; i test di determinismo restano verdi.
Fuori scope: Fusioni e Dissonanze.

## Step 2 — Stati Bruciatura e Carica

Aggiungere un sistema di stati sui nemici, con le prime due voci: Bruciatura (danno nel tempo che si accumula) e Carica (alla terza carica il fulmine salta su un nemico vicino). Sono la base dei due Timbri di M1.

Accettazione: gli stati scadono e si accumulano secondo i dati; l'icona dello stato è visibile sul nemico; un nemico ucciso dagli stati emette `onKill`.

## Step 3 — Generatore della mappa del bioma

Generare dal seed la mappa della Navata Allagata: 9–11 stanze in sequenza a scelta di percorso, con 2–3 porte per stanza che mostrano il tipo di ricompensa (reliquia, dono di Timbro, Note, cura, negozio), una stanza di respiro ogni 3–4 e la stanza del boss in fondo. Usa solo lo stream `map`.

Accettazione: stesso seed → stesso grafo (test sull'hash); ogni mappa ha almeno un percorso per il boss e almeno un negozio; seed diversi danno mappe diverse.

## Step 4 — Stanze procedurali e direttore degli spawn

Sostituire l'arena fissa con 12 template di stanza (disposizione di colonne, pozze, zone di corrente) più varianti da seed, un direttore che compone le ondate di ogni stanza da un budget che cresce con la profondità, porte che si aprono a stanza ripulita e transizioni tra stanze. Le Voci non ripetono la stanza precedente (`Recorder.reset`).

Accettazione: ogni stanza si ripulisce e apre le porte; nessun nemico nasce dentro un ostacolo o addosso al giocatore; entrando in una stanza le Voci ripartono da zero.

## Step 5 — Meccanica del bioma: correnti e onde

Dare alla Navata Allagata la sua meccanica: zone di corrente che spingono giocatore, Voci, nemici e proiettili, e onde telegrafate che attraversano la stanza. Le correnti cambiano il modo di usare le Voci (l'eco ripete la posizione, non la spinta).

Accettazione: la corrente si vede sul pavimento e sposta tutte le entità in modo deterministico; ogni onda ha un telegrafo di almeno 350 ms; i test di determinismo restano verdi.

## Step 6 — Tre nuovi nemici del bioma

Aggiungere tre nemici per arrivare a sette nel bioma: uno spawner (evoca Sordine finché non viene ucciso), un nemico che si immerge nelle pozze e riemerge sotto il giocatore, e uno che sfrutta le correnti per caricare. Solo dati più eventuali nuovi tipi di IA.

Accettazione: ogni nemico ha un telegrafo di almeno 350 ms e un ruolo distinto; il direttore li usa da profondità diverse; nomi in italiano e inglese.

## Step 7 — 30 reliquie

Scrivere 30 reliquie come dati che compongono gli effetti dello Step 1: 16 comuni, 10 rare, 4 leggendarie, di cui almeno 10 che cambiano il modo di giocare (non solo +X%), molte legate alle Voci e agli Accordi. Raccolta con nome e descrizione, pool estratto dallo stream `loot`, inventario visibile nell'HUD.

Accettazione: un test valida ogni reliquia (effetti esistenti, testi in entrambe le lingue); almeno 10 reliquie hanno un effetto condizionale o che cambia regole; due seed diversi offrono set di reliquie diversi.

## Step 8 — Timbri Ottoni e Organo

Aggiungere i primi due Timbri: Ottoni (fuoco, Bruciatura) e Organo (fulmine, Carica), circa 8 doni ciascuno, che si applicano ad attacco, scatto, Voce o Accordo. Ricompensa con scelta 1 su 3 e rarità; un dono già preso può salire di livello.

Accettazione: la scelta 1 su 3 è deterministica per seed; ogni dono modifica uno slot preciso (attacco, scatto, Voce, Accordo); prendere doni di entrambi i Timbri nella stessa run funziona.

## Step 9 — Note, negozio e fonte

Introdurre la valuta di run (Note) che cade dai nemici e dalle ricompense, il negozio (3–4 offerte tra reliquie, doni e cura, con un rilancio a pagamento) e la fonte che cura. Prezzi e offerte vengono dallo stream `loot`.

Accettazione: le offerte del negozio sono le stesse per lo stesso seed; non si compra senza Note sufficienti; le Note sono visibili nell'HUD.

## Step 10 — Boss: l'Organaro Annegato

Creare il boss del bioma con 2 fasi: almeno 4 attacchi telegrafati in fase 1, una transizione con rallentatore e cambio della stanza (si allaga, le correnti cambiano), almeno 2 attacchi nuovi in fase 2. Barra della vita del boss con nome.

Accettazione: ogni attacco ha un telegrafo leggibile di almeno 350 ms; la fase 2 parte al 50% della vita; un test headless porta il boss alla fase 2 e lo sconfigge senza errori (la prova con il bot completo è nello Step 12).

## Step 11 — Ciclo completo della run

Collegare tutto: schermata iniziale con campo seed, run, vittoria o morte, riepilogo (seed, reliquie e doni presi, uccisioni, Accordi, tempo), riprova con lo stesso seed o nuovo seed. Il codice seed si copia con un tasto.

Accettazione: si può fare titolo → run → riepilogo → nuova run senza ricaricare la pagina; il seed inserito a mano riproduce la stessa mappa; tutti i testi sono in italiano e inglese.

## Step 12 — Simulazione headless e test di riproducibilità

Implementare lo script `npm run sim` che fa giocare N run al bot di `src/tools/bot.ts` (esteso per scegliere porte, ricompense e negozio) e riporta crash, durata media, profondità raggiunta e frequenza di scelta delle reliquie. Aggiungere il test "stesso seed → stessa mappa e stesse ricompense offerte anche con input diversi".

Accettazione: 200 run senza crash né loop infiniti; il test di riproducibilità con due bot diversi sullo stesso seed passa; il report gira in meno di un minuto; il bot batte il boss in una parte delle run con una build media.

## Step 13 — Revisione e playtest della milestone

Revisione del codice di M1 e playtest umano con i criteri di accettazione della milestone; giro di bilanciamento sui numeri del report dello Step 12.

Accettazione: i criteri di accettazione della milestone sono tutti verificati; i problemi trovati sono corretti o messi in lista per M2.
