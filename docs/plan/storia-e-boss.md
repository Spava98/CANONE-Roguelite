# Storia, boss e nemici dei livelli dopo la Navata

Qui si fissa **chi sono** i boss, i mini-boss e i nemici di Canneto, Biblioteca, Campanile e Silenzio, prima di disegnarli. Fasi e mosse nascono dalla loro storia.

Stato: **storia approvata** (2026-12-23), con le quattro decisioni del §11. In gioco: tutto il **Canneto** (§3), testi compresi; dove la scheda di un boss (`boss-redesign.md`) dice altro, vale la scheda. Anche la **Biblioteca** (§4) è tutta in gioco, testi compresi. E il **Campanile** (§5) è tutto in gioco, testi compresi. Dell'ultimo livello (guida `silenzio-art.md`) ci sono la Soglia, l'Anticamera, i nemici sbiaditi, il **Silenzio** e la **Prima Voce**, testi compresi: è completo. Guide di stile: `canneto-art.md`, `biblioteca-art.md`, `campanile-art.md`, `silenzio-art.md`.

Che cosa resta fuori: numeri, telegrafi, pose e stanza al pixel. Quelli stanno nella scheda di ogni boss, scritta quando tocca a lui con il metodo di `boss-redesign.md` §2 e la regola del movimento di `stanze-boss.md`.

**Come leggerlo.** «Dal gioco» = c'è già in codex, dialoghi, frammenti o epiloghi, e non si contraddice (alcune frasi tra virgolette sono accorciate). Tutto il resto è una mia proposta. I verbi in `codice` esistono già in `boss_sys.gd`; quelli segnati **nuovo** vanno scritti.

---

## 1. Il filo della storia

**Dal gioco.** La città cantava e la cattedrale la accordava. Poi l'acqua salì. La prima Corifea tenne la nota più lunga mai sentita per salvare il coro, e non smise mai. Quella nota, tenuta troppo a lungo, è diventata il Silenzio.

**L'idea che lega tutti i boss: nessuno di loro ha saputo smettere.** Ognuno tiene la propria nota, come la Corifea. Non sono malvagi: suonano, marciano, zittiscono o rintoccano per paura di quello che viene dopo. Sconfiggerli vuol dire concludere il loro gesto, quindi **ogni morte è il gesto finalmente finito**, non un'esplosione.

| Livello | Che cosa non sanno lasciare | Che cosa si perde scendendo |
|---|---|---|
| Navata | il canto, anche sott'acqua | il respiro |
| Canneto | il tempo: «suonano per paura di smettere» | la melodia, resta solo il ritmo |
| Biblioteca | il controllo: zittire per proteggere | le parole |
| Campanile | il richiamo: chiamano chi sta sotto | il tempo stesso |
| Silenzio | la nota | tutto, tranne la prima voce |

### Chi è la prima Corifea

I testi danno due versioni: il Silenzio è la nota tenuta da un'altra Corifea (codex), oppure la pausa lasciata da te (epilogo). **Sono la stessa cosa vista da due lati.** La prima Corifea sei tu, molto tempo fa. Tenne la nota così a lungo da non ascoltare più nessuno: per lei era canto, per gli altri era la fine di ogni risposta.

- **Chi non lo sa**: il Maestro («è arrivato da fuori») e il codex («prima di te c'era un'altra Corifea»). Sono le loro convinzioni, non errori: i testi restano così.
- **Chi lo sospetta**: l'Eco («forse sei tu, molto tempo fa»).
- **Gli indizi**, già nel gioco: il trentatreesimo nome nel registro del coro, con l'ora in cui salì l'acqua; il tredicesimo rintocco «scavato da fuori»; le campane che chiamano la prima Corifea sottoterra.
- **La conferma** arriva solo con la Prima Voce e l'epilogo vero.

---

## 2. Regole per tutti

1. **Una cosa che fa solo lui.** Ogni boss ha una meccanica che nessun altro usa (tabella sotto).
2. **La meccanica del livello è un'arma per tutti e due.** Canne, zone di silenzio e rintocchi aiutano il boss, ma chi sa usarli può rivoltarli contro di lui.
3. **I consigli del Sagrato restano veri.** Dopo una sconfitta i personaggi spiegano come battere quel boss: le mosse nuove li rispettano, oppure si aggiorna la battuta (§9).
4. **Mai solo a orecchio.** Ogni segnale sonoro ha anche un segnale visivo.
5. **Il Solista non ha Voci.** Dove un boss gioca con le Voci, chi non ne ha deve poterlo battere lo stesso.
6. Boss di fine livello e finali: 3 fasi. Mini-boss: 2 fasi.

| Boss | Solo lui | Come si muove | Come cambia la stanza |
|---|---|---|---|
| Fanfara | marcia lungo un percorso, a ranghi | segue il corteo, non te | il percorso si stringe |
| Ventilabro | inspira **ed espira** | fermo, è un organo | l'aria spinge tutto |
| Ottonaio | semina canne che restano | cammina tra incudine e crogiolo | si riempie di canne |
| Bibliotecario | ti confisca le Voci | cammina piano, tra i banchi | si spegne, poi esplode di parole |
| Palinsesto | riscrive gli attacchi già visti | fermo, è una pagina appesa | strati di testo sul pavimento |
| Indice | proibisce pezzi di stanza | salta da una voce all'altra | si chiude a riquadri |
| Campanone | dondola come una campana | pendolo, poi rotola | crolla |
| Orologio | fa tornare indietro i colpi | gira sul quadrante | il pavimento è il quadrante |
| Scampanio | campane in ordine, da imparare | si trascina per la piazza, zoppicando | da piazza in festa a piazza vuota |
| Silenzio | le tue ombre senza eco | non si muove: è la stanza | perde i colori |
| Prima Voce | rifà quello che hai fatto tu | come te | torna la vetrata |

