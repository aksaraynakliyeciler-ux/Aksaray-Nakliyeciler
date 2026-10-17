const fs = require('fs');
const { createCanvas } = require('@napi-rs/canvas');

const SIZE = 1024;
const canvas = createCanvas(SIZE, SIZE);
const ctx = canvas.getContext('2d');

const cx = SIZE / 2;
const cy = SIZE / 2;

ctx.imageSmoothingEnabled = true;
ctx.imageSmoothingQuality = 'high';

// Clear
ctx.clearRect(0, 0, SIZE, SIZE);

// 1. SOFT OUTER DROP SHADOW
ctx.save();
ctx.shadowColor = 'rgba(0, 0, 0, 0.45)';
ctx.shadowBlur = 42;
ctx.shadowOffsetY = 16;
ctx.beginPath();
ctx.arc(cx, cy, 475, 0, Math.PI * 2);
ctx.fillStyle = '#172844';
ctx.fill();
ctx.restore();

// 2. OUTER BEVELED GOLD RING
const outerGoldGrad = ctx.createLinearGradient(cx - 480, cy - 480, cx + 480, cy + 480);
outerGoldGrad.addColorStop(0.00, '#FFF3D0');
outerGoldGrad.addColorStop(0.20, '#D8AD5E');
outerGoldGrad.addColorStop(0.40, '#8A6220');
outerGoldGrad.addColorStop(0.60, '#F7DC98');
outerGoldGrad.addColorStop(0.80, '#C2943E');
outerGoldGrad.addColorStop(1.00, '#6E4912');

ctx.beginPath();
ctx.arc(cx, cy, 476, 0, Math.PI * 2);
ctx.fillStyle = outerGoldGrad;
ctx.fill();

// Highlight ring on outer border
ctx.save();
ctx.lineWidth = 3;
ctx.strokeStyle = '#FFFFFF';
ctx.globalAlpha = 0.45;
ctx.beginPath();
ctx.arc(cx, cy, 473, -Math.PI * 0.75, Math.PI * 0.25);
ctx.stroke();
ctx.restore();

// 3. MAIN NAVY BLUE ANNULAR RING
const R_NAVY_OUTER = 450;
ctx.beginPath();
ctx.arc(cx, cy, R_NAVY_OUTER, 0, Math.PI * 2);
const navyGrad = ctx.createRadialGradient(cx, cy - 80, 60, cx, cy, 480);
navyGrad.addColorStop(0.00, '#22385C');
navyGrad.addColorStop(0.65, '#172744');
navyGrad.addColorStop(1.00, '#0C1729');
ctx.fillStyle = navyGrad;
ctx.fill();

// Circular brushed concentric lines
ctx.save();
ctx.lineWidth = 1.0;
ctx.strokeStyle = 'rgba(255, 255, 255, 0.04)';
for (let r = 328; r <= 445; r += 4) {
  ctx.beginPath();
  ctx.arc(cx, cy, r, 0, Math.PI * 2);
  ctx.stroke();
}
ctx.restore();

// 4. INNER GOLD BEVELED RING
const R_INNER_GOLD = 325;
ctx.save();
ctx.lineWidth = 9;
const innerGoldGrad = ctx.createLinearGradient(cx - 325, cy - 325, cx + 325, cy + 325);
innerGoldGrad.addColorStop(0.00, '#FFF2CE');
innerGoldGrad.addColorStop(0.30, '#CEA14C');
innerGoldGrad.addColorStop(0.65, '#845C1A');
innerGoldGrad.addColorStop(0.85, '#F0D48C');
innerGoldGrad.addColorStop(1.00, '#B3832D');
ctx.strokeStyle = innerGoldGrad;
ctx.beginPath();
ctx.arc(cx, cy, R_INNER_GOLD, 0, Math.PI * 2);
ctx.stroke();
ctx.restore();

// 5. CENTER ARTWORK DISC (CLIPPED)
const R_CENTER = R_INNER_GOLD - 4.5;
ctx.save();
ctx.beginPath();
ctx.arc(cx, cy, R_CENTER, 0, Math.PI * 2);
ctx.clip();

