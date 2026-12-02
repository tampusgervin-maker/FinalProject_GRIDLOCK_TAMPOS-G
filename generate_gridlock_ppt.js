const pptxgen = require("pptxgenjs");
const path = require("path");

const pptx = new pptxgen();
pptx.layout = "LAYOUT_WIDE";
pptx.author = "Copilot";
pptx.subject = "Gridlock - Sokoban puzzle game";
pptx.title = "Gridlock";
pptx.company = "Gridlock";
pptx.lang = "en-US";
pptx.theme = {
  headFontFace: "Aptos Display",
  bodyFontFace: "Aptos",
  lang: "en-US",
};

const OUT = path.join(process.cwd(), "Gridlock_Game_Presentation.pptx");
const ASSETS = path.join(process.cwd(), "assets");
const WAREHOUSE = path.join(ASSETS, "warehousebackground.jpg");
const TITLE = path.join(ASSETS, "ui images", "gridlock_title.png");
const CRATE = path.join(ASSETS, "crate.png");
const TARGET = path.join(ASSETS, "target.png");
const PLAYER = path.join(ASSETS, "player.png");

const C = {
  dark: "08140F",
  panel: "10271B",
  panel2: "173426",
  cream: "F3EAD0",
  muted: "A9C2B4",
  orange: "E88028",
  gold: "FFB52E",
  green: "70B66B",
  blue: "5AF0FF",
  red: "FF6A5A",
};

function addBg(slide, image = null) {
  slide.background = { color: C.dark };
  if (image) {
    slide.addImage({ path: image, x: 0, y: 0, w: 13.333, h: 7.5, transparency: 48 });
  }
  slide.addShape(pptx.ShapeType.rect, {
    x: 0, y: 0, w: 13.333, h: 7.5,
    fill: { color: C.dark, transparency: 18 }, line: { transparency: 100 },
  });
}

function addHeader(slide, title, kicker) {
  if (kicker) {
    slide.addText(kicker.toUpperCase(), {
      x: 0.65, y: 0.32, w: 3.8, h: 0.22,
      fontFace: "Aptos", fontSize: 10, bold: true, color: C.orange,
      charSpacing: 1.8, margin: 0,
    });
  }
  slide.addText(title, {
    x: 0.65, y: 0.58, w: 11.9, h: 0.52,
    fontFace: "Aptos Display", fontSize: 28, bold: true, color: C.cream, margin: 0,
  });
  slide.addShape(pptx.ShapeType.line, {
    x: 0.65, y: 1.18, w: 12.0, h: 0,
    line: { color: C.orange, width: 2, transparency: 25 },
  });
}

function addFooter(slide, num) {
  slide.addText(`GRIDLOCK  |  ${String(num).padStart(2, "0")}`, {
    x: 10.65, y: 7.08, w: 2.05, h: 0.18,
    fontSize: 8, bold: true, color: C.muted, align: "right", margin: 0,
  });
}

function card(slide, x, y, w, h, title, body, accent = C.orange, icon = null) {
  slide.addShape(pptx.ShapeType.roundRect, {
    x, y, w, h, rectRadius: 0.12,
    fill: { color: C.panel, transparency: 3 },
    line: { color: accent, transparency: 55, width: 1.2 },
  });
  if (icon) {
    slide.addImage({ path: icon, x: x + 0.18, y: y + 0.18, w: 0.58, h: 0.58 });
  }
  slide.addText(title, {
    x: x + (icon ? 0.86 : 0.25), y: y + 0.18, w: w - (icon ? 1.05 : 0.48), h: 0.34,
    fontSize: 16, bold: true, color: accent, margin: 0,
  });
  slide.addText(body, {
    x: x + 0.25, y: y + 0.68, w: w - 0.5, h: h - 0.86,
    fontSize: 12.5, color: C.cream, breakLine: false, margin: 0,
    valign: "top", paraSpaceAfterPt: 5,
  });
}