---

## 3. Canneto d'Ottone

**Dal gioco.** Una fonderia dove l'ottone cresceva come canne di palude. All'arrivo del Silenzio gli strumenti continuarono a suonare da soli, a tempo.

**Atmosfera.** Prima calda e viva, poi inquietante: nessuno suona, eppure tutto va a tempo. L'acqua della Navata cola dal soffitto ed evapora sull'ottone. Luce dal basso (crogioli), vapore, canne al posto degli alberi.

**Meccanica.** Canne che sparano a tempo; con uno scatto prima della salva si accordano e sparano per te. La stanza del boss ne ha già quattro.

### L'Ottonaio

> **Codex (proposta).** Fuse ogni strumento della città, e nessuno gli venne mai male. Uno solo non lo colò mai: quello che doveva sapere quando smettere. Lo stampo è ancora lì, vuoto.

- **Dal gioco**: ha forgiato le canne del Canneto; «ucciso dal ritmo che aveva costruito»; il frammento *Lo stampo vuoto*, scritto da «l'artigiano».
- **Storia**: quell'artigiano è lui. Quando arrivò il Silenzio fuse canne senza fermarsi, perché finché l'ottone suona il Silenzio non entra. Sa di dover smettere, l'ha perfino scritto, e non ci riesce.
- **Aspetto**: fabbro enorme, grembiule di cuoio, maschera da fonditore, un braccio già d'ottone. Sulla parete, lo stampo vuoto a forma di tromba.
- **Canone**: le canne che semina suonano ogni due battute. È il tuo passato che ti spara addosso.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *La fonderia* | cammina tra incudine e crogiolo | **Martellata**: colpo a terra e anello (`ring`). **Semina**: una canna cresce dove sei in quel momento e poi spara a tempo, massimo 4 (**nuovo**: `plant`). **Colata**: strisce di metallo fuso da cui uscire (`rain` in fila) |
| 2 — *Ottone fuso* | rovescia il crogiolo: canali di ottone tagliano il pavimento | **Semina doppia**, massimo 6 canne. **Tempra**: getta acqua sulle canne, che sparano tutte insieme e poi tacciono: è la finestra per colpirlo. **Ingranaggi** (`orbit`) |
| 3 — *Lo stampo* | il metallo gli sale addosso, ormai è lui lo strumento | **Colata viva**: tre scatti con una scia rovente (`wake`). **Ultima fusione**: tutte le canne in scala, una dopo l'altra |

- **Come si rivolta**: accordare le sue canne è il modo più forte per ferirlo.
- **Consiglio da rispettare**: «le sue canne nascono sotto i tuoi piedi. Non fermarti mai».
- **Morte**: entra nello stampo vuoto e lo riempie. Ne esce una tromba, che suona una nota sola e poi **smette**.

### Il Ventilabro

> **Codex (proposta).** Era il polmone di un organo grande come una collina. L'organo è crollato da secoli, ma nessuno gli ha detto che poteva smettere di respirare.

- **Dal gioco**: «il polmone di un organo gigantesco»; «quando inspira, scappa. Quando espira, colpisci».
- **Storia**: non è una persona, è un organo rimasto senza corpo. Teme l'ultimo respiro.
- **Aspetto**: mantice enorme di cuoio e costole di legno, incastrato nella parete; valvole come occhi, cinghie come tendini.
- **Canone**: ciò che inspira lo restituisce due battute dopo, dal lato opposto.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *Respiro* | il ritmo è regolare: dentro, fuori | **Inspira**: ti tira, con uno schianto vicino a lui (`pull`). **Espira**: spinge via te e i proiettili (**nuovo**: `blow`). Fra i due, **Grandine** di valvole (`rain`) |
| 2 — *Tutti i registri* | si aprono le canne sulla parete | **Inspira e restituisce**: risucchia i proiettili in volo, poi li rilancia da canne che si accendono prima. **Vortice** (`whirl`) |
| 3 — *Affanno* | il cuoio si strappa, il respiro è irregolare | **Strappi**: getti d'aria da squarci fissi, che dividono la stanza in corridoi. **Apnea**: due battute di quiete totale, poi un'espirazione violenta con un solo riparo |

- **Finestra**: alla fine di ogni espirazione è sgonfio. Il consiglio della Custode resta vero.
- **Morte**: un ultimo respiro lungo. Tutte le canne suonano insieme un accordo, poi l'aria è ferma.

### La Fanfara