// Sky gradient: twilight soft blue/teal down to warm golden peach
const skyGrad = ctx.createLinearGradient(cx, cy - R_CENTER, cx, cy + 110);
skyGrad.addColorStop(0.00, '#5C849E');
skyGrad.addColorStop(0.35, '#84A6BA');
skyGrad.addColorStop(0.70, '#CEB39D');
skyGrad.addColorStop(1.00, '#F5D3AC');
ctx.fillStyle = skyGrad;
ctx.fillRect(cx - R_CENTER, cy - R_CENTER, R_CENTER * 2, R_CENTER * 2);

// Soft sun glow behind the mountain
const sunGlow = ctx.createRadialGradient(cx, cy + 20, 20, cx, cy + 20, 240);
sunGlow.addColorStop(0.0, 'rgba(255, 235, 205, 0.55)');
sunGlow.addColorStop(0.6, 'rgba(245, 210, 175, 0.25)');
sunGlow.addColorStop(1.0, 'rgba(245, 210, 175, 0.0)');
ctx.fillStyle = sunGlow;
ctx.beginPath();
ctx.arc(cx, cy + 20, 240, 0, Math.PI * 2);
ctx.fill();

// Distant Mountain Ranges (Soft low hills)
ctx.fillStyle = '#9C8477';
ctx.beginPath();
ctx.moveTo(cx - 330, cy + 100);
ctx.lineTo(cx - 220, cy + 35);
ctx.lineTo(cx - 140, cy + 60);
ctx.lineTo(cx - 50, cy - 10);
ctx.lineTo(cx + 80, cy + 40);
ctx.lineTo(cx + 210, cy - 15);
ctx.lineTo(cx + 330, cy + 90);
ctx.lineTo(cx + 330, cy + 220);
ctx.lineTo(cx - 330, cy + 220);
ctx.closePath();
ctx.fill();

// Majestic Mount Hasan (Hasan Dağı)
ctx.save();
const mtnGrad = ctx.createLinearGradient(cx, cy - 190, cx, cy + 120);
mtnGrad.addColorStop(0.00, '#B3947D');
mtnGrad.addColorStop(0.45, '#876D5C');
mtnGrad.addColorStop(1.00, '#5C483C');

ctx.fillStyle = mtnGrad;
ctx.beginPath();
ctx.moveTo(cx - 330, cy + 130);
ctx.lineTo(cx - 240, cy + 45);
ctx.lineTo(cx - 170, cy - 5);
ctx.lineTo(cx - 85, cy - 105);
ctx.lineTo(cx - 28, cy - 162); // Left volcanic peak
ctx.lineTo(cx, cy - 146);      // Volcanic crater dip
ctx.lineTo(cx + 32, cy - 164); // Right peak
ctx.lineTo(cx + 95, cy - 102);
ctx.lineTo(cx + 195, cy + 12);
ctx.lineTo(cx + 275, cy + 65);
ctx.lineTo(cx + 330, cy + 130);
ctx.closePath();
ctx.fill();

// Realistic Snow Caps on Peak
ctx.fillStyle = '#FFFFFF';
ctx.beginPath();
ctx.moveTo(cx - 28, cy - 162);
ctx.lineTo(cx, cy - 146);
ctx.lineTo(cx + 32, cy - 164);
ctx.lineTo(cx + 65, cy - 118);
ctx.lineTo(cx + 48, cy - 108);
ctx.lineTo(cx + 36, cy - 88);
ctx.lineTo(cx + 12, cy - 98);
ctx.lineTo(cx - 12, cy - 82);
ctx.lineTo(cx - 38, cy - 102);
ctx.lineTo(cx - 65, cy - 118);
ctx.closePath();
ctx.fill();

// Soft blue shadow on snow slope
ctx.fillStyle = 'rgba(195, 215, 235, 0.65)';
ctx.beginPath();
ctx.moveTo(cx, cy - 146);
ctx.lineTo(cx + 32, cy - 164);
ctx.lineTo(cx + 52, cy - 126);
ctx.lineTo(cx + 18, cy - 102);
ctx.closePath();
ctx.fill();

// Ridge shadows on rock face
ctx.fillStyle = 'rgba(55, 38, 30, 0.32)';
ctx.beginPath();
ctx.moveTo(cx, cy - 146);
ctx.lineTo(cx + 32, cy - 164);
ctx.lineTo(cx + 95, cy - 102);
ctx.lineTo(cx + 195, cy + 12);
ctx.lineTo(cx + 275, cy + 65);
ctx.lineTo(cx + 330, cy + 130);
ctx.lineTo(cx, cy + 130);
ctx.closePath();
ctx.fill();
ctx.restore();

