// Drone_ESP32 Rev2 - case v3: one-piece top body (closed box + prop guard rings) + belly with battery tunnel
// Coordinates: origin = centre of the main board square, Z=0 = PCB top,
// +Y = USB (J1) = front. Board data from Mechanical/Drone_ESP32_Rev2.stl / KiCad.
//
// part = "assembly" : both shells in place, dummy battery, board outline
// part = "shell"    : top shell (lid), flipped, ready to print
// part = "belly"    : bottom shell with battery tunnel, ready to print
// part = "print"    : shell + belly side by side on one plate

include <pcb_outline.scad>

part = "assembly";
show_props = true;
$fn = 64;

// ---------------- board ----------------
pcb_t  = 1.6;
motors = [[-43.23, 43.61], [43.24, 43.70], [-43.45, -43.63], [43.48, -43.95]];
leds   = [[-20.35, -3.8], [-17.6, -3.8], [-13.35, 7.95], [14.2, 1.36], [14.91, 4.15]];
usb_x  = 0.55;                 // centre of the USB-C mouth
j2     = [19.3, 6.75];         // battery connector (JST-PH vertical, 6 mm tall)

// ---------------- case ----------------
wall   = 0.8;                  // 2 perimeters @ 0.4 nozzle
roof_t = 0.8;
floor_t= 0.8;
r_c    = 6;                    // corner radius (keeps the corners out of the prop disc)
in_x0 = -24.2;  in_x1 = 24.2;  // inner box (board square is +-23.75 x +-24.15)
in_y0 = -30.0;  in_y1 = 24.6;  // rear covers the ESP32 antenna (to -29.5)
z_roof = 14.0;                 // roof top = top of the guard rings (props spin at ~12)
h_in   = z_roof - roof_t;      // 13.2 inside height above PCB

// prop guards
prop_d = 55;  prop_clear = 2;
R_in   = prop_d / 2 + prop_clear;   // 29.5
ring_t = 0.8;  R_out = R_in + ring_t;
band_h = 5;                         // ring height (z 9..14)

// battery: GNB 1S 550 mAh, 66 x 18 x 6, lies along X, lead exits at +X (J2 side)
batt   = [66, 18, 6];
gap_b  = 2.0;                  // under-PCB clearance (J2 pins + bottom caps reach -3.4)
z_bt   = -pcb_t - gap_b;       // battery top
z_fl   = z_bt - batt[2] - 0.2; // floor top
z_bot  = z_fl - floor_t;       // belly bottom
ch_w   = batt[1] + 0.6;        // tunnel width
rail_t = 0.8;  lip = 0.7;

// clips (on the top body, hook under the belly floor)
clip_w = 7;  clip_t = 1.2;  hook = 0.8;
clips = [[-12, 0], [12, 0], [14.2, -90], [-14.2, 90]];   // 2 front + 2 on the sides at y -14.2 (rear wall sits on the PCB handle)

module box2d(grow = 0) {
    offset(r = r_c + grow) offset(delta = -r_c)
        translate([in_x0, in_y0]) square([in_x1 - in_x0, in_y1 - in_y0]);
}

// ---------------- top body: closed box + 4 prop guard rings (one piece) ----------------
module guards(r) { for (m = motors) translate(m) circle(r = r); }
module outer2d() difference() { box2d(wall); guards(R_in); }          // box with the prop discs cut out
module inner2d() difference() { box2d(0);    guards(R_in + wall); }   // cavity (arc walls at the corners)

