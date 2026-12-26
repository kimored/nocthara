# NOCTHARA — Armeria V1
Prototipo isolato, nessuna modifica a game/, orda/ o vivo/. Basato sulla V14 dell'arena, non sul Dungeon Vivente. 
- Tre pulsanti di arma; pugnali originali, banchi 1–4 per tutte le dieci skill, selettore finale per le tre ultimate.
- Katana: modello originale, IK a due mani, combo a quattro colpi, Lama Silente, Luna Spezzata, Contrattacco, Tempesta delle Lame. Concentrazione da fine combo, schivate perfette e parata; a 100% potenzia una delle mosse offensive.
- Falce: modello originale nero/viola, scariche a geometria condivisa a ogni colpo, combo ampia, quattro tecniche dedicate.
- Prova libera con 0/6/16/24 mob, rigenerazione di sicurezza e azzera cooldown. Non è il bilanciamento della campagna.
- Shader scie, archi e bagliori neon comuni esclusivamente nella build Lab; nessuna luce aggiunta per i fulmini.
- Build: python lab/prepare.py; godot --headless --path lab-build --import; godot --headless --path lab-build --fixed-fps 60 --quit-after 6000 -- --mobile --lab-test
- Le animazioni procedurali sono una prima iterazione; il test headless prova input e callback, non la resa visiva o gli FPS Android.
