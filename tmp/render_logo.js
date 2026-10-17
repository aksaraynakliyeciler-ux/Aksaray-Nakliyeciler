const fs = require('fs');
const { createCanvas } = require('@napi-rs/canvas');

const SIZE = 1024;
const canvas = createCanvas(SIZE, SIZE);
const ctx = canvas.getContext('2d');

const cx = SIZE / 2;
const cy = SIZE / 2;

// Enable best quality
ctx.imageSmoothingEnabled = true;
ctx.imageSmoothingQuality = 'high';

// 1. Transparent background
ctx.clearRect(0, 0, SIZE, SIZE);

// Shadow for the entire badge
ctx.save();
ctx.shadowColor = 'rgba(0, 0, 0, 0.45)';
ctx.shadowBlur = 40;
ctx.shadowOffsetY = 16;
ctx.beginPath();
ctx.arc(cx, cy, 470, 0, Math.PI * 2);
ctx.fillStyle = '#172948';
ctx.fill();
ctx.restore();

// 2. Outermost Metallic Gold Ring (Bevel effect)
const outerGoldGrad = ctx.createLinearGradient(cx - 470, cy - 470, cx + 470, cy + 470);
outerGoldGrad.addColorStop(0.0, '#FFE8B0');
outerGoldGrad.addColorStop(0.2, '#DDB366');
outerGoldGrad.addColorStop(0.4, '#8E6725');
outerGoldGrad.addColorStop(0.6, '#F9E0A2');
outerGoldGrad.addColorStop(0.8, '#C69A45');
outerGoldGrad.addColorStop(1.0, '#754F15');

ctx.beginPath();
ctx.arc(cx, cy, 470, 0, Math.PI * 2);
ctx.fillStyle = outerGoldGrad;
ctx.fill();

// Inner cut of outer gold ring -> Navy Blue annular ring
const R_NAVY_OUTER = 445;
ctx.beginPath();
ctx.arc(cx, cy, R_NAVY_OUTER, 0, Math.PI * 2);
const navyGrad = ctx.createRadialGradient(cx, cy - 100, 50, cx, cy, 470);
navyGrad.addColorStop(0.0, '#223A60');
navyGrad.addColorStop(0.7, '#162744');
navyGrad.addColorStop(1.0, '#0D1728');
ctx.fillStyle = navyGrad;
ctx.fill();

// Subtle concentric circular brushed metal texture in the navy ring
ctx.save();
ctx.lineWidth = 1.2;
ctx.strokeStyle = 'rgba(255, 255, 255, 0.04)';
for (let r = 345; r <= 440; r += 5) {
  ctx.beginPath();
  ctx.arc(cx, cy, r, 0, Math.PI * 2);
  ctx.stroke();
}
ctx.restore();

// Inner Gold Border of Navy Ring
const R_INNER_GOLD = 330;
ctx.save();
ctx.lineWidth = 8;
const innerGoldGrad = ctx.createLinearGradient(cx - 330, cy - 330, cx + 330, cy + 330);
innerGoldGrad.addColorStop(0.0, '#FFF2D0');
innerGoldGrad.addColorStop(0.3, '#CFA24D');
innerGoldGrad.addColorStop(0.7, '#8A611D');
innerGoldGrad.addColorStop(1.0, '#E8C77B');
ctx.strokeStyle = innerGoldGrad;
ctx.beginPath();
ctx.arc(cx, cy, R_INNER_GOLD, 0, Math.PI * 2);
ctx.stroke();
ctx.restore();

// 3. Center Illustration Disc (Clipping region for Landscape & Truck)
const R_CENTER = R_INNER_GOLD - 4;
ctx.save();
ctx.beginPath();
ctx.arc(cx, cy, R_CENTER, 0, Math.PI * 2);
ctx.clip();