module shell() {
    difference() {
        union() {
            // walls (straight + arcs that follow the guard rings) + closed roof
            translate([0, 0, -pcb_t]) linear_extrude(z_roof + pcb_t)
                difference() { outer2d(); inner2d(); }
            translate([0, 0, h_in]) linear_extrude(roof_t) outer2d();
            // guard rings, top flush with the roof
            for (m = motors) translate([m[0], m[1], z_roof - band_h]) linear_extrude(band_h)
                difference() { circle(r = R_in + ring_t); circle(r = R_in); }
            // ties: ring-to-ring bars + struts from the box walls
            for (s = [-1, 1]) {
                tie([s * 43.35, -43.7 + R_out - 0.4], [s * 43.35, 43.65 - R_out + 0.4]);   // side bars
                tie([-43.3 + R_out - 0.4, s * 43.65], [43.3 - R_out + 0.4, s * 43.65]);   // front / rear bars
                tie([s * (in_x1 + wall - 0.4), 0], [s * 43.35, 0]);                        // side struts
            }
            tie([0, in_y1 + wall - 0.4], [0, 43.65]);                                      // front strut
            tie([0, in_y0 - wall + 0.4], [0, -43.8]);                                      // rear strut
            for (c = clips) clip(c);
        }
        // the board passes under the walls: notch where the PCB is
        translate([0, 0, -pcb_t - 1]) linear_extrude(pcb_t + 1 + 0.05) board_notch();
        // motor wires leave over the 4 arms
        translate([0, 0, -0.1]) linear_extrude(4.6)
            intersection() {
                offset(r = 0.6) pcb_outline();
                for (sx = [-1, 1], sy = [-1, 1]) translate([sx * 25, sy * 25]) square(16, center = true);
            }
        // USB-C opening
        translate([usb_x - 6.5, in_y1 - 1, 0]) cube([13, wall + 2, 6.5]);
        // battery plug window over J2 + wire slot in the right wall
        translate([j2[0] - 4.5, j2[1] - 4.5, h_in - 1]) cube([12, 9, roof_t + 2]);
        // full-height slot: the battery lead goes from J2, over the board edge, down to the battery
        translate([in_x1 - 1, 0.5, -pcb_t - 1]) cube([wall + 2, j2[1] + 4.5 - 0.5, z_roof + pcb_t + 2]);
        // logo + front arrow engraved 0.4 mm into the roof (the roof is the bed side when printing)
        translate([0, -6, z_roof - 0.4]) linear_extrude(1) {
            text("ESP32", size = 7, halign = "center", valign = "center", font = "Liberation Sans:style=Bold");
            translate([0, 22]) polygon([[-4, -3], [4, -3], [0, 3]]);      // arrow = front (USB)
        }
        // light holes over the LEDs
        for (l = leds) translate([l[0], l[1], h_in - 1]) cylinder(d = 2.5, h = 5, $fn = 24);
    }
}

// board footprint without the side leg pieces (removed from the drone)
module board_notch() difference() {
    offset(r = 0.25) pcb_outline();
    for (sx = [-1, 1]) translate([sx * (23.95 + 15), 0]) square([30, 36], center = true);
}

// T-section tie: vertical rib (band height) + flat top flange on the roof plane
module tie(a, b) {
    hull() { translate([a[0], a[1], z_roof - band_h]) cylinder(d = ring_t, h = band_h, $fn = 12);
             translate([b[0], b[1], z_roof - band_h]) cylinder(d = ring_t, h = band_h, $fn = 12); }
    hull() { translate([a[0], a[1], z_roof - roof_t]) cylinder(d = 3, h = roof_t, $fn = 16);
             translate([b[0], b[1], z_roof - roof_t]) cylinder(d = 3, h = roof_t, $fn = 16); }
}

// c = [position along the wall, wall]: wall 0 = front, -90 = right (+X), 90 = left
module clip(c) {
    a = c[0];  r = c[1];
    yo = (r == 0 ? in_y1 : r == -90 ? in_x1 : -in_x0) + wall;   // outer face of that wall
    // web that fuses the clip into the wall above the PCB
    translate([0, 0, 0.3]) linear_extrude(z_roof - 0.3) difference() {
        rotate(r) translate([a - clip_w / 2, yo - 3]) square([clip_w, clip_t + 3]);
        box2d(0);
    }
    rotate([0, 0, r]) {
        translate([a - clip_w / 2, yo, z_bot - 1.8]) cube([clip_w, clip_t, z_roof - z_bot + 1.8]);
        // hook: flat face catches under the belly floor, sloped lead-in below
        hull() {
            translate([a - clip_w / 2, yo - hook, z_bot - 0.6]) cube([clip_w, hook + 0.01, 0.6]);
            translate([a - clip_w / 2, yo - 0.01, z_bot - 1.8]) cube([clip_w, 0.01, 0.01]);
        }
    }
}

