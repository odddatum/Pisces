// Pisces enclosure — side panel (115 x 255 mm)
//
// Coordinates:
//   X = 115 mm short side, front edge at X = 115 (side = "right", viewed from outside)
//   Y = 255 mm long side, bottom edge at Y = 0, top edge at Y = 255
//   Z = thickness, inner face at Z = 0, OUTER face at Z = thick
//
// Prints exactly as modelled: inner face on the bed, outer face up.
// Nothing overhangs — the grab indent, grooves, chamfers and countersinks are
// all cut down into the top face — so no supports and no bridges.
//
// Set `side` to get the left or right panel — they are mirror images, so the
// port cutout and handle stay measured from the FRONT edge on both.

/* [Output] */
side      = "right";  // [left, right]

/* [Panel] */
panel_w      = 115;   // X
panel_len    = 255;   // Y: bottom edge -> top
thick        = 5;     // panel thickness — the indent depth comes out of this
edge_chamfer = 1.2;   // 45° chamfer on the outer face's perimeter

/* [Port cutout] */
include_cutout  = true;  // turn off for the panel that doesn't need it
cut_from_front  = 54;    // front edge (X = 115) -> near edge of cutout
cut_from_bottom = 38;    // Y: bottom edge -> bottom of cutout
cut_w           = 55;    // along X
cut_h           = 16;    // along Y
cut_r           = 1;     // corner radius
cut_chamfer     = 0.8;   // chamfer on the outer face around the opening

/* [Grab indent] */
handle       = true;
handle_x     = 57.5;   // indent centre, from the front edge (centred across the panel)
handle_y     = 192;    // indent centre, from the bottom edge (near the top)
indent_w     = 90;     // along X
indent_h     = 32;     // along Y
indent_floor = 1.2;    // material left under the deepest part
indent_ramp  = 0.55;   // fraction of indent_h the floor takes to slope down
indent_lip   = 0.6;    // small chamfer round the mouth

// Floor slopes from flush at the bottom of the indent down to full depth,
// then stays flat up to a square top wall your fingertips hook on.
indent_depth = thick - indent_floor;

/* [Surface] */
grooves       = true; // shallow V-grooves (running along X) inside a flat border
groove_depth  = 0.8;
groove_pitch  = 7;
groove_margin = 10;   // flat border width
keepout       = 5;    // flat clearance kept around cutout/indent/holes

/* [Front fixing holes] */
fix_holes      = true;
fix_from_front = 10;                // hole centres sit on this line
fix_y          = [15, 127.5, 240];  // hole centres from the bottom edge
fix_d          = 5;

/* [Corner holes] */
mount_holes  = false; // optional four countersunk M3 corner holes
hole_inset   = 8;
hole_d       = 3.4;
csk_d        = 6.6;

$fn = 48;
eps = 0.01;

// ---------------------------------------------------------------- 2D helpers

module stadium(w, h) {
    hull() {
        translate([-(w - h) / 2, 0]) circle(d = h);
        translate([ (w - h) / 2, 0]) circle(d = h);
    }
}

module rounded_rect(w, h, r) {
    translate([r, r]) offset(r = r) square([w - 2 * r, h - 2 * r]);
}

function hole_positions() = [
    [hole_inset,           hole_inset],
    [panel_w - hole_inset, hole_inset],
    [hole_inset,           panel_len - hole_inset],
    [panel_w - hole_inset, panel_len - hole_inset]
];

// ---------------------------------------------------------------- body

module body() {
    c = edge_chamfer;
    hull() {
        cube([panel_w, panel_len, thick - c]);
        translate([c, c, 0]) cube([panel_w - 2 * c, panel_len - 2 * c, thick]);
    }
}

// ---------------------------------------------------------------- port cutout