// Dark Ground / Road Base
ctx.fillStyle = '#101826';
ctx.fillRect(cx - 330, cy + 115, 660, 230);

// Road perspective markings
ctx.save();
ctx.strokeStyle = '#1E2C42';
ctx.lineWidth = 3.5;
ctx.beginPath();
ctx.moveTo(cx - 220, cy + 325);
ctx.lineTo(cx - 95, cy + 120);
ctx.moveTo(cx + 220, cy + 325);
ctx.lineTo(cx + 95, cy + 120);
ctx.stroke();
ctx.restore();

// 6. THE WHITE CAB-OVER SEMI-TRUCK (CENTERPIECE)
ctx.save();

// Ground Shadow
ctx.fillStyle = 'rgba(0, 0, 0, 0.65)';
ctx.beginPath();
ctx.ellipse(cx, cy + 225, 110, 18, 0, 0, Math.PI * 2);
ctx.fill();

function roundRect(ctx, x, y, w, h, r, fill, stroke) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.lineTo(x + w - r, y);
  ctx.arcTo(x + w, y, x + w, y + r, r);
  ctx.lineTo(x + w, y + h - r);
  ctx.arcTo(x + w, y + h, x + w - r, y + h, r);
  ctx.lineTo(x + r, y + h);
  ctx.arcTo(x, y + h, x, y + h - r, r);
  ctx.lineTo(x + r, y);
  ctx.closePath();
  if (fill) ctx.fill();
  if (stroke) ctx.stroke();
}

// Steer Tires (Deep Charcoal)
ctx.fillStyle = '#16191F';
roundRect(ctx, cx - 100, cy + 148, 26, 76, 9, true, false);
roundRect(ctx, cx + 74, cy + 148, 26, 76, 9, true, false);

// Chrome Alloy Wheels
ctx.fillStyle = '#BAC2CC';
roundRect(ctx, cx - 97, cy + 162, 20, 50, 6, true, false);
roundRect(ctx, cx + 77, cy + 162, 20, 50, 6, true, false);

// Side Mirrors & Dual Aero Mounts
ctx.fillStyle = '#1E2530';
// Left mirror
ctx.fillRect(cx - 108, cy - 24, 24, 5.5);
ctx.fillRect(cx - 108, cy + 14, 24, 5.5);
roundRect(ctx, cx - 114, cy - 35, 16, 68, 5, true, false);
// Right mirror
ctx.fillRect(cx + 84, cy - 24, 24, 5.5);
ctx.fillRect(cx + 84, cy + 14, 24, 5.5);
roundRect(ctx, cx + 98, cy - 35, 16, 68, 5, true, false);

// Mirror glass cyan reflections
ctx.fillStyle = '#94B8CE';
ctx.fillRect(cx - 111, cy - 31, 10, 60);
ctx.fillRect(cx + 101, cy - 31, 10, 60);

// Aerodynamic Roof Spoiler (Curved High-Roof Cab)
const cabGrad = ctx.createLinearGradient(cx - 95, cy - 130, cx + 95, cy + 180);
cabGrad.addColorStop(0.00, '#FFFFFF');
cabGrad.addColorStop(0.60, '#F1F4F8');
cabGrad.addColorStop(1.00, '#D6DDE6');

// Roof fairing shape with smooth chamfered curve
ctx.fillStyle = cabGrad;
ctx.beginPath();
ctx.moveTo(cx - 80, cy - 65);
ctx.lineTo(cx - 78, cy - 115);
ctx.quadraticCurveTo(cx - 50, cy - 145, cx, cy - 145);
ctx.quadraticCurveTo(cx + 50, cy - 145, cx + 78, cy - 115);
ctx.lineTo(cx + 80, cy - 65);
ctx.closePath();
ctx.fill();

// Roof air vents & aerodynamic groove lines
ctx.strokeStyle = '#CBD5E1';
ctx.lineWidth = 2.5;
ctx.beginPath();
ctx.moveTo(cx - 42, cy - 128);
ctx.lineTo(cx - 42, cy - 80);
ctx.moveTo(cx + 42, cy - 128);
ctx.lineTo(cx + 42, cy - 80);
ctx.stroke();

// Skylight Window / Sunroof
ctx.fillStyle = '#1A2636';
roundRect(ctx, cx - 24, cy - 122, 48, 14, 4, true, false);

