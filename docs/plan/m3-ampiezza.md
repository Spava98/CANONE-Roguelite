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