// 1 - Title
{
  const s = pptx.addSlide();
  addBg(s, WAREHOUSE);
  s.addImage({ path: TITLE, x: 0.75, y: 1.05, w: 5.7, h: 1.15 });
  s.addText("A puzzle journey through ten unforgiving dimensions", {
    x: 0.82, y: 2.45, w: 7.2, h: 0.65,
    fontSize: 24, bold: true, color: C.cream, margin: 0,
  });
  s.addShape(pptx.ShapeType.roundRect, {
    x: 0.82, y: 3.35, w: 4.65, h: 1.12,
    fill: { color: C.panel, transparency: 8 },
    line: { color: C.orange, width: 2 },
  });
  s.addText("100 levels  •  225 floors\n10 worlds  •  300 stars", {
    x: 1.12, y: 3.58, w: 4.05, h: 0.58,
    fontSize: 18, bold: true, color: C.gold, align: "center", margin: 0,
  });
  s.addText("Press-and-present overview", {
    x: 0.82, y: 6.65, w: 3.6, h: 0.25,
    fontSize: 11, color: C.muted, margin: 0,
  });
  addFooter(s, 1);
}

// 2 - Story
{
  const s = pptx.addSlide();
  addBg(s);
  addHeader(s, "The premise: restore the warehouse path", "Story");

  s.addShape(pptx.ShapeType.roundRect, {
    x: 0.65, y: 1.55, w: 7.25, h: 4.85,
    fill: { color: "0D1F17", transparency: 5 },
    line: { color: C.orange, transparency: 60 },
  });
  s.addImage({ path: WAREHOUSE, x: 0.92, y: 1.82, w: 6.7, h: 3.75 });
  s.addText("You are the last warehouse keeper.", {
    x: 0.92, y: 5.78, w: 6.7, h: 0.38,
    fontSize: 19, bold: true, color: C.gold, margin: 0,
  });

  card(s, 8.25, 1.55, 4.42, 1.42, "Mission",
    "Carry every lost crate through impossible chambers and place each one on its matching target.", C.orange);
  card(s, 8.25, 3.15, 4.42, 1.42, "Journey",
    "Begin in an ancient dungeon, then advance through ruins, trials, lava, darkness, and reality-breaking dimensions.", C.green);
  card(s, 8.25, 4.75, 4.42, 1.42, "Final challenge",
    "The Ultimate Dimension combines every learned mechanic and adds a chaser.", C.red);
  addFooter(s, 2);
}

// 3 - Core gameplay
{
  const s = pptx.addSlide();
  addBg(s);
  addHeader(s, "The rule is simple: push, never pull", "How it works");

  s.addShape(pptx.ShapeType.roundRect, {
    x: 0.65, y: 1.48, w: 5.2, h: 4.95,
    fill: { color: C.panel, transparency: 2 },
    line: { color: C.orange, transparency: 65 },
  });

  s.addImage({ path: PLAYER, x: 1.15, y: 3.32, w: 0.92, h: 0.92 });
  s.addShape(pptx.ShapeType.line, { x: 2.18, y: 3.76, w: 0.62, h: 0, line: { color: C.gold, width: 5, endArrowType: "triangle" } });
  s.addImage({ path: CRATE, x: 2.95, y: 3.32, w: 0.92, h: 0.92 });
  s.addShape(pptx.ShapeType.line, { x: 4.0, y: 3.76, w: 0.62, h: 0, line: { color: C.gold, width: 5, endArrowType: "triangle" } });
  s.addImage({ path: TARGET, x: 4.72, y: 3.32, w: 0.92, h: 0.92 });
  s.addText("PLAYER", { x: 1.05, y: 4.38, w: 1.12, h: 0.25, fontSize: 10, bold: true, color: C.muted, align: "center", margin: 0 });
  s.addText("CRATE", { x: 2.85, y: 4.38, w: 1.12, h: 0.25, fontSize: 10, bold: true, color: C.muted, align: "center", margin: 0 });
  s.addText("TARGET", { x: 4.62, y: 4.38, w: 1.12, h: 0.25, fontSize: 10, bold: true, color: C.muted, align: "center", margin: 0 });
  s.addText("Line up behind a crate, push it once, and fill every target.", {
    x: 1.05, y: 5.22, w: 4.4, h: 0.62,
    fontSize: 17, bold: true, color: C.cream, align: "center", margin: 0,
  });

  card(s, 6.25, 1.48, 3.08, 1.18, "Move", "Arrow keys or WASD", C.blue);
  card(s, 9.58, 1.48, 3.08, 1.18, "Undo", "Z — always free", C.green);
  card(s, 6.25, 2.92, 3.08, 1.18, "Restart", "R — starts again", C.orange);
  card(s, 9.58, 2.92, 3.08, 1.18, "Hint", "Costs 2 coins", C.gold);
  card(s, 6.25, 4.36, 6.41, 2.07, "Master the push",
    "Crates cannot be pulled. Corners and walls are permanent mistakes, so route planning matters. Undo and restart keep failure fast, forgiving, and useful for learning.", C.red);
  addFooter(s, 3);
}