- **Dal gioco**: «marciava il giorno della festa. Non si è mai fermata: ha solo dimenticato dove stava andando»; il frammento *Ordine di marcia*: «parte dalla piazza e vi ritorna», con l'ultima parola cancellata.
- **Storia**: senza quella parola il giro non si chiude. La piazza è quella dello Scampanio: **due metà della stessa festa**, separate da due livelli.
- **Aspetto**: divise da parata vuote, tenute su dal suono. Davanti il mazziere, dietro ottoni e grancassa. In gioco è un solo bersaglio.
- **Canone**: quando i ranghi si separano, la seconda fila ripete la mossa della prima due battute dopo.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *La parata* | gira la stanza su un percorso segnato a terra (**nuovo** movimento: `parade`) | **Squillo**: ventagli verso di te (`fan`). **Passo di marcia**: muro di note con un varco (`wall`). **Contromarcia**: gira di colpo e taglia la stanza in linea retta (`charge`) |
| 2 — *A piena banda* | il percorso si spezza, i ranghi si dividono | **Da capo**: due file, stessa mossa sfasata di due battute. **Incrocio**: due contromarce ad angolo retto. **Chiamata**: arrivano trombe e ottavini (`summon`) |
| 3 — *Senza piazza* | le divise cadono, resta la grancassa | gira in un cerchio sempre più stretto. **Grancassa**: anelli a ogni battito (`toll`). **Ultimo squillo**: gli strumenti a terra suonano un'ultima volta |

- **Consiglio da rispettare**: «le cariche arrivano dritte: muoviti di lato».
- **Morte**: arriva al centro e per la prima volta fa l'**alt**. Le divise si piegano a terra, in ordine.

### Mini-boss

**Il Trombettiere** — *Il segnale*

> **Codex (proposta).** Doveva dare due segnali alla banda: partenza e alt. Il secondo non lo trova più.

- **Aspetto**: araldo magrissimo dal petto enorme, con la tromba più lunga di lui.
- **Fase 1**: **Partenza** (`charge`, preceduta dallo squillo), **Adunata** (`summon`), **Nota tenuta**: un getto dritto che dura finché ha fiato e ruota piano (`beam`). Poi resta senza fiato, ed è la finestra.
- **Fase 2 — *Senza fiato***: la tromba si piega. La Nota tenuta si spezza in tre colpi e rimbalza sulle pareti.
- **Morte**: trova finalmente l'alt, due note brevi.

**Il Timpanista** — *Il battito*

> **Codex (proposta).** Tutto il Canneto va a tempo perché lui batte. Ha provato a riposare una volta: per un istante ha sentito il Silenzio.

- **Aspetto**: tozzo, fra due timpani fatti con caldaie, le mani fuse alle bacchette.
- **Fase 1**: **Colpo** su un timpano o sull'altro, che colpisce quella metà della stanza (`lock` breve), **Rullata** (`ring` in crescendo), **Tonfo** (`leap`, coi timpani in spalla).
- **Fase 2 — *Doppio tempo***: un timpano si sfonda e lui batte per terra. Il ritmo raddoppia, poi si ferma di colpo: la pausa è la finestra.
- **Morte**: posa le bacchette. Le canne della stanza saltano una battuta.

### I 12 nemici

Come nella Navata cambiano solo disegno e animazioni; comportamento e numeri restano. Regola del livello: **strumenti senza suonatore**, che si muovono come chi li suonava.

| Nemico | Chi è | Carica → colpo |
|---|---|---|
| Tromba | giovane recluta, corre sempre per prima | alza la campana → si lancia |
| Cornetta | tre pistoni, tre idee insieme | preme i pistoni → tre note |
| Ottavino | il più piccolo, sta lontano e punge | si alza in punta → fischio veloce |
| Flicorno | cavallo da parata senza cavaliere | scalpita → galoppo con tre note |
| Piatti | due piatti che si cercano | si allontanano → si chiudono di schianto |
| Sassofono | ballerino da festa, dondola | si piega indietro → due note molleggiate |
| Tuba | il più grosso della banda, sbuffa vapore | si gonfia → tonfo e anello |
| Trombone | la coulisse è una lancia | ritira la coulisse → affondo che rimbalza |
| Fagotto | vecchio maestro con gli allievi in spalla | scuote il fascio → escono trombe |
| Leggio | regge ancora la parte di qualcuno | gira pagina → protegge un compagno |
| Bombarda | mezzo strumento, mezzo cannone | accende la miccia → grande schianto |
| Cimbasso | la voce più bassa, fa tremare il suolo | affonda i piedi → anello di dieci |

---

## 4. Biblioteca Muta

**Dal gioco.** Conservava tutte le canzoni scritte. Il Silenzio le ha copiate e ha cancellato gli originali. Chi legge qui perde la voce.

**Atmosfera.** Asciutta, ordinata, soffocante: il primo livello della cattedrale senza alcun suono. Pagine bianche ovunque. Candele che non tremano. Il viola è il silenzio, l'inchiostro è tutto ciò che resta di vivo.

**Meccanica.** Zone di silenzio che spengono le Voci e copisti che le rubano. **Il punto**: qui il nemico non toglie solo vita, toglie il coro.

### Il Gran Bibliotecario