// Sun Visor (Tinted Charcoal Blue visor with Clearance Lights)
ctx.fillStyle = '#182433';
ctx.beginPath();
ctx.moveTo(cx - 88, cy - 65);
ctx.lineTo(cx + 88, cy - 65);
ctx.lineTo(cx + 84, cy - 40);
ctx.lineTo(cx - 84, cy - 40);
ctx.closePath();
ctx.fill();

// Visor LED Marker Lights (Bright white & amber)
ctx.fillStyle = '#FFF8D4';
ctx.fillRect(cx - 46, cy - 56, 16, 5);
ctx.fillRect(cx + 30, cy - 56, 16, 5);
ctx.fillStyle = '#FFAE33';
ctx.fillRect(cx - 74, cy - 56, 11, 5);
ctx.fillRect(cx + 63, cy - 56, 11, 5);

// Windshield Glass (Curved modern panoramic glass)
const glassGrad = ctx.createLinearGradient(cx, cy - 40, cx, cy + 25);
glassGrad.addColorStop(0.00, '#192638');
glassGrad.addColorStop(0.50, '#314864');
glassGrad.addColorStop(1.00, '#152130');

ctx.fillStyle = glassGrad;
ctx.beginPath();
ctx.moveTo(cx - 82, cy - 38);
ctx.lineTo(cx + 82, cy - 38);
ctx.lineTo(cx + 78, cy + 22);
ctx.lineTo(cx - 78, cy + 22);
ctx.closePath();
ctx.fill();

// Windshield Reflection Slash
ctx.save();
ctx.fillStyle = 'rgba(255, 255, 255, 0.24)';
ctx.beginPath();
ctx.moveTo(cx - 28, cy - 38);
ctx.lineTo(cx - 4, cy - 38);
ctx.lineTo(cx - 24, cy + 22);
ctx.lineTo(cx - 48, cy + 22);
ctx.closePath();
ctx.fill();
ctx.restore();

// Windshield Wipers
ctx.strokeStyle = '#0E1722';
ctx.lineWidth = 3;
ctx.beginPath();
ctx.moveTo(cx - 45, cy + 20);
ctx.lineTo(cx - 25, cy - 8);
ctx.moveTo(cx + 10, cy + 20);
ctx.lineTo(cx + 30, cy - 8);
ctx.stroke();

// Main Cab Midsection (White with side aerodynamic flares)
ctx.fillStyle = cabGrad;
ctx.beginPath();
ctx.moveTo(cx - 84, cy + 22);
ctx.lineTo(cx + 84, cy + 22);
ctx.lineTo(cx + 86, cy + 125);
ctx.lineTo(cx - 86, cy + 125);
ctx.closePath();
ctx.fill();

// Side Aerodynamic Air Deflectors (Vertical corner fairings)
ctx.fillStyle = '#E2E8F0';
roundRect(ctx, cx - 90, cy + 22, 9, 105, 3, true, false);
roundRect(ctx, cx + 81, cy + 22, 9, 105, 3, true, false);

// Radiator Grille (Scania/Volvo Style Multi-Slat)
const GRILLE_X = cx - 60;
const GRILLE_W = 120;

// Dark mesh backing
ctx.fillStyle = '#16202E';
roundRect(ctx, GRILLE_X, cy + 32, GRILLE_W, 90, 8, true, false);

// Horizontal Chrome / White Grille Bars
for (let i = 0; i < 4; i++) {
  const gy = cy + 40 + i * 19;
  const slatGrad = ctx.createLinearGradient(GRILLE_X, gy, GRILLE_X + GRILLE_W, gy);
  slatGrad.addColorStop(0.00, '#DEE5ED');
  slatGrad.addColorStop(0.50, '#FFFFFF');
  slatGrad.addColorStop(1.00, '#C8D1DC');
  ctx.fillStyle = slatGrad;
  roundRect(ctx, GRILLE_X + 5, gy, GRILLE_W - 10, 11, 3.5, true, false);
}

// Center Badge Medallion
ctx.fillStyle = '#0F1D33';
ctx.beginPath();
ctx.arc(cx, cy + 45.5, 9, 0, Math.PI * 2);
ctx.fill();
ctx.strokeStyle = '#D4AF37';
ctx.lineWidth = 2;
ctx.stroke();

