# Explication détaillée : Détection de fronts et encodeurs rotatifs

## 1. Circuit de détection de fronts (réponse au schéma fourni)

### Schéma :
```
Signal A ──┬──[D Q]──────┬──[D Q]──────┬─── ???
           │     FF1     │     FF2     │
         CLK ────┴────── CLK ───┴──────┘
```

### Le bloc "???" est une porte logique ET-NON combinée :

**Pour détecter un FRONT MONTANT :**
```
E_rising = Q_FF1 AND (NOT Q_FF2)
         = A_actuel AND (NOT A_précédent)
         = '1' AND '0'  → TRUE quand front montant
```

**Pour détecter un FRONT DESCENDANT :**
```
E_falling = (NOT Q_FF1) AND Q_FF2
          = (NOT A_actuel) AND A_précédent
          = '0' AND '1'  → TRUE quand front descendant
```

### Chronogramme exemple :
```
CLK    : _|‾|_|‾|_|‾|_|‾|_|‾|_|‾|_
A      : _____|‾‾‾‾‾‾‾‾‾‾‾|______
Q_FF1  : ________|‾‾‾‾‾‾‾‾|_____  (A retardé de 1 cycle)
Q_FF2  : ___________|‾‾‾‾‾|_____  (A retardé de 2 cycles)
Rising : _________|‾|__________  (Front montant détecté)
Falling: ________________|‾|____  (Front descendant détecté)
```

## 2. Encodeur rotatif en quadrature

### Principe :
Un encodeur rotatif génère deux signaux A et B déphasés de 90° (quadrature).
L'ordre des transitions indique le sens de rotation.

### Séquence pour rotation HORAIRE (incrément) :
```
Étape    A  B   Transition
  0      0  0   (repos)
  1      1  0   ← Front montant sur A, B=0  → INCRÉMENTER
  2      1  1   
  3      0  1   ← Front descendant sur A, B=1 → INCRÉMENTER
  4      0  0   (retour au début)
```

**Chronogramme rotation horaire :**
```
    ┌───┐   ┌───┐
A : ┘   └───┘   └───
      ┌───┐   ┌───┐
B : ──┘   └───┘   └─
    ↑       ↑
    Inc     Inc
```

### Séquence pour rotation ANTIHORAIRE (décrément) :
```
Étape    A  B   Transition
  0      0  0   (repos)
  1      0  1   ← Front montant sur B, A=0  → DÉCRÉMENTER
  2      1  1   
  3      1  0   ← Front descendant sur B, A=1 → DÉCRÉMENTER
  4      0  0   (retour au début)
```

**Chronogramme rotation antihoraire :**
```
      ┌───┐   ┌───┐
A : ──┘   └───┘   └─
    ┌───┐   ┌───┐
B : ┘   └───┘   └───
    ↑       ↑
    Dec     Dec
```

## 3. Conditions de détection implémentées

### Dans le code VHDL `encoder_handler.vhd` :

```vhdl
-- Détection des fronts
s_ch_a_rising  <= r_ch_a_sync and not r_ch_a_delayed;  -- A actuel=1, A précédent=0
s_ch_a_falling <= not r_ch_a_sync and r_ch_a_delayed;  -- A actuel=0, A précédent=1
s_ch_b_rising  <= r_ch_b_sync and not r_ch_b_delayed;  -- B actuel=1, B précédent=0
s_ch_b_falling <= not r_ch_b_sync and r_ch_b_delayed;  -- B actuel=0, B précédent=1

-- Logique d'incrémentation/décrémentation
if s_ch_a_rising = '1' and r_ch_b_sync = '0' then
    r_counter <= r_counter + 1;  -- Condition 1 : Front montant A, B bas
    
elsif s_ch_a_falling = '1' and r_ch_b_sync = '1' then
    r_counter <= r_counter + 1;  -- Condition 2 : Front descendant A, B haut
    
elsif s_ch_b_rising = '1' and r_ch_a_sync = '0' then
    r_counter <= r_counter - 1;  -- Condition 3 : Front montant B, A bas
    
elsif s_ch_b_falling = '1' and r_ch_a_sync = '1' then
    r_counter <= r_counter - 1;  -- Condition 4 : Front descendant B, A haut
end if;
```

## 4. Table de vérité complète

| État précédent | État actuel | Front    | Autre signal | Action       |
|----------------|-------------|----------|--------------|--------------|
| A=0, B=X       | A=1, B=0    | A montant| B=0          | Incrémenter  |
| A=1, B=X       | A=0, B=1    | A descend| B=1          | Incrémenter  |
| A=X, B=0       | A=0, B=1    | B montant| A=0          | Décrémenter  |
| A=X, B=1       | A=1, B=0    | B descend| A=1          | Décrémenter  |

## 5. Avantages de cette approche

1. **Synchronisation** : Évite les problèmes de métastabilité
2. **Détection précise** : Capture chaque détent de l'encodeur
3. **Bidirectionnel** : Gère automatiquement les deux sens
4. **Paramétrable** : Taille du compteur configurable via generic
5. **Débordement automatique** : Le type `unsigned` gère le wraparound

## 6. Simulation et test

### Pour simuler avec ModelSim :
```bash
# Compiler les fichiers
vcom encoder_handler.vhd
vcom encoder_handler_tb.vhd

# Lancer la simulation
vsim encoder_handler_tb

# Ajouter les signaux à observer
add wave -radix unsigned sim:/encoder_handler_tb/s_count
add wave sim:/encoder_handler_tb/s_ch_a
add wave sim:/encoder_handler_tb/s_ch_b
add wave sim:/encoder_handler_tb/dut/s_ch_a_rising
add wave sim:/encoder_handler_tb/dut/s_ch_a_falling

# Exécuter
run -all
```

### Sur la carte DE10-Nano :
1. Tourner l'encodeur gauche → LEDs mezzanine changent (10 bits)
2. Tourner l'encodeur droit → LEDs DE10 changent (8 bits)
3. Observer l'incrémentation/décrémentation en binaire

## 7. Diagramme d'état

```
          Rotation horaire (CW)
    ┌────────────────────────────┐
    │                            │
    ↓                            │
  ┌────┐  A↑,B=0  ┌────┐  A↓,B=1  ┌────┐
  │ 00 ├─────────→│ 10 ├─────────→│ 11 │
  └──┬─┘          └────┘          └─┬──┘
     │    B↑,A=0     ↑    B↓,A=1    │
     │               │               │
     └───────────────┴───────────────┘
       Rotation antihoraire (CCW)
```

Cette implémentation suit exactement les spécifications du projet !