- **Dal gioco**: fratello dell'Archivista; «credeva che il silenzio proteggesse i libri»; «era stanco di zittire tutti»; «combattilo fuori dai cerchi scuri».
- **Storia**: cominciò chiedendo di abbassare la voce, per amore dei libri. Il Silenzio gli diede ragione. Ogni voce che ha zittito l'ha conservata, catalogata, in un cassetto.
- **Aspetto**: altissimo e curvo, toga viola fatta di schede, occhiali senza occhi, un dito sempre sulle labbra. Parentela visibile con l'Archivista: gli stessi occhiali tondi.
- **Canone**: ti toglie l'eco, poi la riottieni tutta insieme.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *Regolamento* | cammina tra i banchi, calmissimo | **Zitto**: un cerchio di silenzio che resta (`hush`). **Richiamo**: schede lanciate in riga (`fan`). **Catalogo**: apre i cassetti, escono tarli (`summon`) |
| 2 — *Silenzio in sala* | le lampade si spengono | **Confisca**: chiude una tua Voce in un libro su uno scaffale; rompi il libro e torna subito, altrimenti torna dopo qualche secondo (**nuovo**: `seize`, sul furto dei copisti). **Ronda**: la sua lampada spazza la sala (`beam`) |
| 3 — *Ad alta voce* | toglie il dito dalle labbra: tutte le voci dei cassetti escono insieme | i cerchi di silenzio spariscono e le tue Voci tornano. **Grido**: parole intere come muri con varchi (`wall`). **Tutte insieme**: spirali spezzate (`spiral`) |

- **Limite**: mai più di una Voce confiscata alla volta. Senza Voci (Solista) il libro contiene uno scudo che protegge lui.
- **Morte**: riporta il dito alle labbra, ci ripensa, lo abbassa. Chiude il libro.

### Il Palinsesto

> **Codex (proposta).** La pergamena costava cara, così la si raschiava per scriverci sopra. Il Silenzio l'ha raschiata mille volte. Qualcosa, là sotto, si è arrabbiato.

- **Dal gioco**: «una pagina scritta e riscritta finché non è diventata un mostro»; «sotto c'era ancora una canzone».
- **Storia**: vuole solo essere letto. Ogni raschiatura gli ha fatto male, e ogni testo nuovo copre quello che era.
- **Aspetto**: pergamena enorme appesa a uncini, con strati di scritture che si muovono e una bocca dove il foglio è bucato. Il raschietto è piantato nel bordo.
- **Canone**: è il più canonico di tutti, perché ripete i propri attacchi.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *Prima stesura* | attacchi semplici, da ricordare | **Pagina**: si volta e spazza la stanza (`pages`). **Riga**: note lungo le righe del testo (`cadence`). **Macchie** (`rain`) |
| 2 — *Riscrittura* | il raschietto gratta via una fascia di pavimento | **Raschiatura**: la fascia colpisce, poi lì **riaffiora sbiadito l'attacco precedente** e colpisce di nuovo (**nuovo**: `rewrite`). **Correzione**: la Pagina torna al contrario |
| 3 — *Il testo sotto* | gli strati si sollevano, l'inchiostro diventa oro | **Due stesure**: due attacchi vecchi sovrapposti, uno scuro e uno dorato, sfasati. **La canzone**: una melodia lunga i cui varchi seguono il tema del gioco (`melisma`) |

- **Regola di chiarezza**: in fase 2 riaffiora sempre e solo l'ultimo attacco, nello stesso punto.
- **Morte**: l'inchiostro scivola via strato dopo strato. Sul foglio restano quattro righe di musica, intere.
- **In gioco** (`boss-redesign.md` §16): il buco non è una bocca, in Biblioteca nessuno ce l'ha; se leggi le quattro note azzurre si ferma; la Raschiatura fa tacere anche le Voci; il raschietto si spezza al secondo cambio; alla morte la canzone suona intera.

### L'Indice

> **Codex (proposta).** All'inizio era solo un elenco, utile a trovare i canti. Poi qualcuno aggiunse una colonna: «ammesso». E un'altra.

- **Dal gioco**: «decideva quali canti potevano esistere»; «quel dito punta, poi carica»; alla fine «l'elenco è vuoto».
- **Storia**: un registro che ha imparato a giudicare. Teme ciò che non è in elenco, e tu non ci sei.
- **Aspetto**: una mano di carta e inchiostro alta come un uomo, con il dito indice teso, su un corpo di cassetti e schede. Rosso rubrica, più scuro del rosa di pericolo.
- **Canone**: «vedi anche»: ogni rimando si ripete da un'altra voce due battute dopo.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *Schedatura* | si sposta solo per rimandi | **Dito**: punta, poi carica (`charge`). **Rimando**: sparisce e ricompare in uno di tre punti segnati (`teleport`). **Timbro**: tre timbri dove sei passato |
| 2 — *Proibito* | la sala diventa una pagina a riquadri | **Proibito**: una grande X rossa chiude un riquadro per qualche secondo (`lock`, allargato). **All'elenco**: scrive il tuo nome lettera per lettera; a nome completo carica. Colpirlo abbastanza cancella le lettere |
| 3 — *Errata corrige* | si contraddice, cancella anche sé stesso | i riquadri proibiti cambiano a ogni battuta, in un ordine leggibile. **Vedi anche**: rimando più dito, in catena |

- **Limite**: resta sempre libera almeno metà della stanza. Proibisce luoghi, mai i tuoi comandi.
- **Morte**: il dito si gira, punta sé stesso e si cancella. Restano cassetti vuoti e aperti.

