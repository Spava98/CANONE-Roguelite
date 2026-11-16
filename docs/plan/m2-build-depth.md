# M2 — Profondità di build

Riferimento: piano generale §4 e §7 (riga M2). M1 è approvata.

## Criteri di accettazione (dal piano generale)
- Almeno 10 sinergie a 3 pezzi documentate (`docs/sinergie.md`) e verificate da test automatici.
- Il bot completa 1000 run senza crash né blocchi (`npm run sim -- 1000`).
- Ogni Strumento ha un piano di gioco distinto, non solo numeri diversi.

## Contenuti di M2

| Sistema | Quantità | Note |
|---|---|---|
| Strumenti | 4 | Diapason (mischia + parata a tempo), Arco (carica, note conficcate da far detonare), Campane (posi campane e le percuoti; le Voci le ri-percuotono), Metronomo (raggio tenuto, impulsi sul battito che crescono). Gli Arrangiamenti restano in M4. |
| Stati | 8 | Bruciatura, Carica, Sanguinamento, Veleno, Stordimento, Bagnato, Segno, Fragile |
| Reazioni tra stati | 7 | Elettrocuzione, Vapore, Miasma, Emorragia, Squarcio, Risonanza, Plasma |
| Timbri | 6 × 8 doni = 48 | + Archi (sanguinamento/critici), Legni (veleno/crescita), Percussioni (stordimento/onde d'urto), Coro (Segno/Voci) |
| Duetti | 8 | Compaiono quando hai doni di due Timbri diversi |
| Reliquie | 90 | 44 comuni, 32 rare, 14 leggendarie; almeno 30 cambiano le regole; alcune legate a uno Strumento |
| Dissonanze | 12 | Maledizioni con contropartita; arrivano da porte maledette ed eventi |
| Fusioni | 8 | Due reliquie precise si fondono in una più forte a fine stanza |
| Partiture | 8 | Abilità attiva in uno slot, caricata dal Fiato |
| Affissi élite | 6 | Corazzato, Rapido, Furioso, Gemello, Esplosivo, Vampiro; stanze élite con ricompensa migliore |
| Eventi | 10 | Scelte con costi e conseguenze, alcune morali |
| Stanze segrete | sì | Una crepa nel muro, da aprire a stanza libera; dentro una ricompensa rara |

## Decisioni
- **Controlli:** il clic destro diventa l'abilità speciale dello Strumento (parata, detonazione, posa campana, battuta). Lo scatto resta su Spazio/Shift. `Q` usa la Partitura. Gamepad: `B` speciale, `LB` Partitura, `Y` interagisci.
- **Scelta dello Strumento:** nella schermata del titolo; l'URL condivisibile include seed e Strumento.
- **Tipo di colpo:** i colpi dell'arma diventano `weapon` (prima `melee`), perché non tutte le armi sono in mischia.

## Ordine di lavoro (ogni blocco termina giocabile, con test e commit)
1. Strumenti e Voci che li ripetono.
2. Stati, reazioni, Timbri e Duetti.
3. Reliquie a 90, Dissonanze, Fusioni.
4. Fiato e Partiture, élite, eventi, stanze segrete.
5. Interfaccia, bot per tutte le armi, sinergie documentate e testate, 1000 run, bilanciamento.
