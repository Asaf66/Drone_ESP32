// Drone_ESP32 Rev2 - canopy + prop guards + battery tray
// Coordinates: origin = centre of the main board square, Z=0 = PCB top,
// +Y = USB (J1) side. Board data taken from Drone_ESP32.kicad_pcb.
//
// part = "assembly" : everything in place, with a dummy PCB + battery
// part = "frame"    : canopy + 4 prop rings + clip arms, flipped, ready to print
// part = "tray"     : battery tray, ready to print

part = "assembly";
$fn = 120;

// ---------------- board (from KiCad) ----------------
bx = 23.735;            // half width  (47.47 mm)
by = 24.15;             // half height (48.30 mm)
pcb_t = 1.6;
motors = [[-43.25, 43.57], [43.24, 43.66], [-43.47, -43.68], [43.48, -44.00]];
j2 = [19.8, 7.95];      // J2 battery connector centre

// ---------------- parameters ----------------
prop_d     = 55;        // prop diameter
prop_z     = 12;        // height of the prop blades above PCB top  <-- MEASURE
prop_clear = 2.0;       // gap between prop tip and guard ring
band_t     = 0.8;       // guard ring wall
band_h     = 5;         // guard ring height
roof_t     = 1.0;
rim        = 3;         // roof frame width
roof_top   = prop_z + band_h / 2;

batt_t = 6.0;  batt_w = 18;  batt_gap = 0.2;   // GNB 550mAh 1S: 66 x 18 x 6
tray_t = 1.6;
arm_t  = 1.6;  arm_y0 = -9.5;  arm_y1 = 2.5;  fit = 0.15;  ledge = 0.73;
lip    = 1.5;
strut_w = 3.5;  strut_h = 1.6;  rib_t = 1.0;  link_t = 1.0;

R_in  = prop_d / 2 + prop_clear;
R_out = R_in + band_t;

z_tray_top = -pcb_t - batt_t - batt_gap;
z_tray_bot = z_tray_top - tray_t;

// ---------------- canopy roof ----------------
module roof_outline() {
    difference() {
        square([2 * (bx + 0.5), 2 * (by + 0.5)], center = true);
        for (m = motors) translate(m) circle(r = R_in);
    }
}

module roof() {
    translate([0, 0, roof_top - roof_t]) linear_extrude(roof_t)
    difference() {
        roof_outline();
        // weight-saving windows (4 quadrants)
        offset(r = 1.5) offset(delta = -1.5)
        difference() {
            offset(delta = -rim) roof_outline();
            square([2 * 60, strut_w], center = true);
            square([strut_w, 2 * 60], center = true);
        }
        // open notch over J2 so the battery plug and wire pass
        translate([j2[0] - 3.5, j2[1] - 4.5]) square([20, 9]);
    }
}

// ---------------- prop guards ----------------
module ring(m) {
    translate([m[0], m[1], roof_top - band_h])
    difference() {
        cylinder(r = R_out, h = band_h);
        translate([0, 0, -1]) cylinder(r = R_in, h = band_h + 2);
    }
}

// bar between two neighbouring rings + strut from the roof to its middle
module link(a, b, axis) {
    if (axis == "y") {          // rings share X, bar runs along Y
        x  = (a[0] + b[0]) / 2;
        y0 = min(a[1], b[1]) + R_out - 0.4;
        y1 = max(a[1], b[1]) - R_out + 0.4;
        translate([x - link_t / 2, y0, roof_top - band_h]) cube([link_t, y1 - y0, band_h]);
        s = sign(x);
        xa = s > 0 ? bx - 2 : x;  xb = s > 0 ? x : -bx + 2;
        translate([xa, -strut_w / 2, roof_top - strut_h]) cube([xb - xa, strut_w, strut_h]);
        translate([xa, -rib_t / 2, roof_top - band_h]) cube([xb - xa, rib_t, band_h]);
    } else {                    // rings share Y, bar runs along X
        y  = (a[1] + b[1]) / 2;
        x0 = min(a[0], b[0]) + R_out - 0.4;
        x1 = max(a[0], b[0]) - R_out + 0.4;
        translate([x0, y - link_t / 2, roof_top - band_h]) cube([x1 - x0, link_t, band_h]);
        s = sign(y);
        ya = s > 0 ? by - 2 : y;  yb = s > 0 ? y : -by + 2;
        translate([-strut_w / 2, ya, roof_top - strut_h]) cube([strut_w, yb - ya, strut_h]);
        translate([-rib_t / 2, ya, roof_top - band_h]) cube([rib_t, yb - ya, band_h]);
    }
}

// ---------------- clip arms (hold the board edge, carry the tray) ----------------
module arm(s) {
    xi = bx + fit;               // inner face below PCB top
    xo = xi + arm_t;             // outer face
    mirror([s < 0 ? 1 : 0, 0, 0]) {
        // upper part: rests on the PCB top edge (ledge) up to the roof
        translate([bx - ledge, arm_y0, 0]) cube([xo - (bx - ledge), arm_y1 - arm_y0, roof_top]);
        // lower part: down past the PCB and the battery
        translate([xi, arm_y0, z_tray_bot - lip]) cube([arm_t, arm_y1 - arm_y0, -(z_tray_bot - lip) + 0.01]);
        // lip the tray sits on (sloped underside = lead-in)
        translate([0, arm_y1, 0]) rotate([90, 0, 0])
            linear_extrude(arm_y1 - arm_y0)
            polygon([[xi - lip, z_tray_bot], [xi + 0.01, z_tray_bot], [xi + 0.01, z_tray_bot - lip]]);
    }
}

module frame() {
    roof();
    for (m = motors) ring(m);
    link(motors[1], motors[3], "y");
    link(motors[0], motors[2], "y");
    link(motors[0], motors[1], "x");
    link(motors[2], motors[3], "x");
    arm(1); arm(-1);
}

// ---------------- battery tray ----------------
module tray() {
    xl = bx + fit - 0.25;
    translate([-xl, arm_y0 + 0.3, z_tray_bot]) cube([2 * xl, arm_y1 - arm_y0 - 0.6, tray_t]);
    for (s = [-1, 1])
        translate([s > 0 ? batt_w / 2 + 0.3 : -batt_w / 2 - 0.3 - 1.2, arm_y0 + 0.3, z_tray_top])
            cube([1.2, arm_y1 - arm_y0 - 0.6, 1.5]);
}

// ---------------- dummies for the assembly view ----------------
module dummy_pcb() {
    color("darkgreen") translate([0, 0, -pcb_t]) linear_extrude(pcb_t) {
        square([2 * bx, 2 * by], center = true);
        for (m = motors) { translate(m) circle(r = 8);
            hull() { translate(m * 0.85) circle(r = 3); circle(r = 3); } }
    }
    for (m = motors) {
        color("silver") translate([m[0], m[1], -14]) cylinder(d = 7, h = 18);
        color("black") translate([m[0], m[1], prop_z - 0.5]) cylinder(d = prop_d, h = 1);
    }
}
module dummy_batt() {
    color("royalblue") translate([-batt_w / 2, -33, z_tray_top]) cube([batt_w, 66, batt_t]);
}

if (part == "frame") {
    translate([0, 0, roof_top]) rotate([180, 0, 0]) frame();
} else if (part == "print") {
    translate([0, 0, roof_top]) rotate([180, 0, 0]) frame();
    translate([0, -82, -z_tray_bot]) tray();
} else if (part == "tray") {
    translate([0, 0, -z_tray_bot]) tray();
} else {
    color("orange") frame();
    color("gold") tray();
    dummy_pcb();
    dummy_batt();
}