// Sky Gradient: Twilight blue-teal down to warm golden/apricot glow
const skyGrad = ctx.createLinearGradient(cx, cy - R_CENTER, cx, cy + 120);
skyGrad.addColorStop(0.0, '#668FA8');
skyGrad.addColorStop(0.35, '#8EAEC0');
skyGrad.addColorStop(0.70, '#D4B8A0');
skyGrad.addColorStop(1.0, '#F5D3AC');
ctx.fillStyle = skyGrad;
ctx.fillRect(cx - R_CENTER, cy - R_CENTER, R_CENTER * 2, R_CENTER * 2);

// Distant Mountain Ranges (Layer 1 - Soft distant peaks)
ctx.fillStyle = '#A38B7C';
ctx.beginPath();
ctx.moveTo(cx - 330, cy + 80);
ctx.lineTo(cx - 220, cy + 10);
ctx.lineTo(cx - 150, cy + 45);
ctx.lineTo(cx - 50, cy - 30);
ctx.lineTo(cx + 80, cy + 30);
ctx.lineTo(cx + 200, cy - 20);
ctx.lineTo(cx + 330, cy + 80);
ctx.lineTo(cx + 330, cy + 200);
ctx.lineTo(cx - 330, cy + 200);
ctx.closePath();
ctx.fill();

// Main Mount Hasan (Hasan Dağı) - Majestic Volcanic Peak
ctx.save();
const mtnGrad = ctx.createLinearGradient(cx, cy - 180, cx, cy + 120);
mtnGrad.addColorStop(0.0, '#B89B84');
mtnGrad.addColorStop(0.5, '#8E7361');
mtnGrad.addColorStop(1.0, '#655042');

ctx.fillStyle = mtnGrad;
ctx.beginPath();
ctx.moveTo(cx - 330, cy + 120);
ctx.lineTo(cx - 240, cy + 40);
ctx.lineTo(cx - 180, cy - 10);
ctx.lineTo(cx - 90, cy - 110);
ctx.lineTo(cx - 30, cy - 165); // Left crater rim
ctx.lineTo(cx, cy - 150);      // Crater dip
ctx.lineTo(cx + 35, cy - 168); // Right crater rim
ctx.lineTo(cx + 100, cy - 105);
ctx.lineTo(cx + 200, cy + 10);
ctx.lineTo(cx + 280, cy + 60);
ctx.lineTo(cx + 330, cy + 120);
ctx.closePath();
ctx.fill();

// Snowy Peak (White snow caps with soft blue-grey shadows)
ctx.fillStyle = '#FFFFFF';
ctx.beginPath();
ctx.moveTo(cx - 30, cy - 165);
ctx.lineTo(cx, cy - 150);
ctx.lineTo(cx + 35, cy - 168);
ctx.lineTo(cx + 70, cy - 120);
ctx.lineTo(cx + 50, cy - 110);
ctx.lineTo(cx + 40, cy - 90);
ctx.lineTo(cx + 10, cy - 100);
ctx.lineTo(cx - 15, cy - 85);
ctx.lineTo(cx - 40, cy - 105);
ctx.lineTo(cx - 70, cy - 120);
ctx.closePath();
ctx.fill();

// Shaded ridges on snow
ctx.fillStyle = 'rgba(215, 230, 245, 0.7)';
ctx.beginPath();
ctx.moveTo(cx, cy - 150);
ctx.lineTo(cx + 35, cy - 168);
ctx.lineTo(cx + 55, cy - 130);
ctx.lineTo(cx + 20, cy - 105);
ctx.closePath();
ctx.fill();

// Mountain shadow side (contrast)
ctx.fillStyle = 'rgba(70, 50, 40, 0.25)';
ctx.beginPath();
ctx.moveTo(cx, cy - 150);
ctx.lineTo(cx + 35, cy - 168);
ctx.lineTo(cx + 100, cy - 105);
ctx.lineTo(cx + 200, cy + 10);
ctx.lineTo(cx + 280, cy + 60);
ctx.lineTo(cx + 330, cy + 120);
ctx.lineTo(cx, cy + 120);
ctx.closePath();
ctx.fill();
ctx.restore();

