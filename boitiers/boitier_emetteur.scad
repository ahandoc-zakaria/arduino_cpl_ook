// =====================================================================
//  Boîtier Arduino Due + PCB émetteur CPL — version 1
//  Unités : mm. OpenSCAD 2021.01 ou plus récent.
//
//  Principe :
//   - la Due, posée sur son socle transparent, se dépose dans le fond ;
//     les parois la maintiennent (pas de vis) ;
//   - le PCB est vissé sur un plateau-tiroir qui glisse dans deux rainures,
//     au-dessus de la Due ; sa façade ferme le boîtier côté J1 ;
//   - un couvercle s'emboîte par le haut (lèvre à friction), avec des fentes
//     d'aération.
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

/* [PCB émetteur] */
pcb_L        = 60;
pcb_W        = 45;
pcb_e        = 1.6;
pcb_trous    = [[4, 4], [56, 4], [4, 41], [56, 41]];
pcb_comp_h   = 13;   // composant le plus haut au-dessus du PCB (C6, J1)
entretoise_h = 5;    // hauteur des plots sous le PCB
vis_d        = 2.6;  // trou pour vis M3 autotaraudeuse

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
pcb_x0    = plateau_L - pcb_L - 4;    // 4 mm entre le PCB et la façade (place pour J1)
pcb_y0    = (plateau_W - pcb_W) / 2;

echo(str("Boîtier fermé : ", ext_L, " x ", ext_W, " x ", ext_H + couvercle_e, " mm"));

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
        // passage des fils vers la STEVAL (sert aussi de poignée)
        translate([plateau_L - 1, plateau_W/2 - 13, plateau_e + entretoise_h + pcb_e + 1])
            cube([paroi + 2, 26, 11]);
        // fentes d'aération sous le PCB
        for (i = [0:3])
            translate([pcb_x0 + 12 + i*10, pcb_y0 + 10, -1])
                cube([4, pcb_W - 20, plateau_e + 2]);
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

module pcb_fantome() {
    color("darkgreen") cube([pcb_L, pcb_W, pcb_e]);
    color("lime")     // bornier J1, côté façade
        translate([pcb_L - 8, pcb_W/2 - 8, pcb_e]) cube([9, 16, 10]);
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