// 4 - Mechanics
{
  const s = pptx.addSlide();
  addBg(s);
  addHeader(s, "Every world teaches a new rule", "Puzzle mechanics");

  const mechanics = [
    ["Crumbled floors", "Step away and the tile collapses."],
    ["One-way doors", "Both players and crates follow the arrow."],
    ["Color matching", "Each crate belongs to one matching target."],
    ["Move limits", "Every step and push consumes the counter."],
  ];
  mechanics.forEach((m, i) => {
    const x = 0.65 + (i % 2) * 6.18;
    const y = 1.48 + Math.floor(i / 2) * 2.18;
    card(s, x, y, 5.82, 1.72, m[0], m[1], [C.green, C.gold, C.blue, C.red][i]);
  });

  s.addShape(pptx.ShapeType.roundRect, {
    x: 0.65, y: 5.88, w: 12.0, h: 0.72,
    fill: { color: C.panel2, transparency: 8 },
    line: { color: C.orange, transparency: 35 },
  });
  s.addText("Later: lava  •  darkness  •  twin heroes  •  portals  •  inverted controls  •  the chaser",
    { x: 0.95, y: 6.09, w: 11.4, h: 0.26, fontSize: 15, bold: true, color: C.cream, align: "center", margin: 0 });
  addFooter(s, 4);
}

// 5 - Progression
{
  const s = pptx.addSlide();
  addBg(s);
  addHeader(s, "Difficulty rises from 1 crate to 5 floors", "Progression");

  card(s, 0.65, 1.48, 3.72, 1.55, "10 worlds",
    "Ancient Dungeon through the Ultimate Dimension.", C.orange);
  card(s, 4.82, 1.48, 3.72, 1.55, "100 levels",
    "Ten handcrafted levels in each world.", C.gold);
  card(s, 8.99, 1.48, 3.67, 1.55, "225 floors",
    "Multi-floor levels begin at Level 30.", C.green);

  s.addText("MULTI-FLOOR JOURNEY", {
    x: 0.65, y: 3.42, w: 3.2, h: 0.28, fontSize: 13, bold: true, color: C.orange, margin: 0,
  });

  for (let i = 0; i < 5; i++) {
    const x = 0.65 + i * 2.46;
    s.addShape(pptx.ShapeType.roundRect, {
      x, y: 3.88, w: 1.95, h: 1.22,
      fill: { color: i === 4 ? "3A3520" : C.panel, transparency: 3 },
      line: { color: i === 4 ? C.gold : C.muted, transparency: 45 },
    });
    s.addText(`FLOOR ${i + 1}`, { x: x + 0.15, y: 4.08, w: 1.65, h: 0.28, fontSize: 12, bold: true, color: i === 4 ? C.gold : C.cream, align: "center", margin: 0 });
    s.addText(i === 4 ? "Final ★" : "Solve + stairs", { x: x + 0.15, y: 4.49, w: 1.65, h: 0.25, fontSize: 11, color: C.muted, align: "center", margin: 0 });
  }
  s.addText("Clear a floor to reveal its stairs. Progress saves after every floor, and stars use combined moves and time.", {
    x: 0.65, y: 5.58, w: 12.0, h: 0.7,
    fontSize: 16, bold: true, color: C.cream, align: "center", margin: 0,
  });
  addFooter(s, 5);
}