// Dark Ground / Road Base
ctx.fillStyle = '#111A29';
ctx.fillRect(cx - 330, cy + 105, 660, 250);

// Road subtle perspective lines
ctx.save();
ctx.strokeStyle = '#1D2E47';
ctx.lineWidth = 3;
ctx.beginPath();
ctx.moveTo(cx - 200, cy + 325);
ctx.lineTo(cx - 90, cy + 110);
ctx.moveTo(cx + 200, cy + 325);
ctx.lineTo(cx + 90, cy + 110);
ctx.stroke();
ctx.restore();

// 4. THE WHITE SEMI-TRUCK (Crisp front view, Scania/Volvo European cab-over)
// Truck coordinates: centered at cx, width ~ 200px, height ~ 290px
ctx.save();

// Truck Drop Shadow on ground
ctx.fillStyle = 'rgba(0, 0, 0, 0.7)';
ctx.beginPath();
ctx.ellipse(cx, cy + 225, 105, 18, 0, 0, Math.PI * 2);
ctx.fill();

// Helper drawing rounded rectangle
function roundRect(ctx, x, y, w, h, r, fill, stroke) {
  ctx.beginPath();
  ctx.moveTo(x + r, y);
  ctx.lineTo(x + w - r, y);
  ctx.arcTo(x + w, y, x + w, y + r, r);
  ctx.lineTo(x + w, y + h - r);
  ctx.arcTo(x + w, y + h, x + w - r, y + h, r);
  ctx.lineTo(x + r, y + h);
  ctx.arcTo(x, y + h, x, y + h - r, r);
  ctx.lineTo(x, y + r);
  ctx.arcTo(x, y, x + r, y, r);
  ctx.closePath();
  if (fill) ctx.fill();
  if (stroke) ctx.stroke();
}

// Wheels (Front steer tires)
ctx.fillStyle = '#1A1A1A';
roundRect(ctx, cx - 96, cy + 145, 24, 75, 8, true, false);
roundRect(ctx, cx + 72, cy + 145, 24, 75, 8, true, false);

// Wheel Hub Rims (Metallic chrome silver)
ctx.fillStyle = '#B0B8C0';
roundRect(ctx, cx - 93, cy + 160, 18, 48, 5, true, false);
roundRect(ctx, cx + 75, cy + 160, 18, 48, 5, true, false);

// Side Mirrors & Brackets
ctx.fillStyle = '#222A35';
// Left mirror bracket
ctx.fillRect(cx - 105, cy - 25, 22, 6);
ctx.fillRect(cx - 105, cy + 15, 22, 6);
roundRect(ctx, cx - 110, cy - 35, 14, 64, 4, true, false);
// Right mirror bracket
ctx.fillRect(cx + 83, cy - 25, 22, 6);
ctx.fillRect(cx + 83, cy + 15, 22, 6);
roundRect(ctx, cx + 96, cy - 35, 14, 64, 4, true, false);

// Mirror glass reflection (cyan-tinted silver)
ctx.fillStyle = '#A0C4D8';
ctx.fillRect(cx - 108, cy - 32, 10, 58);
ctx.fillRect(cx + 98, cy - 32, 10, 58);

// Cab Body - Aerodynamic Roof Spoiler / Fairing
const cabGrad = ctx.createLinearGradient(cx - 90, cy - 140, cx + 90, cy + 200);
cabGrad.addColorStop(0.0, '#FFFFFF');
cabGrad.addColorStop(0.6, '#F2F5F8');
cabGrad.addColorStop(1.0, '#D8DFE8');

// Top Roof Cap
ctx.fillStyle = cabGrad;
ctx.beginPath();
ctx.moveTo(cx - 78, cy - 130);
ctx.quadraticCurveTo(cx, cy - 146, cx + 78, cy - 130);
ctx.lineTo(cx + 84, cy - 70);
ctx.lineTo(cx - 84, cy - 70);
ctx.closePath();
ctx.fill();

