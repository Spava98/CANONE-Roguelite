class_name WeaponState
extends RefCounted
## Stato dell'arma di un attore (giocatore o Voce). Porting di WeaponState e createWeaponState.

## Azione in corso: "swing", "parry", "shoot", "detonate", "strike", "place", "beamOn", "beamOff", "battuta", "cancel" o "".
var act := ""
var t := 0
var idx := 0
var dx := 1.0
var dy := 0.0
var value := 0.0
## 0 nessuna, 1 caricamento, 2 attivo, 3 recupero (per il disegno).
var phase := 0
## Insieme degli id già colpiti dall'azione in corso.
var hit_set := {}
## Moltiplicatore dell'azione in corso (Ancia spezzata, Corona, parata riuscita).
var mult := 1.0
## L'azione in corso genera un'onda d'urto al primo impatto (Corona).
var burst := false
var combo := 0
var combo_timer := 0
var charge := 0.0
## Arpa: tick che mancano alla prossima nota (con la virgola) e da quanti tick si suona senza fermarsi.
var fire_cd := 0.0
var hold := 0
## Campane: distanza della mira in questo momento (dove cadrebbe la prossima campana).
var reach := 60.0
var charging := false
var parry := 0
var cd := 0
var beam := false
var beam_tick := 0
var streak := 0
## Metronomo: tick che restano prima di perdere la serie a raggio spento.
var streak_t := 0


func is_busy() -> bool:
	return act != "" or charging or beam
