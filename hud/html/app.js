/* =========================
   HUD – app.js (avec alertes)
   ========================= */

let hunger = 100;   // Faim (0–100) → gauche
let thirst = 100;   // Soif  (0–100) → droite
let health = 100;   // Vie   (0–100)
let money  = 0;
let zone   = "Inconnu";

// Seuils d'alerte
const HUNGER_WARN = 20;
const THIRST_WARN = 20;
const HEALTH_WARN = 40;
const HEALTH_CRIT = 20;

// Réception NUI
window.addEventListener("message", (event) => {
  const d = event.data || {};
  if (d.action === "updateHud") {
    if (typeof d.hunger === "number") hunger = clamp(d.hunger, 0, 100);
    if (typeof d.thirst === "number") thirst = clamp(d.thirst, 0, 100);
    if (typeof d.health === "number") health = clamp(d.health, 0, 100);
    if (typeof d.money  !== "undefined") money = d.money;
    if (typeof d.zone   === "string") zone = d.zone;
    needsRedraw = true;
  }
  
});

// ===== Canvas & DPI
const DPR = Math.max(1, window.devicePixelRatio || 1);
const gaugeCanvas = document.getElementById("gaugeCanvas");

function sizeCanvas(canvas){
  if (!canvas) return;
  const rect = canvas.getBoundingClientRect();
  const w = Math.max(1, Math.floor(rect.width  * DPR));
  const h = Math.max(1, Math.floor(rect.height * DPR));
  if (canvas.width !== w || canvas.height !== h) {
    canvas.width  = w;
    canvas.height = h;
    return true; // a changé → redraw
  }
  return false;
}

// ===== Dessin d’un demi-cercle coupé en deux
function drawSplitSemiCircle(canvasId, hungerPct, thirstPct, blinkLeft=false, blinkRight=false, blinkAlpha=1) {
  const canvas = document.getElementById(canvasId);
  if (!canvas) return;

  const ctx = canvas.getContext("2d");
  const W = canvas.width, H = canvas.height;
  ctx.clearRect(0, 0, W, H);

  const strokeCss = getCssVar("--stroke") || "9px";
  const stroke = parseFloat(strokeCss) * DPR;

  const r  = Math.min(W, H) / 2 - stroke;
  const cx = W / 2, cy = H;

  // Espace au sommet pour ne pas joindre les deux moitiés
  const gap = (10 * Math.PI) / 180; // ~10°

  // Angles limites
  const leftStart   = Math.PI + gap;          // extrémité gauche
  const leftEndMax  = 1.5 * Math.PI - gap;    // milieu - gap
  const rightStart  = 2 * Math.PI - gap;      // extrémité droite
  const rightEndMax = 1.5 * Math.PI + gap;    // milieu + gap

  // Piste (gauche)
  ctx.beginPath();
  ctx.arc(cx, cy, r, leftStart, leftEndMax);
  ctx.strokeStyle = "rgba(255,255,255,.18)";
  ctx.lineWidth = stroke;
  ctx.lineCap = "round";
  ctx.stroke();

  // Piste (droite)
  ctx.beginPath();
  ctx.arc(cx, cy, r, rightEndMax, rightStart);
  ctx.strokeStyle = "rgba(255,255,255,.18)";
  ctx.lineWidth = stroke;
  ctx.lineCap = "round";
  ctx.stroke();

  // FAIM (gauche → centre)
  const h = clamp(hungerPct || 0, 0, 100) / 100;
  const hungerEnd = leftStart + h * (leftEndMax - leftStart);
  const gradH = ctx.createLinearGradient(cx - r, cy, cx, cy - r);
  gradH.addColorStop(0, getCssVar("--clr-hunger") || "#ffa34d");
  gradH.addColorStop(1, "#ff7a1a");
  ctx.beginPath();
  ctx.arc(cx, cy, r, leftStart, hungerEnd);
  ctx.strokeStyle = gradH;
  ctx.lineWidth = stroke;
  ctx.lineCap = "round";
  ctx.shadowColor = "rgba(0,0,0,.35)";
  ctx.shadowBlur = 8 * DPR;
  ctx.globalAlpha = blinkLeft ? blinkAlpha : 1;
  ctx.stroke();

  // SOIF (droite → centre)
  const t = clamp(thirstPct || 0, 0, 100) / 100;
  const thirstEnd = rightStart - t * (rightStart - rightEndMax);
  const gradT = ctx.createLinearGradient(cx + r, cy, cx, cy - r);
  gradT.addColorStop(0, getCssVar("--clr-thirst") || "#4db3ff");
  gradT.addColorStop(1, "#3aa0ff");
  ctx.beginPath();
  ctx.arc(cx, cy, r, rightStart, thirstEnd, true);
  ctx.strokeStyle = gradT;
  ctx.lineWidth = stroke;
  ctx.lineCap = "round";
  ctx.shadowColor = "rgba(0,0,0,.35)";
  ctx.shadowBlur = 8 * DPR;
  ctx.globalAlpha = blinkRight ? blinkAlpha : 1;
  ctx.stroke();

  // reset
  ctx.globalAlpha = 1;
  ctx.shadowBlur = 0;
}