// 6 - Theme worlds
{
  const s = pptx.addSlide();
  addBg(s);
  addHeader(s, "One game, ten visual and mechanical identities", "World themes");

  const worlds = [
    ["1", "Ancient Dungeon", C.orange],
    ["2", "Crushing Ruins", C.green],
    ["3", "Sealed Passage", C.gold],
    ["4", "Color Kingdom", "FF78C8"],
    ["5", "Limitless Trial", C.blue],
    ["6", "Lava Fortress", "FF6E1E"],
    ["7", "Dark Dimension", "AA78FF"],
    ["8", "Twin Chambers", C.gold],
    ["9", "Portal Dimension", C.blue],
    ["10", "Ultimate Dimension", C.gold],
  ];
  worlds.forEach((w, i) => {
    const row = Math.floor(i / 2);
    const col = i % 2;
    const x = 0.65 + col * 6.18;
    const y = 1.48 + row * 0.98;
    s.addShape(pptx.ShapeType.roundRect, {
      x, y, w: 5.82, h: 0.72,
      fill: { color: C.panel, transparency: 3 },
      line: { color: w[2], transparency: 55 },
    });
    s.addShape(pptx.ShapeType.ellipse, {
      x: x + 0.14, y: y + 0.13, w: 0.46, h: 0.46,
      fill: { color: w[2], transparency: 12 },
      line: { transparency: 100 },
    });
    s.addText(w[0], { x: x + 0.14, y: y + 0.22, w: 0.46, h: 0.16, fontSize: 10, bold: true, color: C.dark, align: "center", margin: 0 });
    s.addText(w[1], { x: x + 0.75, y: y + 0.17, w: 4.7, h: 0.32, fontSize: 14, bold: true, color: C.cream, margin: 0 });
  });
  addFooter(s, 6);
}

// 7 - Scoring and rewards
{
  const s = pptx.addSlide();
  addBg(s);
  addHeader(s, "Clear efficiently. Replay. Perfect the world.", "Stars & rewards");

  card(s, 0.65, 1.48, 3.72, 2.1, "Three-star rating",
    "Meet both the move standard and the time standard. Earn 1, 2, or 3 stars. The best result is saved.", C.gold);
  card(s, 4.82, 1.48, 3.72, 2.1, "World unlocking",
    "Inside a world, clearing one level unlocks the next. Earn 3 stars on every level to open the next world.", C.orange);
  card(s, 8.99, 1.48, 3.67, 2.1, "Coins & hints",
    "Earn 5 coins for a first-time clear. Spend 2 coins to reveal the next move of a verified shortest solution.", C.green);

  s.addShape(pptx.ShapeType.roundRect, {
    x: 0.65, y: 4.05, w: 12.0, h: 1.75,
    fill: { color: C.panel, transparency: 2 },
    line: { color: C.orange, transparency: 60 },
  });
  s.addText("PLAYER TOOLS", { x: 1.05, y: 4.38, w: 2.0, h: 0.25, fontSize: 12, bold: true, color: C.orange, margin: 0 });
  s.addText("Free undo  •  Free restart  •  Saved best times  •  Saved best moves  •  Progress and floors resume later",
    { x: 1.05, y: 4.82, w: 11.2, h: 0.58, fontSize: 17, bold: true, color: C.cream, align: "center", margin: 0 });
  addFooter(s, 7);
}

// 8 - Closing
{
  const s = pptx.addSlide();
  addBg(s, WAREHOUSE);
  s.addShape(pptx.ShapeType.roundRect, {
    x: 1.05, y: 1.25, w: 11.23, h: 4.95,
    fill: { color: C.dark, transparency: 12 },
    line: { color: C.orange, width: 2, transparency: 25 },
  });
  s.addText("GRIDLOCK", {
    x: 1.55, y: 1.75, w: 10.23, h: 0.75,
    fontSize: 42, bold: true, color: C.gold, align: "center", margin: 0,
  });
  s.addText("Classic Sokoban logic.\nA complete journey of escalating mechanics.",
    { x: 1.55, y: 2.75, w: 10.23, h: 1.15, fontSize: 26, bold: true, color: C.cream, align: "center", margin: 0 });
  s.addShape(pptx.ShapeType.roundRect, {
    x: 3.55, y: 4.35, w: 6.23, h: 0.82,
    fill: { color: C.orange, transparency: 5 },
    line: { transparency: 100 },
  });
  s.addText("Plan the route. Push the crates. Unlock every world.",
    { x: 3.75, y: 4.62, w: 5.83, h: 0.28, fontSize: 17, bold: true, color: C.dark, align: "center", margin: 0 });
  s.addText("Thank you", { x: 1.55, y: 5.72, w: 10.23, h: 0.3, fontSize: 16, color: C.cream, align: "center", margin: 0 });
  addFooter(s, 8);
}

async function main() {
  await pptx.writeFile({ fileName: OUT });
  console.log(`Created ${OUT}`);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