// Sun Visor (Dark Charcoal/Blue with Marker Lights)
ctx.fillStyle = '#1D2A3A';
ctx.beginPath();
ctx.moveTo(cx - 86, cy - 65);
ctx.lineTo(cx + 86, cy - 65);
ctx.lineTo(cx + 83, cy - 42);
ctx.lineTo(cx - 83, cy - 42);
ctx.closePath();
ctx.fill();

// Sun Visor Marker Lights (Amber/White LEDs)
ctx.fillStyle = '#FFF8D0';
ctx.fillRect(cx - 48, cy - 58, 16, 6);
ctx.fillRect(cx + 32, cy - 58, 16, 6);
ctx.fillStyle = '#FFAE33';
ctx.fillRect(cx - 72, cy - 58, 10, 6);
ctx.fillRect(cx + 62, cy - 58, 10, 6);

// Windshield Glass (Curved Tinted Glass)
const glassGrad = ctx.createLinearGradient(cx, cy - 42, cx, cy + 25);
glassGrad.addColorStop(0.0, '#1E2D40');
glassGrad.addColorStop(0.5, '#354E6B');
glassGrad.addColorStop(1.0, '#152130');

ctx.fillStyle = glassGrad;
ctx.beginPath();
ctx.moveTo(cx - 80, cy - 40);
ctx.lineTo(cx + 80, cy - 40);
ctx.lineTo(cx + 76, cy + 20);
ctx.lineTo(cx - 76, cy + 20);
ctx.closePath();
ctx.fill();

// Windshield Reflection highlight
ctx.save();
ctx.fillStyle = 'rgba(255, 255, 255, 0.22)';
ctx.beginPath();
ctx.moveTo(cx - 30, cy - 40);
ctx.lineTo(cx - 5, cy - 40);
ctx.lineTo(cx - 25, cy + 20);
ctx.lineTo(cx - 50, cy + 20);
ctx.closePath();
ctx.fill();
ctx.restore();

// Windshield Wipers
ctx.strokeStyle = '#0E1722';
ctx.lineWidth = 3;
ctx.beginPath();
ctx.moveTo(cx - 45, cy + 18);
ctx.lineTo(cx - 25, cy - 10);
ctx.moveTo(cx + 10, cy + 18);
ctx.lineTo(cx + 30, cy - 10);
ctx.stroke();

// Main Cab Lower Body (White with realistic panel lines)
ctx.fillStyle = cabGrad;
ctx.beginPath();
ctx.moveTo(cx - 82, cy + 20);
ctx.lineTo(cx + 82, cy + 20);
ctx.lineTo(cx + 84, cy + 120);
ctx.lineTo(cx - 84, cy + 120);
ctx.closePath();
ctx.fill();

// Side Aerodynamic Air Deflectors (Fenders)
ctx.fillStyle = '#E2E8F0';
ctx.fillRect(cx - 88, cy + 20, 8, 100);
ctx.fillRect(cx + 80, cy + 20, 8, 100);

// Modern Multi-Slat Front Radiator Grille (Scania/Volvo Style)
const R_GRILLE_X = cx - 58;
const R_GRILLE_W = 116;

// Grille Background (Dark metallic mesh)
ctx.fillStyle = '#182230';
roundRect(ctx, R_GRILLE_X, cy + 30, R_GRILLE_W, 85, 8, true, false);

// Horizontal Grille Slats (White/Chrome layered)
for (let i = 0; i < 4; i++) {
  const gy = cy + 38 + i * 18;
  const slatGrad = ctx.createLinearGradient(R_GRILLE_X, gy, R_GRILLE_X + R_GRILLE_W, gy);
  slatGrad.addColorStop(0.0, '#E0E6ED');
  slatGrad.addColorStop(0.5, '#FFFFFF');
  slatGrad.addColorStop(1.0, '#CFD6DE');
  ctx.fillStyle = slatGrad;
  roundRect(ctx, R_GRILLE_X + 4, gy, R_GRILLE_W - 8, 10, 3, true, false);
}