### Mini-boss

**Il Rilegatore** — *Il filo*

> **Codex (proposta).** I libri cancellati si aprivano da soli, come per farsi vedere. Lui li ha cuciti tutti. Anche quelli che piangevano.

- **Aspetto**: basso e largo, grembiule di pelle, ago ricurvo grande come una spada, rocchetto sulla schiena.
- **Fase 1**: **Punto**: carica che lascia un filo teso sul pavimento (`charge`). **Strappo**: tira i fili, che colpiscono lungo la linea (**nuovo**: `stitch`). **Chiamata**: tarli (`summon`).
- **Fase 2 — *Cucito stretto***: il filo passa da parete a parete e la stanza si divide in spicchi, sempre con un'apertura. Dopo lo Strappo grande si impiglia nel suo filo: è la finestra.
- **Morte**: il filo si sfila tutto e i libri attorno si aprono.

**L'Amanuense** — *La copia*

> **Codex (proposta).** Copiò migliaia di canti e li consegnò tutti. Di uno disse d'averlo perduto. Lo canticchia ancora, quando crede d'essere solo.

- **Dal gioco**: il frammento *La scheda mancante*: «L'ho imparata a memoria prima di consegnarla. Non ditelo al Silenzio». Quel copista è lui.
- **Aspetto**: giovane e ingobbito, dita nere d'inchiostro, una penna più lunga del braccio. Non vuole combattere: indietreggia.
- **Fase 1**: **Tratto**: scrive una linea che poi colpisce. **Macchie** (`rain`). **Copia**: ripete il tuo ultimo attacco come disegno d'inchiostro, due battute dopo (**nuovo**: `copy`).
- **Fase 2 — *A memoria***: finisce l'inchiostro e canta il canto nascosto: note luminose in fila (`melisma`), lente e quasi belle.
- **Morte**: non muore. Posa la penna e se ne va, canticchiando.

### I 12 nemici

Regola del livello: **oggetti da biblioteca che hanno preso il posto di chi leggeva**. Gli unici umani sono quelli che non possono più parlare.

| Nemico | Chi è | Carica → colpo |
|---|---|---|
| Tarlo | mangia le parole, non la carta | si arrotola → morde in avanti |
| Pagina Volante | foglio strappato, cerca il suo libro | si piega ad aereo → due tagli |
| Copista | cappuccio, senza volto, mani velocissime | intinge la penna → ruba la Voce |
| Calamaio | trabocca di tutto ciò che è stato cancellato | si inclina → cinque schizzi lenti |
| Tomo | libro chiuso a chiave, pesantissimo | si solleva sul dorso → cade aperto |
| Segnalibro | nastro rosso, segna dove ti sei fermata | si tende → frustata che rimbalza |
| Ceralacca | sigillo che cola, chiude ogni cosa | si scalda → timbro e sei gocce |
| Lettore | legge muovendo labbra cucite | alza gli occhi → uno sguardo dritto |
| Bibliotecaria | allieva del Gran Bibliotecario | dito alle labbra → ruba la Voce, attorno a lei silenzio |
| Zittitore | campana di vetro con le gambe | si chiude → protegge un compagno |
| Archivista (nuovo nome: **Schedario**) | mobile a cassetti che cammina | apre i cassetti → escono tarli |
| Censore | gigante con le forbici e una benda nera | alza le forbici → grande taglio |

---

## 5. Campanile Rovesciato

**Dal gioco.** Le campane chiamavano la gente in piazza. Il Silenzio le ha capovolte: ora suonano verso il basso e chiamano qualcuno che dorme sotto la cattedrale. Sono le campane della Campanara.

**Atmosfera.** Vertigine. Si cammina su quello che era il soffitto: travi, volte, lampadari che spuntano dal pavimento. Le corde salgono. Nelle buche si vede il cielo, dove dovrebbe esserci la terra. Bronzo, legno, vento, luce fredda dal basso.

**Meccanica.** Rintocchi ad anello da attraversare con lo scatto, pavimento che crolla.

### Il Campanone

- **Dal gioco**: «fuso in sette giorni e sette notti»; «l'ultimo rintocco non l'ha sentito nessuno»; la Campanara ne conserva il battaglio.
- **Storia**: era la voce che radunava la città. Suonò per chiamare aiuto quando salì l'acqua, e nessuno venne. Continua, sempre più forte, perché forse non l'hanno sentito.
- **Aspetto**: campana immensa appesa a rovescio, con la bocca verso l'alto e il battaglio come una lingua. Sette anelli di fusione sul bronzo, uno per giorno: si incrinano con il danno.
- **Canone**: ogni rintocco torna dalle pareti, più debole, due battute dopo.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *A martello* | dondola come un pendolo sopra la stanza (**nuovo** movimento: `swing`) | **Rintocco**: anelli da attraversare (`toll`). **Battaglio**: il battaglio cade dove sei (`leap`, ma cade solo lui). **Dondolo**: l'oscillazione grande spazza una fascia |
| 2 — *Il campanile cede* | il giogo si spezza, la campana cade e apre buche | **Rotolata**: gira sul bordo come una trottola (`charge` curvo). **Sette giorni**: sette rintocchi a ritmo fisso; al settimo resta conficcata, ed è la finestra |
| 3 — *L'ultimo rintocco* | la crepa arriva in cima, il suono sparisce | **Rintocco muto**: l'anello parte dalle pareti e **si chiude** su di lei, visibile come polvere (**nuovo**: `toll` inverso). Si alternano anelli che si aprono e che si chiudono |

