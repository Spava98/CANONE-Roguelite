# M3 — Ampiezza: quattro biomi e la run completa

Riferimento: piano generale §3, §4, §7 (riga M3). M2 è approvata.

## Criteri di accettazione (dal piano generale)
- Run completa di 35–45 minuti (per una persona): quattro biomi, ciascuno con boss, poi il boss finale.
- Ogni bioma introduce una meccanica propria, non solo un'estetica diversa.
- Validatore dei dati verde (`npm test`), `npm run sim` senza crash né blocchi.

## Contenuti

| Sistema | Obiettivo M3 | Note |
|---|---|---|
| Biomi | 4 + area finale | 1 Navata Allagata (correnti, onde) · 2 Canneto d'Ottone (canne d'organo che sparano a tempo: l'arena ha un ritmo) · 3 Biblioteca Muta (zone di silenzio che spengono le Voci; nemici che le rubano) · 4 Campanile Rovesciato (rintocchi a onda d'urto, stanze a conto alla rovescia, pavimento che crolla) |
| Nemici | 48 (12 per bioma) | Varianti per bioma dei ruoli base (dati) + nemici con IA propria del bioma |
| Mini-boss | 8 (2 per bioma) | A metà bioma, con 2–3 attacchi telegrafati |
| Boss | 12 (3 varianti per bioma) + finale | Sistema data-driven: ogni boss compone "verbi" d'attacco riutilizzabili con parametri propri; 2 fasi ciascuno, il finale 3 |
| Reliquie | 160 | +70: 36 comuni, 16 rare, 8 leggendarie, 10 uniche (da boss e stanze segrete) |
| Musica | adattiva completa | Tonalità, progressione e timbro per bioma; strati per intensità; tema del boss con variazione in seconda fase |

## Struttura della run
- Mappa per bioma come in M1 (strati, porte con ricompensa visibile), più corta: 7–9 stanze, mini-boss a metà, boss alla fine.
- Dopo il boss, il bioma successivo; dopo il quarto boss, l'area finale con il Silenzio.
- La difficoltà cresce con il bioma oltre che con lo strato.

## Ordine di lavoro (ogni blocco termina giocabile, con test e commit)
1. Struttura multi-bioma: definizione dei biomi nei dati, mappa per bioma, passaggio tra biomi, palette e nome del bioma, difficoltà per bioma.
2. Sistema di boss data-driven con verbi d'attacco; migrazione dell'Organaro; mini-boss.
3. Bioma 2 Canneto d'Ottone: meccanica, stanze, nemici, boss.
4. Bioma 3 Biblioteca Muta: meccanica, stanze, nemici, boss.
5. Bioma 4 Campanile Rovesciato: meccanica, stanze, nemici, boss; area finale e boss finale.
6. Reliquie a 160 (incluse le uniche) e musica per bioma.
7. Bot, simulazione, bilanciamento della run lunga, verifica nel browser.

## Esito (blocchi 1–7)

| Sistema | Fatto |
|---|---|
| Biomi | 4 + area finale, dati in `src/data/biomes.ts`; mappa per bioma (8–9 stanze, mini-boss a metà, riposo, anticamera, boss); cura del 40% tra un bioma e l'altro |
| Meccaniche | Navata: correnti e onde · Canneto: canne d'organo a tempo che colpiscono tutti, accordabili con lo scatto · Biblioteca: zone di silenzio che spengono le Voci e gli Accordi, ladri di Voci · Campanile: rintocchi ad anello, buche nel pavimento, stanze a conto alla rovescia · Soglia finale: tutte insieme |
| Nemici | 48 (12 per bioma), i nemici del Canneto attaccano a tempo; nuova IA "ladro" |
| Boss | 12 + 8 mini-boss + il Silenzio (3 fasi), tutti dati: 12 verbi d'attacco riutilizzabili (`src/data/bosses.ts`) |
| Reliquie | 160: 80 comuni, 48 rare, 22 leggendarie, 10 uniche (dai boss e dalle stanze segrete) |
| Musica | tema per bioma (`src/data/music.ts`): tonalità, timbri, percussioni; variazione per fase del boss |

Bilanciamento (bot aggressivo, 160 run): 25% di vittorie, 0 blocchi, 0 crash; run vinta in ~14 min di gioco del bot,
che con il rapporto bot/persona osservato in M1 (~1:3) stima 35–45 minuti per una persona.
Curva: profondità globale = strato + 4 per bioma; vita nemici +10% per strato; budget +3,5 per strato fino a 10, poi +1,5.

Da verificare a mano: leggibilità di anelli e zone di silenzio, durata reale della run, musica dei biomi.

## Dopo il playtest di M3
- Fatto: ogni oggetto raccoglibile ha uno sprite unico che rappresenta cosa è (candela, campana, corda, ancia, corona…):
  121 disegni in pixel art e 49 materiali in `src/data/itemArt.ts`, ogni oggetto ha disegno + materiale principale + accento,
  contorno del colore di rarità (reliquie) o Timbro (doni). Le categorie hanno un disegno proprio: dono (pacco con nastro,
  nel colore del Timbro), reliquia (reliquiario), Partitura (spartito arrotolato), Note (moneta), cura (cuore); si vedono
  su porte, piedistalli e oggetti non ancora scelti. Sprite anche in HUD, carte di scelta, pausa e notifiche.
- Fatto (anticipato da M6 su richiesta): tutti i testi delle schermate in font pixel (src/engine/pixelText.ts, font 5x7 con minuscole e accenti); resta in font normale solo il pannello di tuning F1 per lo sviluppo.
- Fatto: dalla schermata iniziale ogni run ha un seed casuale (niente campo seed, il seed non resta più nell'indirizzo).
- Per M4 (richiesta esplicita): il menu principale avrà la voce "run con seed scelto", per inserire un seed specifico.