// Front Bumper (Heavy-Duty Lower Assembly)
const bumperGrad = ctx.createLinearGradient(cx, cy + 120, cx, cy + 185);
bumperGrad.addColorStop(0.00, '#FFFFFF');
bumperGrad.addColorStop(0.50, '#E5EBF2');
bumperGrad.addColorStop(1.00, '#CBD5E1');

ctx.fillStyle = bumperGrad;
ctx.beginPath();
ctx.moveTo(cx - 88, cy + 124);
ctx.lineTo(cx + 88, cy + 124);
ctx.lineTo(cx + 84, cy + 180);
ctx.lineTo(cx - 84, cy + 180);
ctx.closePath();
ctx.fill();

// Lower Central Intake Grille
ctx.fillStyle = '#182332';
roundRect(ctx, cx - 46, cy + 134, 92, 32, 5, true, false);

// Chrome horizontal bar in lower grille
ctx.fillStyle = '#E2E8F0';
ctx.fillRect(cx - 40, cy + 148, 80, 4);

// Front License Plate
ctx.fillStyle = '#FFFFFF';
ctx.fillRect(cx - 28, cy + 168, 56, 12);
ctx.strokeStyle = '#0F172A';
ctx.lineWidth = 1.2;
ctx.strokeRect(cx - 28, cy + 168, 56, 12);
ctx.fillStyle = '#1E3A8A';
ctx.fillRect(cx - 27, cy + 169, 9, 10);
ctx.fillStyle = '#0F172A';
ctx.font = 'bold 8.5px DejaVu-Sans';
ctx.textAlign = 'center';
ctx.fillText('68 TR', cx + 7, cy + 177.5);

// Modern Angular Headlight Clusters
function drawHeadlight(x, y, w, h, isLeft) {
  ctx.save();
  ctx.fillStyle = '#0F1824';
  roundRect(ctx, x, y, w, h, 6, true, false);

  // Main Projector Beam
  const lightGrad = ctx.createRadialGradient(
    isLeft ? x + 12 : x + w - 12,
    y + 16,
    2,
    isLeft ? x + 12 : x + w - 12,
    y + 16,
    11
  );
  lightGrad.addColorStop(0.0, '#FFFFFF');
  lightGrad.addColorStop(0.45, '#DCEBFA');
  lightGrad.addColorStop(1.0, '#658EB8');
  ctx.fillStyle = lightGrad;
  ctx.beginPath();
  ctx.arc(isLeft ? x + 12 : x + w - 12, y + 16, 9.5, 0, Math.PI * 2);
  ctx.fill();

  // LED DRL signature strip
  ctx.strokeStyle = '#E0F2FE';
  ctx.lineWidth = 2.5;
  ctx.beginPath();
  if (isLeft) {
    ctx.moveTo(x + 4, y + 6);
    ctx.lineTo(x + w - 4, y + 6);
    ctx.lineTo(x + w - 4, y + h - 6);
  } else {
    ctx.moveTo(x + w - 4, y + 6);
    ctx.lineTo(x + 4, y + 6);
    ctx.lineTo(x + 4, y + h - 6);
  }
  ctx.stroke();

  // Lower Fog Light
  ctx.fillStyle = '#FDE68A';
  ctx.beginPath();
  ctx.arc(isLeft ? x + w - 10 : x + 10, y + h - 11, 6.5, 0, Math.PI * 2);
  ctx.fill();
  ctx.restore();
}

drawHeadlight(cx - 84, cy + 128, 29, 44, true);
drawHeadlight(cx + 55, cy + 128, 29, 44, false);

// Cab Access Steps below bumper
ctx.fillStyle = '#334155';
ctx.fillRect(cx - 80, cy + 182, 22, 6);
ctx.fillRect(cx + 58, cy + 182, 22, 6);

ctx.restore(); // End truck

ctx.restore(); // End center disc clip

// Inner Bevel Shadow on Center Disc
ctx.save();
ctx.beginPath();
ctx.arc(cx, cy, R_CENTER, 0, Math.PI * 2);
ctx.strokeStyle = 'rgba(0, 0, 0, 0.45)';
ctx.lineWidth = 12;
ctx.stroke();
ctx.restore();