- **Consiglio da rispettare**: «quando il pavimento cede, scatta sopra le buche».
- **Morte**: si raddrizza con la bocca in giù e suona una volta, giusta. Il battaglio si stacca e resta a terra.

### L'Orologio Rovescio

> **Codex (proposta).** Gli chiesero di tornare all'ora prima dell'acqua. Ci sta ancora provando. Ogni notte ci arriva quasi, e ogni notte ne avanza una.

- **Dal gioco**: «ogni giro, un giorno in meno al mondo»; «le lancette girano a spirale»; «a mezzanotte rintocca. Conta fino a tre e scatta»; il frammento *L'ora di troppo*.
- **Storia**: non è crudele, vuole **disfare** la piena. Ma tornando indietro cancella anche ciò che è venuto dopo. L'ora di troppo, la tredicesima, è quella della nota tenuta: l'unica che non si può disfare.
- **Aspetto**: quadrante con numeri al contrario, due lancette come braccia di spada, pesi come gambe, un occhio nel perno. Il pavimento della stanza è un quadrante.
- **Canone**: il canone **retrogrado**, cioè la stessa melodia suonata all'indietro.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *Le ore* | si sposta da un'ora all'altra del quadrante | **Lancette**: spirale a due bracci (`spiral`). **Lancetta lunga**: spazza la stanza (`beam`). **Scatto** all'ora opposta (`charge`) |
| 2 — *Mezzanotte* | le lancette si riuniscono e partono al contrario | **Indietro**: i proiettili si fermano in aria e tornano per la stessa strada (**nuovo**: `rewind`). **Mezzanotte**: tre rintocchi contati (`toll`), poi resta fermo: è la finestra |
| 3 — *L'ora di troppo* | sul quadrante compare il XIII e il vetro si rompe | **Tredici**: dodici ore si accendono a turno e colpiscono; la tredicesima è l'unico spicchio sicuro. **Avanti e indietro**: Lancette, poi Indietro, in catena |

- **Limite**: tornano indietro solo i suoi colpi. Mai la tua posizione, la tua vita o il tuo danno.
- **Morte**: la lancetta fa un solo scatto, **in avanti**.

### Lo Scampanio

> **Codex (proposta).** Era il suono della festa: tutte le campane insieme, a distesa, finché la banda non tornava in piazza. La banda non è tornata.

- **Dal gioco**: «era la festa del paese»; «una festa senza nessuno è solo rumore»; «i suoi rintocchi vengono a ondate: attraversale».
- **Storia**: suona finché la Fanfara non rientra in piazza. La Fanfara non sa più tornare. Ciascuno aspetta l'altro.
- **Aspetto**: castello di legno con cinque campane di taglia diversa, nastri e luminarie. Ogni campana ha il suo colore. È una macchina da festa che zoppica.
- **Canone**: le cinque campane sono cinque voci. L'ordine cambia scambiando **una coppia alla volta**.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *La festa* | piazza addobbata, luminarie accese | **Giro**: cinque corsie colpiscono nell'ordine in cui suonano le campane; al giro dopo ne cambiano solo due (**nuovo**: `change`). **Croce** (`cross`). **Campanelle** (`summon`) |
| 2 — *A distesa* | le corde si spezzano, suonano tutte | **Ondate**: rintocchi da due campane alla volta (`toll`). **Giro doppio**. Le campane più grandi cadono e aprono buche |
| 3 — *Piazza vuota* | luminarie spente, restano due campane | **Rumore**: il Giro perde l'ordine, ma ogni corsia avvisa più a lungo. **Richiamo**: una pausa in cui tende l'orecchio e aspetta la banda: è la finestra |

- **Legame**: se in questa run hai battuto la Fanfara, durante il Richiamo si sente per un istante la sua marcia. Solo suono e luce, nessun vantaggio.
- **Morte**: le campane si fermano una alla volta. Resta un nastro che cade.

### Mini-boss

**Il Contrappeso** — *L'equilibrio*

> **Codex (proposta).** Per un secolo ha tenuto in equilibrio una campana senza mai vederla. Poi qualcuno ha tagliato la corda. Ora cerca qualcos'altro che pesi quanto lei.

- **Dal gioco**: il frammento *La corda tagliata*.
- **Aspetto**: blocco di pietra e ferro con braccia di catena, il moncone di corda sulla testa.
- **Fase 1**: si muove **al contrario di te**, come sull'altro piatto della bilancia (**nuovo** movimento: `balance`). **Oscillazione** (`charge`), **Caduta** (`leap`), **Urto** (`ring`).
- **Fase 2 — *Corda nuova***: lega una catena fra te e lui (**nuovo**: `tether`). Chi si allontana tira l'altro: puoi trascinarlo contro i pilastri per stordirlo.
- **Morte**: la catena si allenta e lui si posa, finalmente fermo.

**Il Carillonista** — *La melodia*