// ---------------- belly (battery tunnel) ----------------
module belly() {
    difference() {
        union() {
            translate([0, 0, z_bot]) linear_extrude(floor_t) box2d(wall - 0.2);
            translate([0, 0, z_bot]) linear_extrude(-pcb_t - z_bot)
                difference() { box2d(wall - 0.2); box2d(-0.2); }
            // tunnel rails with top lips (C-channel), across the whole width
            for (s = [-1, 1]) mirror([0, s > 0 ? 0 : 1, 0]) {
                translate([in_x0 - 0.4, ch_w / 2, z_fl - 0.01]) cube([in_x1 - in_x0 + 0.8, rail_t, batt[2] + 0.2 + 0.8]);
                translate([in_x0 - 0.4, ch_w / 2 - lip, z_bt]) cube([in_x1 - in_x0 + 0.8, lip + 0.01, 0.8]);
                // light squeeze bumps in the middle
                translate([0, ch_w / 2, z_fl + batt[2] / 2]) rotate([0, 90, 0]) cylinder(r = 0.35, h = 10, center = true, $fn = 16);
            }
        }
        // clearance for the J2 through-hole pins (reach z -3.4 at x 19..19.5, y 6.5..9)
        translate([17.5, ch_w / 2 - lip - 0.1, z_bt - 0.01]) cube([3.5, lip + rail_t + 0.3, 2]);
        // tunnel openings in the side walls
        translate([-60, -ch_w / 2, z_fl]) cube([120, ch_w, -pcb_t - z_fl + 1]);
    }
    pod();
}

// battery: plugged into J2, folded under the board lengthwise. Lead end at the +X (J2) edge,
// the rest runs toward -X and sticks out past the -X side through an open sleeve.
batt_x1 = 24.0;                       // lead end of the battery (at the J2 board edge)
batt_x0 = batt_x1 - batt[0];          // far end (-42)
pod_end = -36;                        // open sleeve end on -X; the battery end passes through it
module pod() {
    yo = ch_w / 2 + rail_t;
    difference() {
        translate([pod_end, -yo, z_bot]) cube([in_x0 + 0.5 - pod_end, 2 * yo, z_bt + 0.8 - z_bot]);
        translate([pod_end - 1, -ch_w / 2, z_fl]) cube([100, ch_w, z_bt - z_fl]);   // open at both ends
    }
}

// ---------------- dummies ----------------
module dummy_batt() { color("royalblue") translate([batt_x0, -batt[1] / 2, z_bt - batt[2]]) cube(batt); }
module dummy_pcb() {
    color("darkgreen", 0.9) translate([0, 0, -pcb_t]) linear_extrude(pcb_t) pcb_outline();
    for (m = motors) {
        color("silver") translate([m[0], m[1], -14]) cylinder(d = 7, h = 18);
        if (show_props) color("black", 0.25) translate([m[0], m[1], 12]) cylinder(d = 55, h = 0.6);
        color("dimgray") translate([m[0], m[1], 12]) cube([52, 5, 0.8], center = true);
    }
}

if (part == "shell") {
    translate([0, 0, z_roof]) rotate([180, 0, 0]) shell();
} else if (part == "belly") {
    translate([0, 0, -z_bot]) belly();
} else if (part == "print") {
    translate([-32, 0, z_roof]) rotate([180, 0, 0]) shell();
    translate([32, 0, -z_bot]) belly();
} else if (part == "exploded") {
    color("white") translate([0, 0, 25]) shell();
    color("dimgray") translate([0, 0, -20]) belly();
    translate([-40, 0, -20]) dummy_batt();
    dummy_pcb();
} else if (part != "none") {
    color("white") shell();
    color("gray") belly();
    dummy_batt();
    dummy_pcb();
}
