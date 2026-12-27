# Passaggi fra i livelli

Richiesta (2026-12-23): il cambio di livello era un taglio netto dopo il boss, e nel Sagrato non c'era niente che portasse alla Navata. Ora il passaggio è un luogo, sta nella storia e **si usa solo quando lo decide il giocatore**.

## Regola

- Sconfitto il boss, dopo circa un secondo il pavimento si apre. Non c'è un tempo limite: si può tornare nelle stanze già viste a prendere ciò che si è lasciato, e il passaggio resta aperto.
- Si scende con **Interagisci**, non passandoci sopra.
- Appena si apre, la run si salva col boss già sconfitto.
- L'ordine dei biomi resta quello di prima. Dopo il Silenzio non c'è passaggio: la run finisce o riparte "Da capo".

## I cinque passaggi

| Verso | Passaggio | Perché |
|---|---|---|
| Navata Allagata | **La pozza sotto la vetrata** del Sagrato: ci si tuffa | la cattedrale è sommersa. Un arco di pietra è stato provato e scartato dall'utente |
| Canneto d'Ottone | **La Canna Maestra**: la bocca di una canna d'organo, con l'acqua che ci cola dentro | l'acqua della Navata scende nella fonderia |
| Biblioteca Muta | **La Scala dei Libri**: scaffali che scendono a spirale | |
| Campanile Rovesciato | **La Campana Capovolta**: una campana con la bocca in alto e la sua corda | il Silenzio ha capovolto le campane |
| Il Silenzio | **La Pausa**: uno strappo nero in cui cadono le righe del pentagramma | |

## Il tuffo

Prima l'eroe affondava e spariva; ora si tuffa (1,3 secondi, `DESCEND_TICKS`): due passi fino al bordo, si raccoglie con le braccia indietro, salta ad arco girando con le mani giunte ed entra di testa. Si parte sempre un po' di lato, così il tuffo si vede di profilo. I tempi sono `DIVE_STEP`, `DIVE_LEAP` e `DIVE_IN` in `World`.

- **Pozza del Sagrato**: il corpo sparisce sotto il pelo dell'acqua, poi corona di schizzi, getto al centro, onde e tonfo.
- **Altri passaggi**: cade verso il fondo rimpicciolendo; schizza acqua (Canneto), pagine (Biblioteca), faville col rintocco (Campanile). Nella Pausa non schizza niente: un cerchio si chiude.
- Le pose sono i tag `dive_ready` e `dive_fly` di `heroes.lua`, usati di profilo; la rotazione la fa il gioco a scatti di 15 gradi. I costumi seguono.

## La discesa

3,4 secondi, un tasto qualsiasi la salta. L'eroe continua il tuffo di testa, si raddrizza e alla fine si rituffa verso il fondo; le sue Voci cadono dietro in ritardo, come un canone; a metà la parete diventa quella del bioma nuovo. In basso i cinque movimenti sono note che scendono sul pentagramma. Dal Sagrato la discesa è sott'acqua: la superficie si allontana e salgono le bolle.

## Dove sta

- Regole: `sim/world.gd` (`passage`, `descending`, `PASSAGE_WAIT`, `PASSAGE_OPEN`, `DESCEND_TICKS`, `dive`). Il bot scende appena ha raccolto tutto.
- Vista: `view/passages.gd` (`dive_pose`, `draw_dive`, `draw_splash`), `view/descent_scene.gd`, tonfo e onde in `sagrato_view.gd` (`_dive`).
- Arte: `art/aseprite/passaggi.lua` → `assets/passages/`. Testi: `data/json/passages.json`.
- Test: `tests/test_passages.gd`, `test_app.gd::test_passaggio_salva_e_scende`.

## Scossa dello schermo

Colpi, Accordi, reazioni e uccisioni passano da `Fx._hit_trauma`: hanno un tetto e si «stancano» (`tired`). Il primo Accordo si sente, una raffica lascia lo schermo fermo. Anche lampi e scintille degli Accordi calano, e le scritte «ACCORDO!» ravvicinate diventano una sola che conta. Ferite, parate e mosse dei boss scuotono come prima.
