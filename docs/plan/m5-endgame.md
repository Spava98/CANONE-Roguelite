# M5 — Endgame

## Obiettivo
Dare un motivo per giocare dopo la prima vittoria: difficoltà scelta dal giocatore, sfide uguali per tutti, run riproducibili da codice, una modalità senza fine e il finale vero.

## Criteri di accettazione (dal piano generale)
- La sfida giornaliera è identica su due browser diversi: non dipende dal profilo (sblocchi, potere permanente).
- Un codice seed riproduce la run: stessa mappa, stesse offerte (test sul registro delle offerte).
- Il Contrappunto massimo è battibile dai bot solo con build forti: curva di vittoria misurata per grado.

## Contenuti

| Sistema | Contenuto | Note |
|---|---|---|
| Contrappunto | 16 modificatori, 64 gradi | si sblocca con la prima vittoria; scelto al Leggio; Echi ×(1 + 3% per grado); premio per ogni nuova soglia battuta con uno Strumento |
| Codici seed | `seed · personaggio · Strumento · Arrangiamento · Contrappunto · pool` | si copiano dal riepilogo e si incollano nel menu; un codice con contenuti non sbloccati gioca la run "fuori classifica" (niente Echi) |
| Giornaliera | seed dalla data UTC, configurazione dalla data, 4 gradi di Contrappunto | pool completo e senza potere permanente; un solo tentativo ufficiale; punteggio e codice-risultato |
| Settimanale | seed dalla settimana ISO + un mutatore tra 8 | stesse regole della giornaliera, tentativi liberi, record personale |
| Endless | "Da capo" dopo il Silenzio | si ricomincia dalla Navata con la build; ogni giro: profondità +20 e 4 gradi di Contrappunto casuali in più |
| Finale vero | condizione: una vittoria con ciascuno dei 4 Strumenti | dopo il Silenzio appare la Prima Voce (boss finale vero a 3 fasi); epilogo e frammenti di lore; epilogo extra se vinto con Contrappunto ≥ 32 |

## Contrappunto (16 modificatori)
Ogni modificatore è un dato: nome, gradi, effetto per grado su un insieme comune di regole (`RunRules`), riusato anche dai mutatori settimanali e dai giri di endless.

| Modificatore | Gradi | Effetto per grado |
|---|---|---|
| Corazza | 5 | vita dei nemici +15% |
| Ferocia | 5 | danno dei nemici +20% |
| Fretta | 4 | velocità dei nemici +8% |
| Élite diffuse | 4 | probabilità di affisso élite +10% (e un'élite in più nelle stanze élite) |
| Folla | 5 | budget di nemici +12% |
| Boss ostinati | 3 | vita dei boss +20%, pause tra gli attacchi −10% |
| Usura | 4 | prezzi +25% |
| Avarizia | 3 | Note dalle ricompense −20% |
| Pelle sottile | 3 | invulnerabilità dopo un colpo −25% |
| Voci fragili | 4 | danno delle Voci −15% |
| Digiuno | 5 | cure −15% |
| Cronometro | 4 | conto alla rovescia in ogni stanza di combattimento (120/90/60/45 s), allo scadere un rintocco |
| Silenzio crescente | 2 | 1 o 2 zone di silenzio intermittenti per stanza |
| Fragilità | 5 | vita massima −8% |
| Proiettili rapidi | 4 | velocità dei proiettili nemici +12% |
| Telegrafi brevi | 4 | caricamento degli attacchi nemici −8% (mai sotto i 350 ms della checklist del feel) |

## Ordine di lavoro (ogni blocco termina giocabile, con test e commit)
1. Regole di run e Contrappunto: dati, applicazione nella simulazione, scelta al Leggio, Echi e soglie nel profilo.
2. Codici seed: formato, parsing, menu "Run da codice", copia dal riepilogo, test di riproducibilità.
3. Giornaliera e settimanale: seed dal calendario UTC, mutatori, tentativo ufficiale, punteggio, record.
4. Endless: "Da capo", scalatura per giro, risultato nel profilo.
5. Finale vero: la Prima Voce, epiloghi, lore e dialoghi.
6. Curva del Contrappunto con i bot (gradi 0/8/16/32/64), bilanciamento, verifica nel browser, versione 0.5.0-M5.