module port_cutout() {
    translate([cut_from_front, cut_from_bottom, 0]) {
        translate([0, 0, -1])
            linear_extrude(thick + 2) rounded_rect(cut_w, cut_h, cut_r);
        // chamfered mouth on the outer face
        hull() {
            translate([0, 0, thick - cut_chamfer])
                linear_extrude(eps) rounded_rect(cut_w, cut_h, cut_r);
            translate([-cut_chamfer, -cut_chamfer, thick])
                linear_extrude(1)
                    rounded_rect(cut_w + 2 * cut_chamfer, cut_h + 2 * cut_chamfer, cut_r + cut_chamfer);
        }
    }
}

// ---------------------------------------------------------------- grab indent

module grab_indent() {
    yb = handle_y - indent_h / 2;           // bottom of the indent
    yt = handle_y + indent_h / 2;           // top (grip wall)
    ym = yb + indent_h * indent_ramp;       // where the slope reaches full depth
    zf = thick - indent_depth;              // floor height

    intersection() {
        // outline
        translate([handle_x, handle_y, zf])
            linear_extrude(indent_depth + 1) stadium(indent_w, indent_h);
        // sloped floor profile in Y-Z, extruded across X
        translate([handle_x, 0, 0])
            rotate([90, 0, 90])
                linear_extrude(indent_w + 2, center = true)
                    polygon([
                        [yb - 1, thick + 1],
                        [yb - 1, thick],
                        [yb,     thick],
                        [ym,     zf],
                        [yt + 1, zf],
                        [yt + 1, thick + 1]
                    ]);
    }
    // small chamfer round the mouth
    translate([handle_x, handle_y, 0])
        hull() {
            translate([0, 0, thick - indent_lip])
                linear_extrude(eps) stadium(indent_w, indent_h);
            translate([0, 0, thick])
                linear_extrude(1) offset(r = indent_lip) stadium(indent_w, indent_h);
        }
}

// ---------------------------------------------------------------- surface grooves

module keepouts_2d() {
    if (include_cutout)
        translate([cut_from_front - keepout, cut_from_bottom - keepout])
            square([cut_w + 2 * keepout, cut_h + 2 * keepout]);

    if (handle)
        translate([handle_x, handle_y])
            offset(r = indent_lip + keepout) stadium(indent_w, indent_h);

    if (mount_holes)
        for (p = hole_positions()) translate(p) circle(d = csk_d + 2 * keepout);

    if (fix_holes)
        for (y = fix_y) translate([fix_from_front, y]) circle(d = fix_d + 2 * keepout);
}

module fixing_holes() {
    for (y = fix_y)
        translate([fix_from_front, y, -1]) cylinder(d = fix_d, h = thick + 2);
}

module groove_set() {
    run = panel_w - 2 * groove_margin;
    d   = groove_depth;
    difference() {
        for (y = [groove_margin : groove_pitch : panel_len - groove_margin])
            translate([groove_margin, y, thick])
                rotate([90, 0, 90])                 // extrude along +X
                    linear_extrude(run)
                        polygon([[-d - 1, 1], [d + 1, 1], [0, -d]]);   // 45° V
        translate([0, 0, -1]) linear_extrude(thick + 3) keepouts_2d();
    }
}

// ---------------------------------------------------------------- holes

module holes() {
    csk = (csk_d - hole_d) / 2;   // 90° countersink depth
    for (p = hole_positions())
        translate([p[0], p[1], 0]) {
            translate([0, 0, -1]) cylinder(d = hole_d, h = thick + 2);
            translate([0, 0, thick - csk]) cylinder(d1 = hole_d, d2 = csk_d, h = csk + eps);
            translate([0, 0, thick]) cylinder(d = csk_d, h = 1);
        }
}

// ---------------------------------------------------------------- assembly

module panel() {
    difference() {
        body();
        if (include_cutout) port_cutout();
        if (handle)         grab_indent();
        if (grooves)        groove_set();
        if (mount_holes)    holes();
        if (fix_holes)      fixing_holes();
    }
}

// panel() is modelled with the front edge at X = 0.
// "right" puts the front edge at X = panel_w (115); "left" is its mirror image.
if (side == "right")
    translate([panel_w, 0, 0]) mirror([1, 0, 0]) panel();
else
    panel();