// Center Brand Emblem Badge
ctx.fillStyle = '#0F1E36';
ctx.beginPath();
ctx.arc(cx, cy + 44, 9, 0, Math.PI * 2);
ctx.fill();
ctx.strokeStyle = '#D4AF37';
ctx.lineWidth = 2;
ctx.stroke();

// Front Bumper (Lower section)
const bumperGrad = ctx.createLinearGradient(cx, cy + 115, cx, cy + 185);
bumperGrad.addColorStop(0.0, '#FFFFFF');
bumperGrad.addColorStop(0.5, '#E5EBF2');
bumperGrad.addColorStop(1.0, '#CBD5E1');

ctx.fillStyle = bumperGrad;
ctx.beginPath();
ctx.moveTo(cx - 86, cy + 120);
ctx.lineTo(cx + 86, cy + 120);
ctx.lineTo(cx + 82, cy + 175);
ctx.lineTo(cx - 82, cy + 175);
ctx.closePath();
ctx.fill();

// Lower Front Air Intake Grille
ctx.fillStyle = '#1A2433';
roundRect(ctx, cx - 44, cy + 130, 88, 30, 4, true, false);

// License Plate Holder
ctx.fillStyle = '#FFFFFF';
ctx.fillRect(cx - 26, cy + 164, 52, 11);
ctx.strokeStyle = '#111827';
ctx.lineWidth = 1.2;
ctx.strokeRect(cx - 26, cy + 164, 52, 11);
ctx.fillStyle = '#1E3A8A';
ctx.fillRect(cx - 25, cy + 165, 8, 9);
ctx.fillStyle = '#111827';
ctx.font = 'bold 8px DejaVu-Sans';
ctx.textAlign = 'center';
ctx.fillText('68 TR', cx + 6, cy + 172.5);

// Headlight Clusters (Left & Right - Crystal multi-reflector with LED strips)
function drawHeadlight(x, y, w, h, isLeft) {
  ctx.save();
  // Housing
  ctx.fillStyle = '#0F1722';
  roundRect(ctx, x, y, w, h, 6, true, false);

  // Main Xenon/LED Lens
  const lightGrad = ctx.createRadialGradient(x + w / 2, y + h / 2, 2, x + w / 2, y + h / 2, w / 2);
  lightGrad.addColorStop(0.0, '#FFFFFF');
  lightGrad.addColorStop(0.5, '#D8E8F8');
  lightGrad.addColorStop(1.0, '#6A92BA');
  ctx.fillStyle = lightGrad;
  ctx.beginPath();
  ctx.arc(isLeft ? x + 12 : x + w - 12, y + 15, 9, 0, Math.PI * 2);
  ctx.fill();

  // LED DRL Light Guide (Signature boomerang/strip)
  ctx.strokeStyle = '#E0F2FE';
  ctx.lineWidth = 2.5;
  ctx.beginPath();
  if (isLeft) {
    ctx.moveTo(x + 4, y + 5);
    ctx.lineTo(x + w - 4, y + 5);
    ctx.lineTo(x + w - 4, y + h - 5);
  } else {
    ctx.moveTo(x + w - 4, y + 5);
    ctx.lineTo(x + 4, y + 5);
    ctx.lineTo(x + 4, y + h - 5);
  }
  ctx.stroke();

  // Fog lamp
  ctx.fillStyle = '#FDE68A';
  ctx.beginPath();
  ctx.arc(isLeft ? x + w - 10 : x + 10, y + h - 10, 6, 0, Math.PI * 2);
  ctx.fill();
  ctx.restore();
}

drawHeadlight(cx - 82, cy + 124, 28, 42, true);
drawHeadlight(cx + 54, cy + 124, 28, 42, false);

// Steps / Entry Ladders beneath bumper
ctx.fillStyle = '#334155';
ctx.fillRect(cx - 78, cy + 178, 20, 6);
ctx.fillRect(cx + 58, cy + 178, 20, 6);

