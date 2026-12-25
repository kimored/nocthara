# Stato (1.4.1)
## Cambiato nella 1.4.1
- Installato e avviato dall'autore su un telefono vero (1.4.0)
- Telefono: si attacca solo col tasto (il primo dito contava come clic del mouse) · joystick allineato allo schermo (era ruotato di 45° dalla prima versione) · "indietro" apre la pausa invece di chiudere il gioco · al rientro da un'altra app si riparte in pausa
- Arene: con i cancelli chiusi Passo d'Ombra, Catena ed Eclissi portavano il ninja fuori dalla stanza; ora mira e abilità non attraversano pareti e cancelli, e una rete di sicurezza riporta dentro
- Mani rifatte: cinque dita vere con tre falangi, guanto a mezze dita, placca con la luna; pugnali con anello al pomo e doppia presa rovescia; tutti gli attacchi e le abilità riscritti su questa presa, polsi e gomiti dentro limiti umani
- Giro del pugnale: ruota attorno all'indice con la mano che si apre e si richiude, scia leggera nel menù
- Scie delle lame: stessa lunghezza a 30, 60 e 120 fotogrammi al secondo (prima dipendeva dallo schermo), nessun pannello di luce in scatti e teletrasporti
- Ninja nel menù e nell'inventario: riposo di 16 s con inerzia di ogni parte, quattro gesti alternati, brezza su sciarpa e capelli, battito di ciglia; guardia in partita rifatta con lo stesso metodo
- Prove dopo le mani nuove: 669 controlli di flusso, 0 errori; 15 dungeon completi del bot, 14 vinti e uno perso contro il custode (senza invulnerabilità in 4); 270 gesti interrotti a metà, dita sempre richiuse
- Prove prima delle mani: 21 dungeon completi vinti dal bot (protagonista invulnerabile in 20) e 21 sfide dirette al terzo custode, mai fuori dall'arena; una sola esitazione, del bot contro uno spigolo

## In prova: modalità orda
- `prova_orda.sh` crea un'app separata (`com.nocthara.game.orda`, preset "Android Orda") col pulsante PROVA ORDA: 40, 60 e 100 nemici vivi per 25 s ciascuno nell'arena delle Catacombe, poi una schermata coi risultati (`scripts/world/orda.gd`). Nella build normale il pulsante non c'è; sul PC si prova con `-- --orda --nosave`
- Da fare: leggere i risultati del telefono dell'autore e scegliere il numero di nemici della modalità

## Provato (automaticamente o su schermate)
- Dieci nemici, tre custodi e nove armi nel nuovo stile, visti da davanti, dietro, dall'alto, nelle animazioni e in gioco nei tre dungeon
- Tolto il cerchio fisso sotto il protagonista (restano solo gli effetti brevi delle mosse)
- Prova di carico su RTX 5070 a 1600×900, contorni al massimo, 100 nemici, stesso momento: Catacombe 83 FPS (vecchi modelli 80–82), Santuario 78 (vecchi 69)
- Renderer mobile **sul PC**, 50 nemici: Catacombe 129 FPS (vecchi 129), Santuario 127 (vecchi 119); non dice nulla sui telefoni
- Sette partite su tre dungeon completate dal bot fino al custode (protagonista invulnerabile), nessun errore di script
- Corretto: il ninja si incollava agli spigoli presi quasi di fronte; i nemici si infilavano in fessure troppo strette. Controllo fisico su 360 dungeon: 40.000 tragitti, 2 incastri (prima 31 su 20.000), nessuno fra una stanza e l'altra
- 289 pulsanti, salvataggi, touch simulato, ripresa: 0 errori; 400 piante di dungeon, nessuna irraggiungibile
- File esportati: eseguibile avviato, due dungeon caricati dal pacchetto PC con tutti i nuovi mostri; APK firmato e completo

## Da verificare a mano
- Sensazione di colpi, scatti e Frenesia; difficoltà con giocatori reali; ascolto dell'audio
- Telefono vero: prestazioni, temperatura, tacca, vibrazione, comandi della 1.4.1
- Gamepad fisico · PC di fascia media · iOS (serve un Mac)

## Prossimi passi possibili
- Portare ambienti e oggetti di scena allo stesso livello di dettaglio dei personaggi
- Chiave di rilascio e AAB · altri nemici e varianti di stanza
