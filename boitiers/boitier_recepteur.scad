// =====================================================================
//  Boîtier Arduino Due + PCB récepteur CPL — version 1
//  Même principe que le boîtier de l'émetteur (boitier_cpl.scad).
//  Unités : mm. OpenSCAD 2021.01 ou plus récent.
//
//  Principe :
//   - la Due, posée sur son socle transparent, se dépose dans le fond ;
//     les parois la maintiennent (pas de vis) ;
//   - le PCB récepteur (80 x 50 mm) est vissé sur un plateau-tiroir qui
//     glisse dans deux rainures, au-dessus de la Due ;
//   - le bornier J1 (entrée venant de la STEVAL) est du côté de la façade du
//     tiroir, qui a une fenêtre pour les fils ;
//   - le connecteur J2 (vers la Due) est du côté intérieur : les fils Dupont
//     redescendent vers la Due par l'espace libre laissé côté USB ;
//   - un couvercle s'emboîte par le haut (lèvre à friction), avec des fentes
//     d'aération. On l'enlève pour accéder aux test points TP1 à TP3.
//
//  Le PCB est monté tourné de 180° par rapport à la vue KiCad (J1 vers la
//  façade). Les trous M3 sont symétriques, donc rien à changer pour eux.
//
//  Utilisation : choisir la pièce ci-dessous, F6 (rendu), puis
//  Fichier > Exporter > STL, une pièce à la fois.
// =====================================================================

piece = "assemblage"; // [assemblage, boitier, tiroir, couvercle, impression]

/* [Arduino Due sur son socle : À MESURER] */
socle_L  = 108;   // longueur du socle (estimation)
socle_W  = 58;    // largeur du socle (estimation)
socle_h  = 5;     // de la table au dessous de la carte (estimation)
due_L    = 101.6; // carte Arduino Due (format Mega)
due_W    = 53.34;
due_e    = 1.6;
due_hmax = 12;    // hauteur du jack au-dessus de la carte

/* [PCB récepteur] */
pcb_L        = 80;
pcb_W        = 50;
pcb_e        = 1.6;
pcb_trous    = [[4, 4], [76, 4], [4, 46], [76, 46]];
// Hauteur libre au-dessus du PCB : J2 est un header vertical (8,5 mm) sur
// lequel s'enfichent des Dupont (~14 mm) dont les fils doivent se courber.
// Avec un header coudé à 90°, on peut descendre à ~13 mm.
pcb_comp_h   = 24;
entretoise_h = 5;    // hauteur des plots sous le PCB
vis_d        = 2.6;  // trou pour vis M3 autotaraudeuse

// Position du bornier J1 sur le PCB (vue KiCad, mesurée depuis le coin haut-gauche)
j1_y_kicad   = 23.19; // milieu entre ses deux pastilles
j2_y_kicad   = [19.38, 27.0]; // première et dernière broche de J2

/* [Boîtier] */
paroi         = 2.4;  // parois des petits côtés
paroi_long    = 3.6;  // parois des grands côtés (elles portent les rainures)
fond          = 2.4;
couvercle_e   = 2.4;
jeu           = 0.5;  // jeu autour du socle de la Due
jeu_glissiere = 0.3;  // jeu du tiroir et du couvercle
rainure_p     = 1.6;  // profondeur des rainures dans les grandes parois
cable_h       = 25;   // hauteur libre au-dessus de la Due (fils Dupont)
plateau_e     = 2.4;  // épaisseur du plateau-tiroir
plateau_L     = pcb_L + 8;
levre_h       = 3;    // lèvre du couvercle
levre_e       = 1.6;
marquage      = "RX"; // gravé sur la façade du tiroir ("" pour aucun)

$fn = 40;

// ---------- Dimensions calculées ----------
int_L     = socle_L + 2*jeu;
int_W     = socle_W + 2*jeu;
z_carte   = socle_h + due_e;          // dessus de la Due, depuis le fond intérieur
z_plateau = z_carte + cable_h;        // dessous du plateau-tiroir
int_H     = z_plateau + plateau_e + entretoise_h + pcb_e + pcb_comp_h + 2;
ext_L     = int_L + 2*paroi;
ext_W     = int_W + 2*paroi_long;
ext_H     = fond + int_H;
plateau_W = int_W + 2*rainure_p - 2*jeu_glissiere;
facade_h  = ext_H - (fond + z_plateau) - jeu_glissiere;
pcb_x0    = plateau_L - pcb_L - 4;    // 4 mm entre le PCB et la façade
pcb_y0    = (plateau_W - pcb_W) / 2;
j1_y      = pcb_y0 + pcb_W - j1_y_kicad;   // milieu de J1, PCB tourné de 180°
z_pcb     = plateau_e + entretoise_h + pcb_e; // dessus du PCB, depuis le dessous du plateau
passage   = int_L - plateau_L;        // espace libre côté USB pour les fils de J2

echo(str("Boîtier fermé : ", ext_L, " x ", ext_W, " x ", ext_H + couvercle_e, " mm"));
echo(str("Passage des fils J2 vers la Due : ", passage, " mm"));