// ===== Maj HUD (couleurs, textes)
function updateHUD(){
  // clignotement faim/soif quand < 20
  const blinkLeft  = hunger < HUNGER_WARN;
  const blinkRight = thirst < THIRST_WARN;

  drawSplitSemiCircle(
    "gaugeCanvas",
    hunger,
    thirst,
    blinkLeft,
    blinkRight,
    currentBlinkAlpha // alpha animé par rAF
  );

  // Cœur dynamique
 const heart = document.getElementById("healthIcon");
if (heart) {
  if (health < HEALTH_WARN) {
    heart.classList.add("blink");   // clignote en dessous de 40%
  } else {
    heart.classList.remove("blink"); // sinon normal
  }
}

  // Textes
  const moneyEl = document.getElementById("money");
  const zoneEl  = document.getElementById("zone");
  if (moneyEl) moneyEl.textContent = `$${formatMoney(money)}`;
  if (zoneEl)  zoneEl.textContent  = zone || "Inconnu";
}

/* ========= Animation (clignotement) ========= */
// alpha animé entre ~0.35 et 1.0
let currentBlinkAlpha = 1;
let needsRedraw = true;

function computeBlinkAlpha(nowMs){
  // fréquence ~2 Hz
  const f = 2; // Hz
  const a = 0.5 * (1 + Math.sin((2 * Math.PI * f * nowMs) / 1000));
  // remap 0..1 -> 0.35..1.0
  return 0.35 + a * 0.65;
}

function loop(now){
  // si taille canvas change → redraw
  const resized = sizeCanvas(gaugeCanvas);

  // si une jauge est en alerte ou vie < 20 → animer
  const needBlink = (hunger < HUNGER_WARN) || (thirst < THIRST_WARN) || (health < HEALTH_CRIT);

  if (needBlink) {
    currentBlinkAlpha = computeBlinkAlpha(now);
    needsRedraw = true;
  } else {
    currentBlinkAlpha = 1;
  }

  if (resized || needsRedraw) {
    updateHUD();
    needsRedraw = false;
  }

  requestAnimationFrame(loop);
}

// ===== Utils
function clamp(v, min, max){ return Math.max(min, Math.min(max, v)); }
function getCssVar(name){ return getComputedStyle(document.documentElement).getPropertyValue(name).trim(); }
function formatMoney(n){
  const num = Number(n) || 0;
  return num.toLocaleString("en-US", { maximumFractionDigits: 0 });
}

/* ===== Init ===== */
window.addEventListener("load", () => {
  sizeCanvas(gaugeCanvas);
  needsRedraw = true;
  requestAnimationFrame(loop);
});

window.addEventListener("resize", () => {
  needsRedraw = true;
});