> **Codex (proposta).** Suonava un motivo allegro prima di ogni ora, per avvertire che stava arrivando. Adesso le ore vanno indietro, e lui avverte di quelle già passate.

- **Aspetto**: omino a molla con una chiave nella schiena, davanti a un rullo di carillon con i pioli.
- **Fase 1**: **Motivo**: otto punti della stanza suonano in sequenza, sempre la stessa per tutto lo scontro (**nuovo**: `tune`). **Carillon** (`ring`). **Saltello** (`leap`). A fine carica si ferma: è la finestra.
- **Fase 2 — *Rullo storto***: lo stesso Motivo, ma suonato **al contrario**. Chi lo ha imparato è già pronto. Prepara all'Orologio.
- **Morte**: la molla si scarica, le ultime note rallentano.

### I 12 nemici

Regola del livello: **pezzi del campanile che continuano a fare il proprio lavoro**, ma capovolti.

| Nemico | Chi è | Carica → colpo |
|---|---|---|
| Rintocco | piccola campana che corre, sempre in gruppo | si inclina → testata |
| Campanella | campanella da altare, nervosa | trema → tre note |
| Lancetta | caduta dal quadrante, cammina in punta | si allinea → stoccata a distanza |
| Pendolo | non è mai stato fermo un secondo | si alza di lato → oscilla e rimbalza |
| Batacchio | pugno di ferro in cerca di una campana | si solleva → tonfo e anello |
| Gargolla | era una grondaia, sputa ancora | allarga le ali → picchiata con sei schegge |
| Carillon | scatola con una ballerina spezzata | si apre → anello di otto a tempo |
| Orologiaio | lente all'occhio, ripara tutto | gira la chiave → protegge un compagno |
| Campanaro (nuovo nome: **Tiracorde**) | tira una corda che sale nel buio | dà due strattoni → scendono rintocchi |
| Corda | tagliata, striscia come un serpente | si arrotola → frusta e rimbalza |
| Cupola | tetto con le gambe, lentissimo | si solleva → grande crollo |
| Bronzo | colata mai diventata campana | si gonfia → tonfo e dodici schegge |

---

## 6. Il Silenzio

**Dal gioco.** Oltre il Campanile la cattedrale finisce. Canne, silenzio e campane suonano insieme. «Ognuno lo vede diverso»: il Maestro ci vedeva il suo vecchio coro, fermo. «Aveva una voce che conosci».

**Atmosfera.** Quasi niente: bianco sporco, nero, righe di pentagramma che cadono. I pezzi dei quattro livelli affiorano e svaniscono. **I nemici** sono quelli degli altri livelli, già rifatti, ma sbiaditi e senza suono: nessun nemico nuovo.

### Il Silenzio

- **Storia**: è la nota tenuta. Non odia nessuno: non sa lasciarsi andare.
- **Problema di oggi**: i suoi attacchi sono quasi tutti presi dagli altri boss. **Proposta**: tutto nasce da **una sola forma, la linea** della nota tenuta, che si piega, si chiude e si spezza.
- **Aspetto**: un coro intero in controluce, immobile, le bocche aperte sulla stessa nota. In mezzo, una figura senza volto. Non cammina mai.
- **Canone**: è l'assenza del canone. Toglie la risposta.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *La nota tenuta* | una linea di luce attraversa la stanza e non si spegne mai | **Linea**: avanza piano, con un varco che scorre (**nuovo**: `line`). **Piega**: la linea ondeggia (`melisma`). **Corona**: la linea si chiude in un anello con un varco (`held`) |
| 2 — *Nessuna eco* | la stanza perde i colori, il coro tace una fila alla volta | **Ombre**: per poche battute una tua Voce si stacca e ripete i tuoi gesti **contro di te**, sempre due battute dopo (**nuovo**: `shade`). **Quattro ricordi**: un'eco breve di ogni livello: onda, salva di canne, cerchio muto, rintocco |
| 3 — *L'ultimo suono* | resta solo la linea, che si accorcia | **Punto coronato**: tutto si ferma, anche i proiettili in aria; tu puoi muoverti e trovare posto prima che riparta (**nuovo**: `fermata`). Poi linea e anelli insieme, sempre più radi |

- **Finale**: a vita zero non esplode. La linea resta accesa per qualche secondo e non fa più male: **la ascolti fino alla fine**, poi si spegne. È la battuta dell'Eco: «non batterai il Silenzio. Lo ascolterai fino alla fine».
- **Limiti**: mai tutte le Voci spente insieme per più di poche battute. Al Solista l'Ombra copia i suoi gesti.

### La Prima Voce

- **Dal gioco**: ha il tuo volto, più giovane; si era nascosta dietro il Silenzio in attesa di una risposta; alla fine abbassa le mani ed entra nel coro.
- **Storia**: non è un nemico. È la parte di te che cantava prima della nota. Ti mette alla prova per sapere se stavolta risponderai.
- **Aspetto**: la Corifea ragazza, chiara, con colori pieni: l'unica cosa colorata del livello. È sempre la Corifea, anche se giochi un altro personaggio: è la voce da cui è nato il coro.
- **Canone**: è il canone, con te come prima voce.