// ---------- Boîtier ----------
module boitier() {
    difference() {
        cube([ext_L, ext_W, ext_H]);

        // volume intérieur
        translate([paroi, paroi_long, fond])
            cube([int_L, int_W, int_H + 1]);

        // fenêtre USB + jack (petit côté x = 0), sur presque toute la largeur
        translate([-1, paroi_long + jeu + 1, fond + socle_h - 2])
            cube([paroi + 2, int_W - 2*jeu - 2, due_e + due_hmax + 3]);

        // rainures de la glissière, dans les deux grandes parois
        translate([ext_L - paroi - plateau_L - 2, paroi_long - rainure_p, fond + z_plateau - jeu_glissiere])
            cube([plateau_L + paroi + 3, int_W + 2*rainure_p, plateau_e + 2*jeu_glissiere]);

        // ouverture du tiroir (petit côté x = ext_L), ouverte vers le haut
        translate([ext_L - paroi - 1, paroi_long - rainure_p, fond + z_plateau - jeu_glissiere])
            cube([paroi + 2, int_W + 2*rainure_p, ext_H]);

        // fentes d'aération des grandes parois, au niveau de la Due
        for (i = [0:5])
            translate([paroi + 15 + i*((int_L - 30)/5) - 1.5, -1, fond + z_carte + 3])
                cube([3, ext_W + 2, 10]);
    }
}

// ---------- Plateau-tiroir ----------
module tiroir() {
    difference() {
        union() {
            cube([plateau_L, plateau_W, plateau_e]);                 // plateau
            translate([plateau_L, 0, 0])
                cube([paroi, plateau_W, facade_h]);                 // façade
            for (t = pcb_trous)
                translate([pcb_x0 + t[0], pcb_y0 + t[1], 0])
                    cylinder(d = 6.5, h = plateau_e + entretoise_h); // plots du PCB
        }
        // trous des vis M3
        for (t = pcb_trous)
            translate([pcb_x0 + t[0], pcb_y0 + t[1], -1])
                cylinder(d = vis_d, h = plateau_e + entretoise_h + 2);
        // fenêtre en face du bornier J1 : passage des fils de la STEVAL
        // (sert aussi de poignée pour tirer le tiroir)
        translate([plateau_L - 1, j1_y - 13, z_pcb + 1])
            cube([paroi + 2, 26, 11]);
        // fentes d'aération sous le PCB
        for (i = [0:5])
            translate([pcb_x0 + 13 + i*10, pcb_y0 + 10, -1])
                cube([4, pcb_W - 20, plateau_e + 2]);
        // marquage gravé sous la fenêtre de la façade
        if (marquage != "")
            translate([plateau_L + paroi - 0.6, plateau_W/2, 2.5])
                rotate([90, 0, 90])
                    linear_extrude(1)
                        text(marquage, size = 5, halign = "center", font = "Liberation Sans:style=Bold");
    }
}

// ---------- Couvercle ----------
module couvercle() {
    difference() {
        union() {
            cube([ext_L, ext_W, couvercle_e]);
            // lèvre côté USB
            translate([paroi + jeu_glissiere, paroi_long + jeu_glissiere, -levre_h])
                cube([levre_e, int_W - 2*jeu_glissiere, levre_h]);
            // lèvres le long des grandes parois (rien côté tiroir)
            for (y = [paroi_long + jeu_glissiere, ext_W - paroi_long - jeu_glissiere - levre_e])
                translate([paroi + jeu_glissiere, y, -levre_h])
                    cube([int_L - 2*jeu_glissiere, levre_e, levre_h]);
        }
        // fentes d'aération
        for (i = [0 : floor((ext_L - 24) / 8)])
            translate([12 + i*8, 12, -1])
                cube([3, ext_W - 24, couvercle_e + 2]);
    }
}

// ---------- Cartes fantômes (affichage seulement) ----------
module due_fantome() {
    color("white", 0.4) cube([socle_L, socle_W, socle_h]);
    color("teal")
        translate([(socle_L - due_L)/2, (socle_W - due_W)/2, socle_h])
            cube([due_L, due_W, due_e]);
    color("silver")   // jack (position approximative)
        translate([(socle_L - due_L)/2 - 1.5, (socle_W - due_W)/2 + 2, z_carte])
            cube([14, 9, due_hmax]);
}

// PCB vu dans le repère du tiroir (déjà tourné de 180° : J1 côté façade)
module pcb_fantome() {
    color("darkgreen") cube([pcb_L, pcb_W, pcb_e]);
    color("lime")     // bornier J1, côté façade
        translate([pcb_L - 10.6, pcb_W - j1_y_kicad - 5.5, pcb_e]) cube([10, 11, 10]);
    color("black")    // header J2, côté intérieur
        translate([2.2 - 1.27, pcb_W - j2_y_kicad[1] - 1.27, pcb_e])
            cube([2.54, j2_y_kicad[1] - j2_y_kicad[0] + 2.54, 8.5]);
    color("royalblue") // condensateurs 10 µF (les plus hauts)
        for (p = [[pcb_L - 15.6, 6.5], [pcb_L - 37.7, 5.2], [pcb_L - 49.3, 5.2]])
            translate([p[0], p[1], pcb_e]) cylinder(d = 5, h = 11);
    color("dimgray")   // les deux AOP
        for (x = [pcb_L - 29.5, pcb_L - 56.2])
            translate([x - 3.3, pcb_W - 30, pcb_e]) cube([6.6, 10, 4]);
}

// ---------- Sélection ----------
if (piece == "assemblage") {
    boitier();
    translate([paroi + jeu, paroi_long + jeu, fond]) due_fantome();
    translate([ext_L - paroi - plateau_L, paroi_long - rainure_p + jeu_glissiere, fond + z_plateau]) {
        tiroir();
        translate([pcb_x0, pcb_y0, plateau_e + entretoise_h]) pcb_fantome();
    }
    translate([0, 0, ext_H + 20]) couvercle();
}
else if (piece == "boitier")   boitier();
else if (piece == "tiroir")    tiroir();
else if (piece == "couvercle") translate([0, ext_W, couvercle_e]) rotate([180, 0, 0]) couvercle();
else if (piece == "impression") {
    boitier();
    translate([0, ext_W + 10, 0]) tiroir();
    translate([0, 2*ext_W + 20 + ext_W, couvercle_e]) rotate([180, 0, 0]) couvercle();
}
