const fs = require('fs');
const { createCanvas, GlobalFonts } = require('/tmp/canvas/node_modules/@napi-rs/canvas');

// Register font
try {
  GlobalFonts.registerFromPath('/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf', 'AppSerifBold');
  console.log('Registered AppSerifBold font');
} catch (e) {
  console.log('Font registration notice:', e.message);
}

// Draw the complete 3D Aksaray Nakliyeciler Emblem at (cx, cy) with outer radius R
function drawEmblem(ctx, cx, cy, R) {
  const scale = R / 470; // 470 is base reference radius

  ctx.save();
  ctx.imageSmoothingEnabled = true;
  ctx.imageSmoothingQuality = 'high';

  // 1. EMBLEM SHADOW (Multi-layered realistic studio shadow)
  ctx.save();
  // Ambient diffuse shadow
  ctx.shadowColor = 'rgba(12, 20, 34, 0.22)';
  ctx.shadowBlur = 55 * scale;
  ctx.shadowOffsetX = 0;
  ctx.shadowOffsetY = 24 * scale;
  ctx.beginPath();
  ctx.arc(cx, cy, R, 0, Math.PI * 2);
  ctx.fillStyle = '#0F172A';
  ctx.fill();

  // Contact shadow
  ctx.shadowColor = 'rgba(12, 20, 34, 0.35)';
  ctx.shadowBlur = 22 * scale;
  ctx.shadowOffsetY = 12 * scale;
  ctx.beginPath();
  ctx.arc(cx, cy, R, 0, Math.PI * 2);
  ctx.fill();
  ctx.restore();

  // 2. OUTERMOST METALLIC CHAMPAGNE-GOLD BEVELED RING
  const outerGoldGrad = ctx.createLinearGradient(cx - R, cy - R, cx + R, cy + R);
  outerGoldGrad.addColorStop(0.00, '#FFF5D6');
  outerGoldGrad.addColorStop(0.18, '#E5C47D');
  outerGoldGrad.addColorStop(0.38, '#A17A35');
  outerGoldGrad.addColorStop(0.55, '#FCE8B0');
  outerGoldGrad.addColorStop(0.72, '#C89F52');
  outerGoldGrad.addColorStop(0.88, '#E2C078');
  outerGoldGrad.addColorStop(1.00, '#7D571C');

  ctx.beginPath();
  ctx.arc(cx, cy, R, 0, Math.PI * 2);
  ctx.fillStyle = outerGoldGrad;
  ctx.fill();

  // Fine bevel highlight rim
  ctx.save();
  ctx.strokeStyle = 'rgba(255, 255, 255, 0.6)';
  ctx.lineWidth = 2 * scale;
  ctx.beginPath();
  ctx.arc(cx, cy, R - 1.5 * scale, 0, Math.PI * 2);
  ctx.stroke();
  ctx.restore();

  // 3. NAVY BLUE METALLIC ANNULAR RING
  const R_NAVY_OUTER = 444 * scale;
  const navyGrad = ctx.createRadialGradient(cx - 60 * scale, cy - 80 * scale, 40 * scale, cx, cy, R);
  navyGrad.addColorStop(0.00, '#243C62');
  navyGrad.addColorStop(0.40, '#192C4A');
  navyGrad.addColorStop(0.75, '#122036');
  navyGrad.addColorStop(1.00, '#0A1322');

  ctx.beginPath();
  ctx.arc(cx, cy, R_NAVY_OUTER, 0, Math.PI * 2);
  ctx.fillStyle = navyGrad;
  ctx.fill();

  // Subtle concentric brushed metal rings in the navy band
  ctx.save();
  ctx.lineWidth = 1.0 * scale;
  ctx.strokeStyle = 'rgba(255, 255, 255, 0.035)';
  for (let r = 330 * scale; r <= 440 * scale; r += 4.5 * scale) {
    ctx.beginPath();
    ctx.arc(cx, cy, r, 0, Math.PI * 2);
    ctx.stroke();
  }
  ctx.restore();

  // Inner gold beveled border of Navy ring
  const R_INNER_GOLD = 328 * scale;
  ctx.save();
  ctx.lineWidth = 8 * scale;
  const innerGoldGrad = ctx.createLinearGradient(cx - 328 * scale, cy - 328 * scale, cx + 328 * scale, cy + 328 * scale);
  innerGoldGrad.addColorStop(0.0, '#FFF6DB');
  innerGoldGrad.addColorStop(0.25, '#D6AD57');
  innerGoldGrad.addColorStop(0.55, '#8F6620');
  innerGoldGrad.addColorStop(0.80, '#F5DA98');
  innerGoldGrad.addColorStop(1.0, '#AA8132');
  ctx.strokeStyle = innerGoldGrad;
  ctx.beginPath();
  ctx.arc(cx, cy, R_INNER_GOLD, 0, Math.PI * 2);
  ctx.stroke();
  ctx.restore();

  // 4. INNER ARTWORK DISC (Mount Hasan + Sunset + White Truck)
  const R_CENTER = R_INNER_GOLD - 4 * scale;
  ctx.save();
  ctx.beginPath();
  ctx.arc(cx, cy, R_CENTER, 0, Math.PI * 2);
  ctx.clip();

  // Sunset Sky Gradient
  const skyGrad = ctx.createLinearGradient(cx, cy - R_CENTER, cx, cy + 90 * scale);
  skyGrad.addColorStop(0.00, '#5E829E');
  skyGrad.addColorStop(0.30, '#82A3BA');
  skyGrad.addColorStop(0.65, '#CFAEA0');
  skyGrad.addColorStop(0.88, '#F0CBB1');
  skyGrad.addColorStop(1.00, '#FBE0CA');
  ctx.fillStyle = skyGrad;
  ctx.fillRect(cx - R_CENTER, cy - R_CENTER, R_CENTER * 2, R_CENTER * 2);

  // Distant Low Mountain Ridges
  ctx.fillStyle = '#A38B7C';
  ctx.beginPath();
  ctx.moveTo(cx - 320 * scale, cy + 70 * scale);
  ctx.lineTo(cx - 210 * scale, cy + 20 * scale);
  ctx.lineTo(cx - 130 * scale, cy + 45 * scale);
  ctx.lineTo(cx - 40 * scale, cy - 10 * scale);
  ctx.lineTo(cx + 80 * scale, cy + 35 * scale);
  ctx.lineTo(cx + 190 * scale, cy - 10 * scale);
  ctx.lineTo(cx + 320 * scale, cy + 70 * scale);
  ctx.lineTo(cx + 320 * scale, cy + 180 * scale);
  ctx.lineTo(cx - 320 * scale, cy + 180 * scale);
  ctx.closePath();
  ctx.fill();

  // Hasan Dağı (Mount Hasan) - Volcanic stratovolcano
  ctx.save();
  const mtnGrad = ctx.createLinearGradient(cx, cy - 170 * scale, cx, cy + 110 * scale);
  mtnGrad.addColorStop(0.0, '#BA9F8A');
  mtnGrad.addColorStop(0.5, '#917765');
  mtnGrad.addColorStop(1.0, '#665143');

  ctx.fillStyle = mtnGrad;
  ctx.beginPath();
  ctx.moveTo(cx - 320 * scale, cy + 110 * scale);
  ctx.lineTo(cx - 230 * scale, cy + 35 * scale);
  ctx.lineTo(cx - 170 * scale, cy - 15 * scale);
  ctx.lineTo(cx - 85 * scale, cy - 110 * scale);
  ctx.lineTo(cx - 25 * scale, cy - 162 * scale); // Left summit rim
  ctx.lineTo(cx + 5 * scale, cy - 148 * scale);  // Caldera dip
  ctx.lineTo(cx + 40 * scale, cy - 166 * scale); // Right peak rim
  ctx.lineTo(cx + 105 * scale, cy - 105 * scale);
  ctx.lineTo(cx + 195 * scale, cy + 10 * scale);
  ctx.lineTo(cx + 270 * scale, cy + 55 * scale);
  ctx.lineTo(cx + 320 * scale, cy + 110 * scale);
  ctx.closePath();
  ctx.fill();

  // Mountain Shading & Ridges (3D Volcanic relief)
  ctx.fillStyle = 'rgba(60, 42, 33, 0.28)';
  ctx.beginPath();
  ctx.moveTo(cx + 5 * scale, cy - 148 * scale);
  ctx.lineTo(cx + 40 * scale, cy - 166 * scale);
  ctx.lineTo(cx + 105 * scale, cy - 105 * scale);
  ctx.lineTo(cx + 195 * scale, cy + 10 * scale);
  ctx.lineTo(cx + 270 * scale, cy + 55 * scale);
  ctx.lineTo(cx + 320 * scale, cy + 110 * scale);
  ctx.lineTo(cx, cy + 110 * scale);
  ctx.closePath();
  ctx.fill();

  // Snow Cap on Mount Hasan
  ctx.fillStyle = '#FFFFFF';
  ctx.beginPath();
  ctx.moveTo(cx - 25 * scale, cy - 162 * scale);
  ctx.lineTo(cx + 5 * scale, cy - 148 * scale);
  ctx.lineTo(cx + 40 * scale, cy - 166 * scale);
  ctx.lineTo(cx + 72 * scale, cy - 118 * scale);
  ctx.lineTo(cx + 52 * scale, cy - 108 * scale);
  ctx.lineTo(cx + 42 * scale, cy - 88 * scale);
  ctx.lineTo(cx + 12 * scale, cy - 98 * scale);
  ctx.lineTo(cx - 12 * scale, cy - 82 * scale);
  ctx.lineTo(cx - 38 * scale, cy - 102 * scale);
  ctx.lineTo(cx - 68 * scale, cy - 118 * scale);
  ctx.closePath();
  ctx.fill();

  // Snow shading / crevasses
  ctx.fillStyle = 'rgba(205, 225, 245, 0.75)';
  ctx.beginPath();
  ctx.moveTo(cx + 5 * scale, cy - 148 * scale);
  ctx.lineTo(cx + 40 * scale, cy - 166 * scale);
  ctx.lineTo(cx + 56 * scale, cy - 128 * scale);
  ctx.lineTo(cx + 22 * scale, cy - 102 * scale);
  ctx.closePath();
  ctx.fill();
  ctx.restore();

  // Dark Horizon / Asphalt Road Base
  ctx.fillStyle = '#101724';
  ctx.fillRect(cx - 320 * scale, cy + 98 * scale, 640 * scale, 240 * scale);

  // Subtle perspective road stripes
  ctx.save();
  ctx.strokeStyle = '#1B263B';
  ctx.lineWidth = 3 * scale;
  ctx.beginPath();
  ctx.moveTo(cx - 180 * scale, cy + 310 * scale);
  ctx.lineTo(cx - 80 * scale, cy + 102 * scale);
  ctx.moveTo(cx + 180 * scale, cy + 310 * scale);
  ctx.lineTo(cx + 80 * scale, cy + 102 * scale);
  ctx.stroke();
  ctx.restore();

  // 5. THE CRISP WHITE SCANIA CABOVER SEMI-TRUCK
  ctx.save();

  // Truck contact shadow on road
  ctx.fillStyle = 'rgba(0, 0, 0, 0.75)';
  ctx.beginPath();
  ctx.ellipse(cx, cy + 222 * scale, 102 * scale, 18 * scale, 0, 0, Math.PI * 2);
  ctx.fill();

  function rRect(x, y, w, h, r, fill, stroke) {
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

  // Wheels / Steer Tires
  ctx.fillStyle = '#171B21';
  rRect(cx - 96 * scale, cy + 142 * scale, 24 * scale, 76 * scale, 8 * scale, true, false);
  rRect(cx + 72 * scale, cy + 142 * scale, 24 * scale, 76 * scale, 8 * scale, true, false);

  // Wheel Alloy Rims
  ctx.fillStyle = '#B4BDC7';
  rRect(cx - 93 * scale, cy + 158 * scale, 18 * scale, 48 * scale, 5 * scale, true, false);
  rRect(cx + 75 * scale, cy + 158 * scale, 18 * scale, 48 * scale, 5 * scale, true, false);

  // Wheel Hub Center
  ctx.fillStyle = '#475569';
  ctx.beginPath();
  ctx.arc(cx - 84 * scale, cy + 182 * scale, 5 * scale, 0, Math.PI * 2);
  ctx.arc(cx + 84 * scale, cy + 182 * scale, 5 * scale, 0, Math.PI * 2);
  ctx.fill();

  // Aerodynamic Mirror Assemblies
  ctx.fillStyle = '#1E2530';
  // Left mirror
  ctx.fillRect(cx - 104 * scale, cy - 25 * scale, 20 * scale, 6 * scale);
  ctx.fillRect(cx - 104 * scale, cy + 15 * scale, 20 * scale, 6 * scale);
  rRect(cx - 110 * scale, cy - 36 * scale, 14 * scale, 66 * scale, 4 * scale, true, false);
  // Right mirror
  ctx.fillRect(cx + 84 * scale, cy - 25 * scale, 20 * scale, 6 * scale);
  ctx.fillRect(cx + 84 * scale, cy + 15 * scale, 20 * scale, 6 * scale);
  rRect(cx + 96 * scale, cy - 36 * scale, 14 * scale, 66 * scale, 4 * scale, true, false);

  // Mirror glass reflective surface
  ctx.fillStyle = '#A3C8DC';
  ctx.fillRect(cx - 108 * scale, cy - 33 * scale, 10 * scale, 60 * scale);
  ctx.fillRect(cx + 98 * scale, cy - 33 * scale, 10 * scale, 60 * scale);

  // High Roof Sleeper Cab - Top Air Deflector
  const cabGrad = ctx.createLinearGradient(cx - 85 * scale, cy - 140 * scale, cx + 85 * scale, cy + 200 * scale);
  cabGrad.addColorStop(0.0, '#FFFFFF');
  cabGrad.addColorStop(0.5, '#F5F7FA');
  cabGrad.addColorStop(1.0, '#D4DCE6');

  ctx.fillStyle = cabGrad;
  ctx.beginPath();
  ctx.moveTo(cx - 72 * scale, cy - 132 * scale);
  ctx.bezierCurveTo(cx - 40 * scale, cy - 145 * scale, cx + 40 * scale, cy - 145 * scale, cx + 72 * scale, cy - 132 * scale);
  ctx.lineTo(cx + 78 * scale, cy - 65 * scale);
  ctx.lineTo(cx - 78 * scale, cy - 65 * scale);
  ctx.closePath();
  ctx.fill();

  // Upper Cab Outline
  ctx.strokeStyle = '#A8B4C2';
  ctx.lineWidth = 1.2 * scale;
  ctx.stroke();

  // Sunvisor with integrated auxiliary marker lights
  ctx.fillStyle = '#1E2530';
  rRect(cx - 76 * scale, cy - 70 * scale, 152 * scale, 16 * scale, 3 * scale, true, false);

  // Visor marker lights
  ctx.fillStyle = '#FDE68A';
  rRect(cx - 52 * scale, cy - 68 * scale, 14 * scale, 6 * scale, 2 * scale, true, false);
  rRect(cx + 38 * scale, cy - 68 * scale, 14 * scale, 6 * scale, 2 * scale, true, false);

  // Windshield (Black rubber trim surround)
  ctx.fillStyle = '#0F1622';
  rRect(cx - 74 * scale, cy - 54 * scale, 148 * scale, 58 * scale, 6 * scale, true, false);

  // Windshield Glass (Deep blue/sky reflection gradient)
  const glassGrad = ctx.createLinearGradient(cx, cy - 52 * scale, cx, cy + 2 * scale);
  glassGrad.addColorStop(0.0, '#1E2C3D');
  glassGrad.addColorStop(0.4, '#2A3F55');
  glassGrad.addColorStop(0.8, '#4E6B88');
  glassGrad.addColorStop(1.0, '#2D4359');
  ctx.fillStyle = glassGrad;
  rRect(cx - 71 * scale, cy - 51 * scale, 142 * scale, 52 * scale, 4 * scale, true, false);

  // Glass diagonal sunlight reflection streak
  ctx.save();
  ctx.fillStyle = 'rgba(255, 255, 255, 0.16)';
  ctx.beginPath();
  ctx.moveTo(cx - 45 * scale, cy - 51 * scale);
  ctx.lineTo(cx - 20 * scale, cy - 51 * scale);
  ctx.lineTo(cx - 60 * scale, cy + 1 * scale);
  ctx.lineTo(cx - 71 * scale, cy + 1 * scale);
  ctx.closePath();
  ctx.fill();
  ctx.restore();

  // Wipers
  ctx.fillStyle = '#111827';
  ctx.fillRect(cx - 42 * scale, cy - 4 * scale, 36 * scale, 3 * scale);
  ctx.fillRect(cx + 8 * scale, cy - 4 * scale, 36 * scale, 3 * scale);

  // Main Cab Mid-Section Body (White finish)
  ctx.fillStyle = cabGrad;
  rRect(cx - 86 * scale, cy + 4 * scale, 172 * scale, 115 * scale, 8 * scale, true, false);

  // Cab side air deflectors / corner aerodynamic fins
  ctx.fillStyle = '#D2DAE4';
  ctx.beginPath();
  ctx.moveTo(cx - 86 * scale, cy + 10 * scale);
  ctx.lineTo(cx - 94 * scale, cy + 30 * scale);
  ctx.lineTo(cx - 94 * scale, cy + 105 * scale);
  ctx.lineTo(cx - 86 * scale, cy + 115 * scale);
  ctx.closePath();
  ctx.fill();

  ctx.beginPath();
  ctx.moveTo(cx + 86 * scale, cy + 10 * scale);
  ctx.lineTo(cx + 94 * scale, cy + 30 * scale);
  ctx.lineTo(cx + 94 * scale, cy + 105 * scale);
  ctx.lineTo(cx + 86 * scale, cy + 115 * scale);
  ctx.closePath();
  ctx.fill();

  // Scania-Style Multi-Slat Front Grille (V-shaped signature)
  ctx.fillStyle = '#1A2433';
  ctx.beginPath();
  ctx.moveTo(cx - 64 * scale, cy + 10 * scale);
  ctx.lineTo(cx + 64 * scale, cy + 10 * scale);
  ctx.lineTo(cx + 54 * scale, cy + 110 * scale);
  ctx.lineTo(cx - 54 * scale, cy + 110 * scale);
  ctx.closePath();
  ctx.fill();

  // Chrome Grille Horizontal Louvers / Slats
  const slatGrad = ctx.createLinearGradient(cx - 55 * scale, 0, cx + 55 * scale, 0);
  slatGrad.addColorStop(0.0, '#94A3B8');
  slatGrad.addColorStop(0.5, '#F8FAFC');
  slatGrad.addColorStop(1.0, '#94A3B8');

  ctx.fillStyle = slatGrad;
  const slatY = [cy + 22 * scale, cy + 44 * scale, cy + 66 * scale, cy + 88 * scale];
  const slatW = [116 * scale, 110 * scale, 102 * scale, 94 * scale];
  for (let i = 0; i < slatY.length; i++) {
    rRect(cx - slatW[i] / 2, slatY[i], slatW[i], 12 * scale, 3 * scale, true, false);
    // Dark honeycomb vent groove inside slat
    ctx.fillStyle = '#0F172A';
    rRect(cx - (slatW[i] - 12 * scale) / 2, slatY[i] + 3 * scale, slatW[i] - 12 * scale, 6 * scale, 1.5 * scale, true, false);
    ctx.fillStyle = slatGrad;
  }

  // Central Scania Round Griffin / Truck Emblem
  ctx.fillStyle = '#1E3A8A';
  ctx.beginPath();
  ctx.arc(cx, cy + 44 * scale, 9 * scale, 0, Math.PI * 2);
  ctx.fill();
  ctx.strokeStyle = '#D4AF37';
  ctx.lineWidth = 2 * scale;
  ctx.stroke();

  // Front Bumper (Lower section)
  const bumperGrad = ctx.createLinearGradient(cx, cy + 114 * scale, cx, cy + 182 * scale);
  bumperGrad.addColorStop(0.0, '#FFFFFF');
  bumperGrad.addColorStop(0.5, '#E5EBF2');
  bumperGrad.addColorStop(1.0, '#CAD4DF');

  ctx.fillStyle = bumperGrad;
  ctx.beginPath();
  ctx.moveTo(cx - 86 * scale, cy + 118 * scale);
  ctx.lineTo(cx + 86 * scale, cy + 118 * scale);
  ctx.lineTo(cx + 82 * scale, cy + 175 * scale);
  ctx.lineTo(cx - 82 * scale, cy + 175 * scale);
  ctx.closePath();
  ctx.fill();

  // Lower Air Intake
  ctx.fillStyle = '#1A2433';
  rRect(cx - 44 * scale, cy + 128 * scale, 88 * scale, 30 * scale, 4 * scale, true, false);

  // License plate holder (68 Aksaray)
  ctx.fillStyle = '#FFFFFF';
  ctx.fillRect(cx - 26 * scale, cy + 162 * scale, 52 * scale, 11 * scale);
  ctx.strokeStyle = '#111827';
  ctx.lineWidth = 1.2 * scale;
  ctx.strokeRect(cx - 26 * scale, cy + 162 * scale, 52 * scale, 11 * scale);
  ctx.fillStyle = '#1E3A8A';
  ctx.fillRect(cx - 25 * scale, cy + 163 * scale, 8 * scale, 9 * scale);
  ctx.fillStyle = '#111827';
  ctx.font = `bold ${8 * scale}px AppSerifBold, sans-serif`;
  ctx.textAlign = 'center';
  ctx.fillText('68 TR', cx + 6 * scale, cy + 170.5 * scale);

  // Headlight Clusters
  function drawHeadlight(x, y, w, h, isLeft) {
    ctx.save();
    ctx.fillStyle = '#0F1722';
    rRect(x, y, w, h, 6 * scale, true, false);

    // Projector lens
    const lightGrad = ctx.createRadialGradient(x + w / 2, y + h / 2, 2 * scale, x + w / 2, y + h / 2, w / 2);
    lightGrad.addColorStop(0.0, '#FFFFFF');
    lightGrad.addColorStop(0.5, '#D8E8F8');
    lightGrad.addColorStop(1.0, '#6A92BA');
    ctx.fillStyle = lightGrad;
    ctx.beginPath();
    ctx.arc(isLeft ? x + 12 * scale : x + w - 12 * scale, y + 15 * scale, 9 * scale, 0, Math.PI * 2);
    ctx.fill();

    // LED DRL Boomerang Strip
    ctx.strokeStyle = '#E0F2FE';
    ctx.lineWidth = 2.5 * scale;
    ctx.beginPath();
    if (isLeft) {
      ctx.moveTo(x + 4 * scale, y + 5 * scale);
      ctx.lineTo(x + w - 4 * scale, y + 5 * scale);
      ctx.lineTo(x + w - 4 * scale, y + h - 5 * scale);
    } else {
      ctx.moveTo(x + w - 4 * scale, y + 5 * scale);
      ctx.lineTo(x + 4 * scale, y + 5 * scale);
      ctx.lineTo(x + 4 * scale, y + h - 5 * scale);
    }
    ctx.stroke();

    // Fog lamp
    ctx.fillStyle = '#FDE68A';
    ctx.beginPath();
    ctx.arc(isLeft ? x + w - 10 * scale : x + 10 * scale, y + h - 10 * scale, 6 * scale, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();
  }

  drawHeadlight(cx - 82 * scale, cy + 122 * scale, 28 * scale, 44 * scale, true);
  drawHeadlight(cx + 54 * scale, cy + 122 * scale, 28 * scale, 44 * scale, false);

  // Bottom entry steps
  ctx.fillStyle = '#334155';
  ctx.fillRect(cx - 78 * scale, cy + 176 * scale, 20 * scale, 6 * scale);
  ctx.fillRect(cx + 58 * scale, cy + 176 * scale, 20 * scale, 6 * scale);

  ctx.restore(); // truck

  ctx.restore(); // center clip

  // 6. INNER SHADOW RIM
  ctx.save();
  ctx.beginPath();
  ctx.arc(cx, cy, R_CENTER, 0, Math.PI * 2);
  ctx.strokeStyle = 'rgba(0, 0, 0, 0.42)';
  ctx.lineWidth = 8 * scale;
  ctx.stroke();
  ctx.restore();

  // 7. 3D GOLDEN CURVED TEXT ("AKSARAY" & "NAKLİYECİLER")
  function drawCurvedText(text, radius, startAngle, endAngle, isTop) {
    ctx.save();
    const fontSize = (isTop ? 68 : 56) * scale;
    ctx.font = `bold ${fontSize}px AppSerifBold, "DejaVu Serif", serif`;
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

      // Layer 1: Ambient Drop Shadow
      ctx.fillStyle = 'rgba(0, 0, 0, 0.65)';
      ctx.fillText(char, 2.5 * scale, 4.5 * scale);

      // Layer 2: Deep 3D Extrusion base
      ctx.fillStyle = '#825C16';
      ctx.fillText(char, 1.2 * scale, 2.2 * scale);

      // Layer 3: Champagne Gold Metallic Face Gradient
      const charGrad = ctx.createLinearGradient(0, -fontSize / 2, 0, fontSize / 2);
      charGrad.addColorStop(0.00, '#FFF7DB');
      charGrad.addColorStop(0.35, '#F8D882');
      charGrad.addColorStop(0.70, '#C99E44');
      charGrad.addColorStop(1.00, '#8E6219');

      ctx.fillStyle = charGrad;
      ctx.fillText(char, 0, 0);

      // Layer 4: Fine Specular Highlight stroke
      ctx.strokeStyle = 'rgba(255, 255, 240, 0.85)';
      ctx.lineWidth = 1.2 * scale;
      ctx.strokeText(char, 0, 0);

      ctx.restore();
    }
    ctx.restore();
  }

  // "AKSARAY" curved at the top
  const rTextTop = (R_NAVY_OUTER + R_INNER_GOLD) / 2 + 5 * scale;
  drawCurvedText('AKSARAY', rTextTop, -Math.PI * 0.32, Math.PI * 0.32, true);

  // "NAKLİYECİLER" curved at the bottom
  const rTextBottom = (R_NAVY_OUTER + R_INNER_GOLD) / 2 + 4 * scale;
  drawCurvedText('NAKLİYECİLER', rTextBottom, Math.PI * 0.69, -Math.PI * 0.69, false);

  ctx.restore(); // emblem
}

// ==========================================
// RENDER 1: HEADER BANNER (1920 x 1080, 16:9)
// ==========================================
const BW = 1920;
const BH = 1080;
const bannerCanvas = createCanvas(BW, BH);
const bCtx = bannerCanvas.getContext('2d');

bCtx.imageSmoothingEnabled = true;
bCtx.imageSmoothingQuality = 'high';

// Clean, modern light-grey studio UI backdrop
// Very soft radial lighting from center
const bgGrad = bCtx.createRadialGradient(BW / 2, BH / 2, 100, BW / 2, BH / 2, BW * 0.7);
bgGrad.addColorStop(0.0, '#F5F7FA');
bgGrad.addColorStop(0.5, '#ECEFF3');
bgGrad.addColorStop(1.0, '#DFE4EA');
bCtx.fillStyle = bgGrad;
bCtx.fillRect(0, 0, BW, BH);

// Draw centered 3D emblem with radius ~450px
drawEmblem(bCtx, BW / 2, BH / 2, 450);

const bannerBuffer = bannerCanvas.toBuffer('image/jpeg', { quality: 95 });
fs.writeFileSync('app/src/main/res/drawable/img_aksaray_trucks_banner.jpg', bannerBuffer);
console.log('Banner generated successfully:', bannerBuffer.length, 'bytes');

// ==========================================
// RENDER 2: APP ICON & LOGO (1024 x 1024, 1:1)
// ==========================================
const LW = 1024;
const LH = 1024;
const logoCanvas = createCanvas(LW, LH);
const lCtx = logoCanvas.getContext('2d');

lCtx.imageSmoothingEnabled = true;
lCtx.imageSmoothingQuality = 'high';
lCtx.clearRect(0, 0, LW, LH);

// Draw emblem centered in 1024x1024
drawEmblem(lCtx, LW / 2, LH / 2, 470);

const logoBuffer = logoCanvas.toBuffer('image/png');
fs.writeFileSync('app/src/main/res/drawable/ic_aksaray_logo.png', logoBuffer);
fs.writeFileSync('assets/images/ic_aksaray_logo.png', logoBuffer);
fs.writeFileSync('assets/images/logo.png', logoBuffer);
console.log('Logo generated successfully:', logoBuffer.length, 'bytes');