| Fase | Che cosa succede | Mosse principali |
|---|---|---|
| 1 — *Prima strofa* | si muove come te, con il tuo stesso scatto | una mossa per ciascuno dei quattro Strumenti che ti hanno portata qui: **Diapason** (tre colpi, il terzo pesa), **Arpa** (note che restano e poi esplodono), **Campane** (`toll`), **Metronomo** (`beam` a battiti). **Riflesso** (`mirror`) |
| 2 — *Due battute dietro* | dietro di lei compaiono le sue Voci | **Il tuo passo**: percorre la strada che hai fatto due battute fa, colpendola: scansi te stessa (**nuovo**: `follow`). Le sue Voci ripetono le sue mosse |
| 3 — *Rispondi* | torna la vetrata, l'acqua è calma | **Chiamata**: canta una frase e lascia una nota accesa. Colpirla a tempo è la **risposta**, che la ferma e apre la finestra. Se non rispondi, la frase continua (**nuovo**: `call`) |

- **Morte**: non muore, **entra nel tuo coro**: diventa una delle tue Voci. Abbassa le mani, si mette dietro di te e fa il tuo gesto, due battute dopo. Il suo colore pieno sfuma nell'azzurro delle Voci. È solo racconto: lo scontro è l'ultimo della run, quindi non dà una Voce in più da usare.

---

## 7. Boss della Navata: il codex che manca

**In gioco** dal 2026-12-27, in italiano e in inglese (`bosses_gd.json`). L'Organaro ha già il suo frammento.

| Boss | Testo proposto |
|---|---|
| Acquasantiera | Un angelo di marmo dava l'acqua a chi entrava. Un giorno entrò solo l'acqua. Lui ha continuato a benedirla. |
| Corale Affogato | Il libro da cui cantavano tutti. I cantori sono annegati a metà di una frase, e il libro non volta pagina finché non la finiscono. |
| Sagrestano | Chiudeva la chiesa ogni sera. Quella notte chiuse in fretta, per tenere fuori l'acqua. Dentro c'era ancora il coro. |
| Cantoria | Tre voci su un balcone, al riparo dalla piena. Videro tutto dall'alto e cantarono più forte per farsi coraggio. |

---

## 8. Come si legano i livelli fra loro

- **Fanfara e Scampanio**: la banda che non torna e la piazza che l'aspetta.
- **Timpanista → Fanfara**: il battito che la banda segue.
- **Amanuense → Palinsesto**: chi ha salvato un canto e la pagina su cui stava. La canzone è la stessa, il tema del gioco.
- **Carillonista → Orologio**: il mini-boss insegna la melodia al contrario, il boss la usa.
- **Contrappeso → Campanone**: ha retto quella campana per un secolo.
- **Tutti → Silenzio**: i *Quattro ricordi* della fase 2.

Ogni livello ha tre boss e due mini-boss possibili: ogni storia deve reggere anche se in quella run l'altro non c'è.

---

## 9. Testi da correggere nel gioco

| Dove | Oggi | Proposta |
|---|---|---|
| Biblioteca, battuta del Maestro | «ha **bruciato** gli originali» | «ha **cancellato** gli originali», come nel codex. Spiega i libri bianchi e il Palinsesto |
| Nemico *Archivista* | stesso nome del personaggio del Sagrato | **Schedario** |
| Nemico *Campanaro* | stesso nome del personaggio giocabile, padre della Campanara | **Tiracorde** |
| Banner di fase dei nove boss di fine livello | uno solo, per la fase 2 | quelli di oggi si tengono (sono i nomi delle fasi 2 qui sopra); se ne aggiunge uno per la fase 3 |
| Consigli dopo una sconfitta | uno per boss di fine livello | si ricontrollano a boss finito |
| Codex | 16 fra boss e mini-boss senza pagina | i 16 testi proposti qui (da tradurre anche in inglese) |

I codici interni (`archivista`, `campanaro`) non cambiano: cambiano solo i nomi mostrati.

---

## 10. Ordine di lavoro

1. **Questo documento**: approvato.
2. **Canneto**
   1. guida di stile breve (colori, luce, tema delle 8 stanze): `canneto-art.md`;
   2. ambiente, rendendo comune il codice oggi legato alla sola Navata;
   3. due nemici di prova (Tromba e Tuba), poi gli altri dieci;
   4. Ottonaio, Trombettiere, Ventilabro, Timpanista, Fanfara: scheda, approvazione, realizzazione;
   5. testi, test, durata col bot, fluidità con 5 Voci.
3. **Biblioteca**, stessi passi: Bibliotecario, Amanuense, Palinsesto, Rilegatore, Indice.
4. **Campanile**, stessi passi: Campanone, Contrappeso, Carillonista, Orologio, Scampanio.
5. **Silenzio** e **Prima Voce**.

L'Ottonaio è il primo perché usa la meccanica del livello più di tutti: se funziona lui, funziona il Canneto.

---

## 11. Decisioni prese (2026-12-23)

1. **La prima Corifea sei tu** (§1): verità nascosta, confermata solo dal finale vero.
2. **Il Silenzio non esplode, lo si ascolta** (§6).
3. **L'Amanuense e la Prima Voce non muoiono**: il primo se ne va, la seconda entra nel coro come una delle tue Voci.
4. **Schedario e Tiracorde** sono i nomi nuovi dei due nemici.
