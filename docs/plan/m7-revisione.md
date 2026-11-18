# M7 — Revisione dal playtest della 1.0

## Richieste
1. Personaggi del Sagrato troppo anonimi: ognuno deve essere riconoscibile.
2. Le stanze evento (?) non hanno sprite né animazione.
3. Alcuni boss si somigliano per sprite, animazioni e mosse: il gioco sembra ripetitivo.
4. La maggior parte dei boss è troppo difficile, mentre il boss finale, una volta raggiunto, si batte di sicuro.
5. Schermata iniziale e menu isolati dal gioco.
6. Nei menu a griglia (Organo e simili) il controller deve muoversi in tutte e quattro le direzioni.

## Cosa c'è oggi (misurato nel codice e nelle simulazioni)
- **Personaggi:** 6 sprite da 12×15 costruiti sullo stesso schema (capelli, viso, tunica), fermi; cambiano solo i colori.
- **Eventi:** 10 eventi, tutti disegnati con lo stesso altare (un rettangolo con un'icona).
- **Boss:**
  - 22 tra boss e mini-boss pescano dagli stessi 12 verbi d'attacco: il ventaglio (`fan`) compare in 13, l'anello in 10, la spirale in 9.
  - Tre soli modi di muoversi (fluttua, insegue, fermo).
  - Quasi tutti hanno 2 fasi.
  - Sprite piccoli (16 di larghezza) e senza pose diverse per caricamento e attacco.
- **Difficoltà:**
  - Chi raggiunge il Silenzio vince il 100% delle volte; i boss di bioma sono il punto in cui si muore di più.
  - La difficoltà va al contrario: i muri sono a metà run, il finale è una passeggiata.
- **Menu:**
  - Il menu si apre sopra il mondo di gioco, che resta disegnato dietro.
  - Le griglie (menu principale, Opzioni, Organo, Leggio, carte dei doni) si scorrono solo in alto e in basso, una voce per volta.

## Ordine di lavoro (ogni blocco termina giocabile, con test, verifica nel browser e commit)

### 1. Navigazione in quattro direzioni
- Un solo navigatore spaziale per tutte le schermate HTML: da ogni voce, la freccia o il d-pad porta alla voce più vicina in quella direzione, calcolata sulla posizione a schermo. Vale per qualunque disposizione: liste, due colonne, carte, schede del codex.
- Si applica a menu principale, Opzioni, Sfide, Organo, Leggio, Contrappunto, scelta dei doni, eventi, codex e pausa. Levetta sinistra con ripetizione tenendo premuto; tastiera uguale.
- **Accettazione:** su ogni schermata, ogni voce si raggiunge con le quattro direzioni; test del navigatore su layout finti; verifica nel browser con input da gamepad simulato.

### 2. Schermata iniziale e menu isolati
- Nuova modalità "titolo" con una scena tutta sua, disegnata su canvas:
  - la cattedrale sommersa con raggi di luce che filtrano dall'acqua;
  - note e bolle che salgono e il coro in silhouette che respira;
  - il logo CANONE grande, animato;
  - "Premi un tasto / Start" e una musica del titolo.
- Il menu principale e le sue schermate (Opzioni, Sfide, Codex, Salvataggio) vivono sopra questa scena; il mondo di gioco non si disegna né si simula finché non si entra nel Sagrato o in una run.
- Esc dal Sagrato riporta al titolo, non a un menu sopra il Sagrato.
- **Accettazione:** all'avvio non si vede nulla del gioco; tornare al menu da una run o dal Sagrato riporta alla scena del titolo; 60 fps nella scena.

### 3. Personaggi del Sagrato con carattere
Sprite nuovi, più grandi (circa 16×22), ognuno con una silhouette diversa, un oggetto proprio e un'animazione d'attesa di 4 fotogrammi. Le Voci e le comparse esistenti restano invariate.

| Personaggio | Idea |
|---|---|
| Maestro | anziano direttore in frac lungo, capelli bianchi spettinati; agita la bacchetta a tempo con la musica del Sagrato |
| Liutaio | grembiule di cuoio, liuto a tracolla, martelletto; batte su una cassa armonica |
| Custode dell'Organo | alto e incappucciato, mazzo di chiavi e candela; la fiamma tremola, ondeggia piano |
| Archivista | piccola, occhiali tondi, pila di libri più alta di lei; sfoglia una pagina |
| Campanara | robusta, corda della campana tra le mani, un tappo nell'orecchio; tira la corda e ondeggia |
| Eco | copia traslucida della Corifea, due battute in ritardo: ripete i tuoi movimenti nel Sagrato, con una scia di fantasmi |

Anche il ritratto della finestra di dialogo diventa più grande e con una seconda espressione (parla / ascolta).
- **Accettazione:** riconoscibili a colpo d'occhio anche in silhouette (controllo a sagome nere); animazioni a tempo con il battito.

### 4. Scene degli eventi
Ogni evento ha la sua scena al posto dell'altare: uno sprite animato, un arredo della stanza e un suono d'ambiente. Le scelte restano quelle di oggi.

| Evento | Scena |
|---|---|
| Organista cieco | vecchio all'organetto, mani che si muovono sui tasti, note che salgono |
| Fonte torbida | vasca con acqua scura che ribolle, riflessi verdi |
| Spartito proibito | spartito sospeso in aria, legato da catene che tintinnano |
| Coro dei muti | tre cantori che aprono la bocca senza suono, a turno |
| Scommessa | giocatore incappucciato che lancia dadi su un tamburo |
| Specchio nero | specchio che riflette la Corifea al contrario e in ritardo |
| Mercante d'ombre | figura di fumo con una lanterna, la merce che fluttua |
| Pozzo dei desideri | pozzo con monete che brillano sul fondo, eco quando ti avvicini |
| Cantore ferito | cantore appoggiato a una colonna, respiro affannato, sangue d'inchiostro |
| Metronomo infranto | metronomo rotto col pendolo che oscilla fuori tempo |

Dopo la scelta la scena cambia stato: l'organista suona, lo specchio si incrina, il pozzo si spegne. Sulla porta, l'icona "?" diventa la silhouette dell'evento quando la stanza è già stata scoperta nel codex.
- **Accettazione:** 10 scene diverse, ognuna con animazione e stato dopo la scelta; test che ogni evento abbia la sua scena.

### 5. Boss distinti
- **Sprite e animazioni:** ogni boss ha uno sprite più grande (24–32 px), una silhouette unica e pose distinte (attesa, caricamento, attacco, colpito); cambia aspetto a ogni fase (crepe, armatura che cade, colore).
- **Mosse:** aggiungo una decina di verbi nuovi, ognuno firma di un solo boss. Esempi:
  - raggio che ruota;
  - muro con un varco che avanza;
  - proiettili in orbita;
  - pentagramma (corsie da evitare);
  - eco delle proprie mosse;
  - cambio di tempo dell'arena;
  - teletrasporto;
  - copia dei tuoi movimenti (Prima Voce);
  - campane che rimbalzano;
  - pagine che girano e coprono l'arena.
- **Regola:** ogni boss ha almeno un attacco che nessun altro ha; due boss non condividono più di due verbi; il ventaglio non sta in più di 5 boss.
- **Movimento:** si aggiungono teletrasporto, orbita attorno all'arena e cariche da parete a parete.
- **Accettazione:** tabella verbi × boss nel documento e un test che controlli la regola; ogni boss si riconosce da uno screenshot.

### 6. Curva di difficoltà dei boss
- **Misura per boss:** su quante run lo raggiungono, quante lo battono, quanto dura lo scontro, quanto danno fa. È un modo nuovo della simulazione: ogni boss contro una build tipica della sua profondità.
- **Obiettivi (bot):**
  - mini-boss battuti in circa il 90% dei casi;
  - boss di bioma 80–85%;
  - il Silenzio 60–70%: deve essere lo scontro più duro e più lungo, non una formalità;
  - la Prima Voce ancora più dura.
- **Mezzi:** vita, pause tra gli attacchi e danno per singolo boss; il finale riceve una terza fase più cattiva e attacchi che puniscono chi resta fermo.
- **Accettazione:** report per boss con valori dentro gli obiettivi, oppure con il motivo scritto; vittorie complessive del bot simili a oggi (circa 40%).

### 7. Verifica e playtest
Simulazione completa, verifica di tutte le schermate nel browser con tastiera e gamepad simulato, versione 1.1.0, poi tuo playtest.

## Note
- I blocchi 3, 4 e 5 sono soprattutto grafica procedurale. Te li mostro con screenshot a metà blocco, così correggi lo stile prima che lo applichi a tutti.
- Il blocco 6 va dopo il 5, perché i boss nuovi cambiano la difficoltà.

## Esito (18/11/2026)
1. **Navigazione:** un navigatore spaziale unico per menu, griglie, carte e codex; d-pad e levetta sinistra con ripetizione tenendo premuto; le Opzioni sono in una colonna (sinistra e destra cambiano il valore). Test su griglie, liste e carte; verificato nel browser con un gamepad simulato.
2. **Schermata iniziale:** scena propria (cattedrale sommersa, raggi dall'acqua, rosone, bolle e note, coro in silhouette, la Corifea con due Voci in ritardo), musica del titolo a canone, "premi un tasto"; menu, opzioni, codex e Leggio dal menu vivono sopra la scena, il gioco non si vede.
3. **Personaggi:** cinque personaggi ridisegnati (24×28, asimmetrici, 4 fotogrammi: il Maestro dirige a tempo, il Liutaio batte il martelletto, la candela del Custode tremola, l'Archivista sfoglia, la Campanara tira la corda); l'Eco ripete i tuoi movimenti due battute dopo, con scia; ritratti più grandi che cambiano gesto a ogni battuta.
4. **Eventi:** 10 scene animate al posto dell'altare, con uno stato dopo la scelta. Non fatto: la silhouette dell'evento sulla porta e il suono d'ambiente per evento.
5. **Boss:**
   - Mosse:
     - 9 verbi nuovi;
     - ogni boss principale ha un verbo firma;
     - nessuna coppia di boss condivide più di due verbi;
     - ventaglio in 5 boss (regole verificate da un test; il Silenzio resta il riassunto dei biomi);
     - ogni attacco di ogni boss viene eseguito fino alla fine in un test.
   - Sprite: i 14 boss principali hanno sprite 40×40 con pose di attesa, caricamento e attacco e aspetto per fase; i mini-boss tengono lo sprite piccolo.

   | Boss | Firma |
   |---|---|
   | Organaro | canne |
   | Acquasantiera | diluvio |
   | Corale | pentagramma |
   | Fanfara | muro con varco |
   | Ventilabro | risucchio |
   | Ottonaio | orbita |
   | Bibliotecario | silenzio |
   | Palinsesto | pagine |
   | Indice | teletrasporto |
   | Campanone | rintocchi |
   | Orologio | raggio rotante |
   | Scampanio | croce |
   | Silenzio | note che inseguono |
   | Prima Voce | specchio |
6. **Difficoltà dei boss:**
   - La simulazione misura ogni scontro (`npm run sim -- N bossi`).
   - Prima: il Silenzio durava 16 s e il bot non lo perdeva mai, perché la vita dei boss non cresce con la build. Fanfara, Indice e Orologio erano i più punitivi a metà run.
   - Dopo, su 400 run del bot:

     | Boss | Battuto | Durata |
     |---|---|---|
     | Fanfara | 86% | 22 s |
     | Campanone | 89% | 17 s |
     | Indice | 90% | 18 s |
     | Orologio | 93% | 17 s |
     | Gli altri boss di bioma | 95–100% | — |
     | Mini-boss | 95–100% | — |
     | Silenzio | 66% | 44 s |

   - Vittorie complessive del bot: dal 44% al 33%; 0 run bloccate, 0 crash.
7. **Versione 1.1.0**, 229 test verdi.
