# Communication par courants porteurs en ligne (CPL) — modulation OOK

Projet multidisciplinaire II (TRAN-H201), BA2, École polytechnique de Bruxelles (ULB), année académique 2026–2027.

Ce dépôt rassemble tout ce qui a servi à réaliser notre système CPL : le code (interface PC et firmware Arduino), les cartes électroniques (projets KiCad, fichiers de fabrication, modèles SPICE) et les boîtiers (OpenSCAD et STL). Il accompagne notre rapport de mi-parcours.

**Équipe :** Zakaria Ahandoc, Sajid Bal, Sébastien Demonty, Halit Isljami, Nessim Mettioui, Mohamed Yassir Oulad Jillali
**Superviseur :** Robin Byl

---

## Le projet en bref

Le système transmet du **texte et des images** d'un ordinateur à un autre **à travers le réseau électrique** d'un bâtiment.

```
PC ──USB── Arduino Due ── émetteur ── coupleur STEVAL ══ secteur 230 V ══ coupleur STEVAL ── récepteur ── Arduino Due ──USB── PC
           (trames, PWM)  (filtre + ampli)                                             (2 passe-bande)  (démodulation)
```

- **Modulation :** tout-ou-rien (OOK) sur une porteuse de **100 kHz**.
- **Débits :** 10, 25 et 50 kbit/s.
- **Protocole de trame :** `SOT 0xF0` · type (`0x8F` texte, `0xF8` image N/B, `0x55` image 256 couleurs) · taille · données · `EOT 0x0F`. Chaque octet est envoyé avec un bit de start et un bit de stop, soit 10 bits par octet.
- **Couplage au secteur :** cartes STEVAL-XPLM01CPL fournies.

### Émetteur
- L'Arduino Due génère la porteuse par PWM matérielle : 84 MHz / 840 = 100 kHz, sur la broche D6.
- Un timer cadence les bits.
- Un **filtre passe-bas Sallen-Key d'ordre 2 (Butterworth, f_c ≈ 124 kHz)** transforme le signal carré en une onde quasi sinusoïdale. La 3ᵉ harmonique est ramenée à −23,5 dB de la porteuse.
- Un amplificateur **AD8397** fournit le courant demandé par le coupleur (impédance d'environ 10 Ω).

### Récepteur
- Les mesures sur le réseau montrent que la porteuse ne dépasse pas 0,33 V crête à 5 m de l'émetteur, alors que les raies à 7 et 17 kHz atteignent jusqu'au double.
- Deux **filtres passe-bande Sallen-Key en cascade** (MCP6021, variante à une seule valeur de résistance, m = 1) amplifient la porteuse d'un facteur ~5 et atténuent la raie à 7 kHz de 49 dB.
- Le signal est ensuite recentré sur 1,65 V pour l'entrée analogique A0 de la Due.
- La démodulation est logicielle : ADC en continu par DMA, détection d'enveloppe, seuil adaptatif, puis lecture de chaque bit en son milieu.

### État au premier quadrimestre
- La transmission est validée de **10 à 50 kbit/s entre deux prises voisines**, sur prototype en platine d'essai. La transmission entre prises éloignées est prévue au second quadrimestre.
- Le PCB récepteur est en cours d'assemblage.
- Le PCB émetteur sera soudé dès l'arrivée de ses derniers composants, retardés par le fournisseur.
- Les boîtiers sont en cours d'impression 3D : celui du récepteur est imprimé.

---

## Contenu du dépôt

```
.
├── code/                     Logiciel (projet PlatformIO + interface Python)
│   ├── interface_cpl.py      Interface graphique PC (émetteur / récepteur)
│   ├── mock_arduino.py       Simulateur d'Arduino pour tester l'interface sans carte
│   ├── src/main_tx.cpp       Firmware émetteur (PWM 100 kHz, timer de bits, texte et images)
│   ├── src/main_rx.cpp       Firmware récepteur (ADC + DMA, enveloppe, seuil adaptatif)
│   ├── src/test_porteuse.cpp Porteuse continue réglable (mesures)
│   ├── src/test_seul.cpp     Émission autonome en boucle (mesures aux poteaux)
│   ├── platformio.ini        Environnements emitter / receiver / test_*
│   └── README.md             Documentation détaillée du code et du protocole USB
├── pcb/
│   ├── emetteur/             Projet KiCad de la carte émettrice
│   │   ├── cpl_pcb.kicad_sch / .kicad_pcb / .kicad_pro
│   │   ├── gerbers.zip       Fichiers de fabrication
│   │   ├── cpl_pcb.csv       Liste des composants
│   │   ├── ad_pin9to4.pretty Empreinte de l'AD8397
│   │   └── spice model/      Modèles SPICE (AD8397, MCP6021)
│   └── recepteur/            Projet KiCad de la carte réceptrice
│       ├── cpl_rcp_pcb.kicad_sch / .kicad_pcb / .kicad_pro
│       ├── gerber.zip        Fichiers de fabrication
│       ├── spice model/      Modèle SPICE du MCP6021
│       └── source_mesure.*, mesure_25kbits.txt   Signal mesuré, rejoué en simulation
└── boitiers/
    ├── boitier_emetteur.scad / .stl
    └── boitier_recepteur.scad / .stl
```

---

## Utilisation

### Interface PC
```bash
cd code
pip install -r requirements.txt     # pyserial, Pillow, tkinterdnd2
python interface_cpl.py
```
1. Choisir le rôle (émetteur ou récepteur), le port série et le débit.
2. En émission, envoyer un texte (ASCII), une image N/B ou une image 256 couleurs. Les images de plus de 320 × 320 px sont proposées à la réduction.
3. En réception, le dernier message reçu peut être enregistré en `.txt` ou `.png`.

### Firmware (PlatformIO)
```bash
cd code
pio run -e emitter  -t upload   # sur la Due émettrice
pio run -e receiver -t upload   # sur la Due réceptrice
```
Le protocole USB (`SET_BAUD`, `SEND_TXT`, `SEND_IMGBW`, `SEND_IMG256`, réponses `READY` / `DONE` / `RCV_*`) est décrit dans [`code/README.md`](code/README.md).

### Cartes
Ouvrir les fichiers `.kicad_pro` avec **KiCad 10** (format de fichier 2026). Les fichiers Gerber sont prêts à être envoyés au fabricant.

### Boîtiers
1. Ouvrir les fichiers `.scad` avec **OpenSCAD 2021.01** ou une version plus récente. Le panneau *Customizer* permet de choisir la pièce (assemblage, boîtier, tiroir, couvercle).
2. Les `.stl` sont prêts à imprimer.

Dans chaque boîtier, l'Arduino Due est posée au fond. Le PCB est vissé sur un **tiroir coulissant** au-dessus d'elle, et le couvercle à fentes d'aération s'enlève pour accéder aux points de test.

---

## ⚠️ Sécurité
Les cartes ne se branchent **jamais directement sur le secteur**. La liaison au réseau passe uniquement par les coupleurs STEVAL-XPLM01CPL, qui isolent et protègent l'électronique.
