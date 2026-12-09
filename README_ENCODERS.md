# Gestion des Encodeurs - Écran Magique

## Explication du schéma de détection de fronts

Le schéma fourni montre un circuit classique de détection de fronts utilisant deux bascules D :

```
A ──┬──[D Q]───┬──[D Q]───┬── [???] ── E
    │   CLK    │   CLK    │
    └──────────┴──────────┘
```

### Fonctionnement :

1. **Première bascule** : Capture l'état actuel du signal A à chaque front d'horloge
2. **Deuxième bascule** : Stocke l'état précédent de A (retardé d'un cycle d'horloge)
3. **Bloc "???"** : Porte logique qui compare les deux états :
   - **Front montant** : `A_actuel = '1' AND A_précédent = '0'`
   - **Front descendant** : `A_actuel = '0' AND A_précédent = '1'`

## Conditions de détection pour l'encodeur

Un encodeur rotatif génère deux signaux en quadrature (A et B déphasés de 90°).

### Incrémenter (rotation horaire) :
1. Front montant sur A **ET** B à l'état bas
2. Front descendant sur A **ET** B à l'état haut

### Décrémenter (rotation antihoraire) :
1. Front montant sur B **ET** A à l'état bas
2. Front descendant sur B **ET** A à l'état haut

## Implémentation VHDL

### Fichiers créés :

1. **`encoder_handler.vhd`** : Composant paramétrable pour gérer un encodeur
   - Generic `G_COUNTER_WIDTH` : Taille configurable du registre
   - Détection des 4 conditions (2 pour incrément, 2 pour décrément)
   - Synchronisation des entrées pour éviter les métastabilités

2. **`encoder_handler_tb.vhd`** : Banc de test (testbench)
   - Simule les rotations horaires et antihoraires
   - Vérifie le comportement du compteur
   - Teste les débordements (wraparound)

3. **`telecran.vhd`** : Fichier principal modifié
   - Instanciation de deux encodeurs (gauche et droite)
   - Encodeur gauche : 10 bits → affichage sur LEDs mezzanine
   - Encodeur droit : 8 bits → affichage sur LEDs DE10

## Architecture du circuit

```
       ┌─────────────────────────┐
A ─────┤ Sync FF ├─ r_ch_a_sync ├───┬─── s_ch_a_rising  (AND avec NOT delayed)
       └─────────────────────────┘   │
                                      ├─── s_ch_a_falling (AND inversé)
       ┌─────────────────────────┐   │
   ────┤ Delay FF├─r_ch_a_delayed├───┘
       └─────────────────────────┘

       ┌─────────────────────────┐
B ─────┤ Sync FF ├─ r_ch_b_sync ├───┬─── s_ch_b_rising
       └─────────────────────────┘   │
                                      ├─── s_ch_b_falling
       ┌─────────────────────────┐   │
   ────┤ Delay FF├─r_ch_b_delayed├───┘
       └─────────────────────────┘

                   ↓
         ┌─────────────────┐
         │ Logic combinatoire │
         │  4 conditions    │
         └─────────────────┘
                   ↓
              r_counter
         (unsigned counter)
```

## Utilisation

### Simulation (ModelSim/Questa) :
```bash
vlib work
vcom encoder_handler.vhd
vcom encoder_handler_tb.vhd
vsim encoder_handler_tb
run -all
```

### Synthèse (Quartus) :
1. Ajouter `encoder_handler.vhd` au projet
2. Compiler le projet
3. Programmer la carte
4. Tourner les encodeurs et observer les LEDs

### Observation :
- **LEDs mezzanine (10 LEDs)** : Position X (encodeur gauche)
- **LEDs DE10 (8 LEDs)** : Position Y (encodeur droit)

## Prochaines étapes

1. ✅ Gestion des encodeurs
2. ⏳ Génération des signaux vidéo
3. ⏳ Gestion du pixel curseur
4. ⏳ Mémorisation du tracé (DPRAM)
5. ⏳ Affichage complet

## Notes importantes

- Les entrées d'encodeur sont synchronisées pour éviter les problèmes de métastabilité
- Le compteur utilise le type `unsigned` pour gérer automatiquement les débordements
- La taille du compteur est configurable via le generic `G_COUNTER_WIDTH`
- Les deux encodeurs peuvent avoir des tailles différentes (10 bits pour X, 8 bits pour Y)
