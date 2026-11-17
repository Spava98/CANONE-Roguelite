# M6 — Rifinitura

## Obiettivo
Portare CANONE a versione 1.0: bilanciamento misurato, opzioni di accessibilità, prestazioni stabili anche nell'endless profondo e un tutorial che insegni le Voci senza interrompere il gioco.

## Criteri di accettazione (dal piano generale)
- Nessun oggetto con pick-rate o win-rate fuori soglia senza un motivo scritto.
- 60 fps stabili nello scenario peggiore dell'endless.

## Contenuti

| Sistema | Contenuto | Note |
|---|---|---|
| Telemetria | report per reliquia, dono e Strumento | win-rate corretto per la profondità a cui l'oggetto è stato preso (chi arriva lontano trova più oggetti: il win-rate grezzo mente) |
| Bilanciamento | ritocchi ai valori fuori soglia, Strumenti più vicini tra loro | soglia: ≥ 30 prese e scarto dall'atteso oltre ±12 punti |
| Accessibilità | scossa, lampi, palette per daltonismo (3), velocità del gioco, contrasto dei telegrafi, aiuto alla mira | tutto nelle Opzioni e nel profilo |
| Prestazioni | banco di prova "endless peggiore" (giro 3, stanza piena) | misura di simulazione e disegno, ottimizzazioni dove serve |
| Tutorial | suggerimenti contestuali nella prima run (movimento, attacco, scatto, Voci, Accordo, Fiato, porte, negozio) | in font pixel, una volta sola, disattivabili e riattivabili |
| Testi | controllo che tutto il testo a schermo sia in font pixel | richiesta del playtest di M3 |

## Ordine di lavoro (ogni blocco termina giocabile, con test e commit)
1. Telemetria: profondità di acquisto, win-rate atteso, report degli scarti.
2. Bilanciamento degli scarti e degli Strumenti; nuova misura.
3. Accessibilità: opzioni, palette, velocità, lampi.
4. Prestazioni: banco "endless peggiore", profilo, ottimizzazioni.
5. Tutorial contestuale.
6. Controllo dei testi, verifica completa, versione 1.0.0.

## Esito (17/11/2026)
- **Telemetria:** `npm run sim -- 1000 telemetria out=file.md` registra il bioma in cui ogni reliquia e dono viene preso; l'atteso è il win-rate di chi raggiunge quel bioma (per le reliquie di uno Strumento, solo le run con quello Strumento), corretto per lo scarto medio di tutti gli oggetti. Report completo in [m6-telemetria.md](m6-telemetria.md).
- **Bot:** sceglieva sempre la prima carta, quindi non prendeva mai i Duetti (8 doni mai visti in 1000 run). Ora sceglie Duetto, poi rarità più alta: le vittorie del bot passano dal 29% al 42% a parità di gioco, quindi i numeri di M3–M5 vanno letti con il bot vecchio.
- **Bilanciamento:**
  - Strumenti da 19/25/33/40% a 38/41/43/45% (Diapason +36% di danno, Arco +9%, crescita dell'impulso del Metronomo 0,4→0,25).
  - Tritono e Cuore di pietra (niente cure): il riposo alle fontane e tra i biomi ora cura comunque.
  - Ritoccate 8 reliquie e doni.
  - Restano 9 oggetti fuori soglia, ciascuno con il motivo scritto nel report.
- **Blocchi corretti:** gli oggetti caduti in una buca del Campanile tornano sul bordo (1 run bloccata su 1000 prima della correzione, 0 dopo).
- **Curva del Contrappunto col bot nuovo (120 run per grado):**

  | Grado | Vittorie |
  |---|---|
  | 0 | 42% |
  | 8 | 16% |
  | 16 | 18% |
  | 32 | 2% |
  | 64 | 0%; 6% con 20 leggendarie iniziali |
- **Accessibilità:** opzioni per lampi, correzione dei colori (protanopia, deuteranopia, tritanopia, con filtri di daltonizzazione), velocità del gioco (60–100%), telegrafi marcati, mira assistita del gamepad e suggerimenti; il menu delle opzioni è compatto.
- **Prestazioni:** scenario peggiore (giro 3 dell'endless, 110 reliquie, 300 nemici, 1000 proiettili, fino a 2000 particelle) da circa 12 a circa 9 ms per frame nel picco, sotto 7 in media, misurato nel browser. Modifiche: alone dei proiettili con un tetto, fulmini, numeri del danno e anelli con un tetto, particelle e proiettili disegnati a gruppi. Un tick di simulazione nello stress resta sotto i 4 ms (test).
- **Tutorial:** 11 suggerimenti contestuali in font pixel (movimento, attacco, Voci, scatto, Accordo, oggetti, porte, Fiato, negozio, eventi, boss), varianti per gamepad, in coda uno alla volta, una volta sola; disattivabili e riattivabili dalle Opzioni. I profili che avevano già giocato non li ricevono.
- **Testi:** controllo nel DOM: nessun testo fuori dal font pixel in menu, opzioni, codex, pausa e riepilogo.
- **Versione 1.0.0**, 223 test verdi, typecheck pulito.