ctx.restore(); // Exit truck context

ctx.restore(); // Exit center circle clip

// 5. INNER SHADOW OVER CENTER DISC
ctx.save();
ctx.beginPath();
ctx.arc(cx, cy, R_CENTER, 0, Math.PI * 2);
ctx.strokeStyle = 'rgba(0, 0, 0, 0.4)';
ctx.lineWidth = 10;
ctx.stroke();
ctx.restore();

// 6. CURVED 3D GOLDEN TEXT ("AKSARAY" & "NAKLİYECİLER")
function drawCurvedText(text, radius, startAngle, endAngle, isTop) {
  ctx.save();
  ctx.font = '900 68px DejaVu-Sans';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';

  const chars = text.split('');
  const totalAngle = endAngle - startAngle;
  const step = totalAngle / (chars.length - 1);

  for (let i = 0; i < chars.length; i++) {
    const char = chars[i];
    const angle = startAngle + i * step;

    ctx.save();
    ctx.translate(cx, cy);
    ctx.rotate(angle);
    ctx.translate(0, isTop ? -radius : radius);
    if (!isTop) {
      ctx.rotate(Math.PI);
    }

    // 3D Shadow layer
    ctx.fillStyle = 'rgba(0, 0, 0, 0.6)';
    ctx.fillText(char, 2, 4);

    // Deep gold base
    ctx.fillStyle = '#8B651D';
    ctx.fillText(char, 1, 2);

    // Bright 3D metallic gold face
    const charGrad = ctx.createLinearGradient(0, -35, 0, 35);
    charGrad.addColorStop(0.0, '#FFF5D0');
    charGrad.addColorStop(0.4, '#F5D075');
    charGrad.addColorStop(0.7, '#C59530');
    charGrad.addColorStop(1.0, '#8A5D16');

    ctx.fillStyle = charGrad;
    ctx.fillText(char, 0, 0);

    // Fine gold highlight stroke
    ctx.strokeStyle = '#FFFBEA';
    ctx.lineWidth = 1.2;
    ctx.strokeText(char, 0, 0);

    ctx.restore();
  }
  ctx.restore();
}

// "AKSARAY" along the top arc (approx -65 deg to +65 deg)
const rTextTop = (R_NAVY_OUTER + R_INNER_GOLD) / 2 + 6;
drawCurvedText('AKSARAY', rTextTop, -Math.PI * 0.33, Math.PI * 0.33, true);

// "NAKLİYECİLER" along the bottom arc (approx +115 deg to +65 deg inverted)
const rTextBottom = (R_NAVY_OUTER + R_INNER_GOLD) / 2 + 4;
drawCurvedText('NAKLİYECİLER', rTextBottom, Math.PI * 0.70, -Math.PI * 0.70, false);

// Decorative 5-point Gold Stars on sides
function drawGoldStar(x, y, r) {
  ctx.save();
  ctx.translate(x, y);
  ctx.beginPath();
  for (let i = 0; i < 5; i++) {
    ctx.lineTo(Math.cos((18 + i * 72) * Math.PI / 180) * r, -Math.sin((18 + i * 72) * Math.PI / 180) * r);
    ctx.lineTo(Math.cos((54 + i * 72) * Math.PI / 180) * (r / 2.2), -Math.sin((54 + i * 72) * Math.PI / 180) * (r / 2.2));
  }
  ctx.closePath();
  ctx.fillStyle = outerGoldGrad;
  ctx.fill();
  ctx.strokeStyle = '#FFEAA7';
  ctx.lineWidth = 1.5;
  ctx.stroke();
  ctx.restore();
}

const rStar = (R_NAVY_OUTER + R_INNER_GOLD) / 2;
drawGoldStar(cx - rStar, cy, 14);
drawGoldStar(cx + rStar, cy, 14);

// Write master PNG
const buffer = canvas.toBuffer('image/png');
fs.writeFileSync('/tmp/master_icon.png', buffer);
console.log('Master icon generated successfully, size:', buffer.length);