// 7. GOLDEN EMBOSSED CURVED TYPOGRAPHY
function drawCurvedLetter(char, alphaRad, r, isTop) {
  ctx.save();
  const x = cx + r * Math.sin(alphaRad);
  const y = cy - r * Math.cos(alphaRad);

  ctx.translate(x, y);
  ctx.rotate(alphaRad);

  // 3D Drop Shadow
  ctx.fillStyle = 'rgba(0, 0, 0, 0.7)';
  ctx.fillText(char, 2.5, 4.5);

  // Dark Bronze Base for 3D depth
  ctx.fillStyle = '#785012';
  ctx.fillText(char, 1.2, 2.2);

  // Radiant Golden Gradient Fill
  const charGrad = ctx.createLinearGradient(0, -32, 0, 32);
  charGrad.addColorStop(0.00, '#FFFBEA');
  charGrad.addColorStop(0.35, '#F7D678');
  charGrad.addColorStop(0.70, '#C99833');
  charGrad.addColorStop(1.00, '#865A15');

  ctx.fillStyle = charGrad;
  ctx.fillText(char, 0, 0);

  // Subtle Bevel Stroke
  ctx.strokeStyle = 'rgba(255, 255, 255, 0.65)';
  ctx.lineWidth = 1.2;
  ctx.strokeText(char, 0, 0);

  ctx.restore();
}

// 7A. TOP TEXT: "AKSARAY"
ctx.save();
ctx.font = '900 70px DejaVu-Sans';
ctx.textAlign = 'center';
ctx.textBaseline = 'middle';

const textTop = 'AKSARAY';
const charsTop = textTop.split('');
const rTop = (R_NAVY_OUTER + R_INNER_GOLD) / 2 + 6;

const startAlphaTop = -52 * Math.PI / 180;
const endAlphaTop = 52 * Math.PI / 180;
const stepTop = (endAlphaTop - startAlphaTop) / (charsTop.length - 1);

charsTop.forEach((char, i) => {
  const alpha = startAlphaTop + i * stepTop;
  drawCurvedLetter(char, alpha, rTop, true);
});
ctx.restore();

// 7B. BOTTOM TEXT: "NAKLİYECİLER"
ctx.save();
ctx.font = '900 60px DejaVu-Sans';
ctx.textAlign = 'center';
ctx.textBaseline = 'middle';

const textBottom = 'NAKLİYECİLER';
const charsBottom = textBottom.split('');
const rBottom = (R_NAVY_OUTER + R_INNER_GOLD) / 2 + 5;

const startAlphaBottom = 232 * Math.PI / 180;
const endAlphaBottom = 128 * Math.PI / 180;
const stepBottom = (startAlphaBottom - endAlphaBottom) / (charsBottom.length - 1);

charsBottom.forEach((char, i) => {
  const alpha = startAlphaBottom - i * stepBottom;
  drawCurvedLetter(char, alpha, rBottom, false);
});
ctx.restore();

// 7C. DECORATIVE SIDE GOLD STARS
function drawGoldStar(alphaRad, r, starRadius) {
  ctx.save();
  const x = cx + r * Math.sin(alphaRad);
  const y = cy - r * Math.cos(alphaRad);
  ctx.translate(x, y);
  ctx.rotate(alphaRad);

  ctx.beginPath();
  for (let i = 0; i < 5; i++) {
    ctx.lineTo(
      Math.cos((18 + i * 72) * Math.PI / 180) * starRadius,
      -Math.sin((18 + i * 72) * Math.PI / 180) * starRadius
    );
    ctx.lineTo(
      Math.cos((54 + i * 72) * Math.PI / 180) * (starRadius / 2.3),
      -Math.sin((54 + i * 72) * Math.PI / 180) * (starRadius / 2.3)
    );
  }
  ctx.closePath();
  ctx.fillStyle = outerGoldGrad;
  ctx.fill();
  ctx.strokeStyle = '#FFF8D0';
  ctx.lineWidth = 1.8;
  ctx.stroke();
  ctx.restore();
}

const rStar = (R_NAVY_OUTER + R_INNER_GOLD) / 2 + 5;
drawGoldStar(-90 * Math.PI / 180, rStar, 15); // 9 o'clock
drawGoldStar(90 * Math.PI / 180, rStar, 15);  // 3 o'clock

// Write master PNG
const buffer = canvas.toBuffer('image/png');
fs.writeFileSync('app/src/main/res/drawable/ic_aksaray_logo.png', buffer);
console.log('Final master icon rendered successfully! Size:', buffer.length);
