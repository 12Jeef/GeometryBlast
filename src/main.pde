// processing sound (not used i believe)
import processing.sound.*;

// json data loaded from data.json file
JSONObject data;

// color statics
final color PLAYERCOLOR = color(0, 192, 255);
final color ENEMYCOLOR = color(255, 0, 64);
final color OTHERCOLOR = color(128, 0, 255);

final color BACKGROUND = color(0, 0, 32);
final color MIDGROUND = color(64, 80, 128);

// font static
PFont FONT;

// cache for glow generation
HashMap<Integer, HashMap<Integer, PGraphics>> cache = new HashMap<>();

// generate a glow with a specific radius and color
PGraphics generateGlow(float radiusFloat, color c) {
  int radius = (int)Math.ceil(radiusFloat);
  // if that radius and color exists, just use that pre-generated cache value
  if (cache.containsKey(radius)) {
    if (cache.get(radius).containsKey(c))
      return cache.get(radius).get(c);
  // radius doesn't exist, create a map for that radius
  } else cache.put(radius, new HashMap<Integer, PGraphics>());
  // create graphics
  PGraphics pg = createGraphics(radius*2+1, radius*2+1);
  // cache them
  cache.get(radius).put(c, pg);
  PVector pos = new PVector(0, 0), center = new PVector(radius, radius);
  pg.beginDraw();
  pg.loadPixels();
  // in a radial fashion, generate pixels with alphas using distance formula
  for (int x = 0; x < radius*2+1; x++) {
    for (int y = 0; y < radius*2+1; y++) {
      pos.set(x, y);
      float a = Math.max(0, 1 - pos.dist(center) / radius);
      pg.pixels[(int)x+(int)y*(radius*2+1)] = color(c, (int)(255*a));
    }
  }
  pg.updatePixels();
  pg.endDraw();
  return pg;
}
// render glow onto a graphic with a specific position and size
void glow(PGraphics pg, float x, float y, float radius) {
  if (x+radius < 0 || x-radius > pg.width) return;
  if (y+radius < 0 || y-radius > pg.height) return;
  pg.blendMode(LIGHTEST);
  PGraphics pg2 = generateGlow(radius, pg.fillColor);
  pg.image(pg2, (int)(x-radius), (int)(y-radius));
  pg.blendMode(BLEND);
}
// macros
void glow(PGraphics pg, PVector pos, float radius) { glow(pg, pos.x, pos.y, radius); }
void glow(float x, float y, float radius) { glow(g, x, y, radius); }
void glow(PVector pos, float radius) { glow(pos.x, pos.y, radius); }

// current application mode types
enum Mode {
  MENU,
  GAME,
  GAMEOVER
};

// team enum
enum Team {
  PLAYER,
  ENEMY,
  OTHER
};
// color getters depending on team
color getTeamColor(Team t) {
  if (t != null)
    switch (t) {
      case PLAYER:
        return PLAYERCOLOR;
      case ENEMY:
        return ENEMYCOLOR;
      case OTHER:
        return OTHERCOLOR;
    }
  return MIDGROUND;
}
// each team has a "damage" color that is used in flashes
color getTeamDmgColor(Team t) {
  if (t != null)
    switch (t) {
      case PLAYER:
        return ENEMYCOLOR;
      case ENEMY:
        return color(255, 0, 255);
      case OTHER:
        return ENEMYCOLOR;
    }
  return color(255, 0, 0);
}

// key control maps (character only)
char[][] keyControlCharMaps;
// key control maps (integer only, meaning special keys like up arrow, escape, etc)
int[][] keyControlIntMaps;
// actual key values
boolean[] keyControlValues;
// actual mouse values
boolean[] mouseControlValues;
// these values only store true for one frame (the very frame that key was pressed)
boolean[] keyControlOnceValues;
boolean[] mouseControlOnceValues;

// camera, border, and player references
Camera camera;
Border border;
// prev player is needed to maintain a reference to player even after its removed
Player player, prevPlayer;
// entity list, including add and removal queue
ArrayList<Entity> entities, addQueue, remQueue;
boolean hasEntity(Entity e) { return entities.contains(e); }
// adding an entity needs to be to the queue first, to prevent concurrent modification, but also
// because adding and removing an entity while all the other entities are updating can result in issues with entities getting updated twice or not at all
// so, a queue system is implemented:
// if you request an entity to be added, but it is requested to be removed, remove it from the removal queue
// if you request an entity to be added, but it is already requested, ignore
// if you request an entity to be added, but it is already added, ignore
Entity addEntity(Entity e) {
  if (e == null) return null;
  remQueue.remove(e);
  if (addQueue.contains(e)) return e;
  if (entities.contains(e)) return e;
  addQueue.add(e);
  return e;
}
// if you request an entity to be removed, but it is requested to be added, remove it from the add queue
// if you request an entity to be removed, but it is already requested, ignore
// if you request an entity to be removed, but it is already removed, ignore
Entity remEntity(Entity e) {
  if (e == null) return null;
  addQueue.remove(e);
  if (remQueue.contains(e)) return e;
  if (!entities.contains(e)) return null;
  remQueue.add(e);
  return e;
}

// fully spawns player (in the center of the map)
// sets upgrades n other stuff
void spawnPlayer() {
  remEntity(player);
  player = prevPlayer = new Player();
  player.setUpgrade(upgrades.get("basic"));
  player.pushUpgradePath("basic");
  addEntity(player);
}
// spawns an enemy at a specific position using weighted randomization
void spawnEnemy(PVector pos) {
  int spawn = (int)((6+5+4+1+2)*Math.random());
  // i dont like how this is a huge copy-pasted if-else chain but im not sure how else i can do this QUICKLY
  // i could use Class<...> but thats kinda annoying
  if (spawn < 6) {
    addEntity(new BasicEnemy(pos));
    return;
  } else spawn -= 6;
  if (spawn < 5) {
    addEntity(new DasherEnemy(pos));
    return;
  } else spawn -= 5;
  if (spawn < 4) {
    addEntity(new BlockEnemy(pos, 20, 10));
    return;
  } else spawn -= 4;
  if (spawn < 1) {
    addEntity(new LaserEnemy(pos));
    return;
  } else spawn -= 1;
  if (spawn < 2) {
    addEntity(new SpitterEnemy(pos));
    return;
  } else spawn -= 2;
}

// mode storage
Mode mode, nextMode;
// switching the mode this frame should change it next frame, instead of instantly upon function run
void setMode(Mode v) {
  if (v == null) return;
  if (mode == v) return;
  nextMode = v;
}

// screen scroll values (for animations between modes)
float menuScroll;
float gameScroll;
float gameOverScroll;

// MENU: the play button scroll
float playScroll;

// this is to store the previous values of the score and health bar when the player is removed
float prevScore, prevBar;

// GAME: name scrolls (so that name scrolls in from being empty)
float nameScroll;
// keep track of previous name so that, when name fades away, we still know what it previously was
// even if reading the actual value returns nothing
String prevName;

// this keeps track of the upgrades stemming from the current player's upgrade
HashMap<String, Upgrade> nextUpgrades;
// same thing but for different animation values
// x = the x value of the box of the upgrade
// y = the hover scroll (0 = not hover, 1 = hover)
// z = the existence scroll (0 = does not exist, 1 = does exist)
HashMap<String, PVector> nextUpgradesScroll;
// back button scrolling
float upgradeBackScroll;
float upgradeBackScroll2;

// GAMEOVER: back button scroll
float backScroll;

// GAME: score and bar animation values
float score;
int dscore;
float scoreChange;
float bar;
boolean autofire;
float autofireTime = -10e10;
float autofireScroll;
boolean paused;
float pauseScroll;
float treeScroll, treeDir, treeTime;

// static values

// background grid size
final float GRID = 50;

// global ui padding
final float UIPAD = 20;

// bar width, height, and taper value
final float BARW = 200;
final float BARH = 15;
final float BARTAPER = 10;

// ui map size
final float MAPSIZE = 150;

// upgrade configurations
final float UPGRADEW = 100, UPGRADEH = 125, UPGRADESLANT = 100;
final float UPGRADEBACKW = 150, UPGRADEBACKH = 25, UPGRADEBACKSLANT = 100;

// autofire popup configurations
final float AUTOFIREW = 200, AUTOFIREH = 30;

// enemy spawning timer
float t0;

// processing setup function
void setup() {
  // load data and call load player on it
  data = loadJSONObject("data.json");
  loadPlayer(data);
  
  // set screen size and some window properties
  size(1000, 600);
  surface.setTitle("Geometry Blast");
  surface.setResizable(true);
  
  // load font (which will stay constant)
  FONT = loadFont("monospace.vlw");
  textFont(FONT);
  
  // set key control maps
  keyControlCharMaps = new char[][]{
    {'d', 'D'},
    {'a', 'A'},
    {'w', 'W'},
    {'s', 'S'},
    {' '}, // space is unused but there were plans to use it for a "dash" ability
    {'e', 'E'},
    {'p', 'P'},
    {'u', 'U'},
    {'k', 'K'}
  };
  // and their corresponding potential integer control maps
  keyControlIntMaps = new int[][]{
    {RIGHT},
    {LEFT},
    {UP},
    {DOWN},
    {},
    {},
    {},
    {},
    {}
  };
  // initialize the values
  keyControlValues = new boolean[keyControlCharMaps.length];
  // mouse only has three potential buttons (left, middle, right)
  mouseControlValues = new boolean[3];
  keyControlOnceValues = new boolean[keyControlCharMaps.length];
  mouseControlOnceValues = new boolean[3];
  
  // initialize arraylists for entities
  entities = new ArrayList<>();
  addQueue = new ArrayList<>();
  remQueue = new ArrayList<>();
  
  // initialize some reference entities
  camera = new Camera();
  border = new Border();
  addEntity(camera);
  addEntity(border);
  // randomly generate walls
  for (int i = 0; i < 15; i++) {
    PVector pos = new PVector();
    do {
      pos.set(
        lerp(-border.getRadius(), border.getRadius(), (float)Math.random()),
        lerp(-border.getRadius(), border.getRadius(), (float)Math.random())
      );
      if (pos.dist(new PVector(0, 0)) < border.getRadius()) break;
    } while (true);
    addEntity(new Wall(pos, lerp(50, 150, (float)Math.random())));
  }
  
  // initialize some animation hashmaps
  nextUpgrades = new HashMap<>();
  nextUpgradesScroll = new HashMap<>();
  
  // set initial time
  t0 = time();
  
  // set mode
  setMode(Mode.MENU);
}

// processing update function
void draw() {
  // basic background initially
  background(BACKGROUND);
  
  // set camera scale beforehand
  camera.setScale(Math.min(width/1000f, height/600f));
  
  // switch mode first if necessary (also prevents the first-rendered frame from being messed up)
  if (mode != nextMode) {
    // this so far is empty but just in case i need to handle the condition of LEAVING a mode
    if (mode != null) {
      switch (mode) {
      }
    }
    mode = nextMode;
    // handling switching to a mode
    if (mode != null) {
      switch (mode) {
        case MENU:
          for (Entity e : entities)
            if (e.getTeam() == Team.ENEMY)
              remEntity(e);
          break;
        case GAME:
          for (Entity e : entities)
            if (e.getTeam() == Team.ENEMY)
              remEntity(e);
          spawnPlayer();
          break;
      }
    }
  }
  
  // only spawn enemies when the application is currently in a game, there is a player, the player has an upgrade (with a tier), and enough spawn time has passed
  if (mode == Mode.GAME && !paused) {
    
    if (player != null && player.getUpgrade() != null) {
      int tier = player.getUpgrade().getTier();
      float t = time();
      if (t-t0 > 1.5f/(tier == 3 ? 2f : tier == 2 ? 1.25f : tier == 1 ? 0.75f : 0.5f)) {
        t0 = t;
        PVector pos = new PVector();
        do {
          pos.set(
            lerp(-border.getRadius(), border.getRadius(), (float)Math.random()),
            lerp(-border.getRadius(), border.getRadius(), (float)Math.random())
          );
          if (pos.dist(border.getPos()) > border.getRadius()/2) continue;
          if (player != null && pos.dist(player.getPos()) < 250) continue;
          break;
        } while (true);
        spawnEnemy(pos);
      }
    }
    
  }
  
  // if there is a player, have the camera look at where the player wants it to look (lookat)
  if (player != null) {
    camera.setGoal(player.getLookAt());
    camera.setFovGoal((player.getUpgrade() == null) ? 1 : player.getUpgrade().getFov());
  }
  
  if (!paused) {
    // ok so add all the entities that need adding FIRST
    // so that they will be updated AT LEAST ONCE
    // this avoid any issue with potentially messed up values that the update method of each entity would resolve
    // that, if the update method isnt called, will influence the render methods
    for (int i = 0; i < addQueue.size(); i++) {
      entities.add(addQueue.get(i));
      addQueue.get(i).onAdd();
    }
    addQueue.clear();
    // update all the entities and queue to remove the ones that want to be removed
    for (int i = entities.size()-1; i >= 0; i--) {
      Entity e = entities.get(i);
      if (!e.update()) continue;
      remEntity(e);
    }
    // remove them now
    // note: at this moment, add queue might not be empty, but the entities there WILL have to sit until the next frame to be added
    // for reasons mentioned above
    for (int i = 0; i < remQueue.size(); i++) {
      entities.remove(remQueue.get(i));
      remQueue.get(i).onRem();
    }
    remQueue.clear();
  }
  
  // draws grid based off of camera
  PVector center = camera.untranspose(width/2, height/2);
  center.x = Math.round(center.x/GRID);
  center.y = Math.round(center.y/GRID);
  int w = (int)Math.ceil(camera.untranspose(width)/GRID)+2;
  int h = (int)Math.ceil(camera.untranspose(height)/GRID)+2;
  fill(MIDGROUND);
  noStroke();
  float size = camera.transpose(5);
  for (int x = -w/2; x <= w/2; x++) {
    for (int y = -h/2; y <= h/2; y++) {
      float rx = (x+center.x)*GRID;
      float ry = (y+center.y)*GRID;
      if (border.getPos().dist(new PVector(rx, ry)) > border.getRadius()) continue;
      PVector pos = camera.transpose(rx, ry);
      circle(pos, size);
    }
  }
  
  // render all the entities (if right mode)
  if (mode != Mode.MENU) {
    for (Entity e : entities) e.renderBG();
    for (Entity e : entities) e.renderMG();
    for (Entity e : entities) e.renderFG();
    //for (Entity e : entities) e.renderHB();
  }
  
  // update and draw the ui
  ui();
  
  // if the player doesnt exist anymore, then the player variable shouldnt hold the reference
  if (!hasEntity(player)) player = null;
  
  // reset the "once" values to false at the end of each frame so that they're only true for one frame
  for (int i = 0; i < keyControlOnceValues.length; i++)
    keyControlOnceValues[i] = false;
  for (int i = 0; i < mouseControlOnceValues.length; i++)
    mouseControlOnceValues[i] = false;
}

// ui update and render function
void ui() {
  // jus scale the screen down
  // i was going to do some fancy math to do it manually as it would allow me more control
  // but this works fine i guess
  pushMatrix();
  scale(camera.getScale());
  
  float t = time();
  
  // scroll menu to wanted value and snap if necessary
  float menuWanted = (mode == Mode.MENU) ? 1 : 0;
  menuScroll = lerp(menuScroll, menuWanted, 0.1f);
  if (Math.abs(menuScroll-menuWanted) < 0.01f) menuScroll = menuWanted;
  
  // scroll game to wanted value and snap if necessary
  float gameWanted = (mode == Mode.GAME) ? 1 : 0;
  gameScroll = lerp(gameScroll, gameWanted, 0.1f);
  if (Math.abs(gameScroll-gameWanted) < 0.01f) gameScroll = gameWanted;
  
  // scroll gameover to wanted value and snap if necessary
  float gameOverWanted = (mode == Mode.GAMEOVER) ? 1 : 0;
  gameOverScroll = lerp(gameOverScroll, gameOverWanted, 0.1f);
  if (Math.abs(gameOverScroll-gameOverWanted) < 0.01f) gameOverScroll = gameOverWanted;
  
  // camera fov control
  if (mode == Mode.MENU) {
    camera.setFovGoal(1.5f);
    camera.setGoal(camera.untranspose(mouseX, mouseY).div(10));
    paused = false;
  } else if (mode == Mode.GAME) {
    camera.setFovGoal(1);
    if (!hasEntity(player)) setMode(Mode.GAMEOVER);
    if (keyControlOnceValues[6]) paused = !paused;
  } else if (mode == Mode.GAMEOVER) {
    camera.setFovGoal(1.5f);
    paused = false;
  }
  
  // render widths and heights different from actual window widths and heights
  float W = camera.untransposeWeak(width), H = camera.untransposeWeak(height);
  float MX = camera.untransposeWeak(mouseX), MY = camera.untransposeWeak(mouseY);
  
  // jus defining these variables quickly so i dont hafta redefine them over and over again
  float x, y;
  
  // menu screen is OPEN aka not necessarily mode == Mode.MENU but that main menu should be shown
  if (menuScroll > 0) {
    
    // render title in the center (but slightly upwards)
    renderTitleMain(W/2, H/2-75-lerp(H/2, 0, menuScroll), 0.75f);
    // render subtitle slightly below
    fill(255);
    noStroke();
    textAlign(CENTER, TOP);
    textSize(lerp(0, 16, menuScroll));
    text("A Game by Jeef", W/2, H/2-25);
    // render rectangle button below center
    x = W/2;
    y = H/2+75+lerp(H/2, 0, menuScroll);
    float w = 300, h = 50, s = 10;
    boolean hover = Math.abs(x-MX) < w/2 && Math.abs(y-MY) < h/2;
    playScroll = lerp(playScroll, hover ? 1 : 0, 0.25f);
    noStroke();
    fill(color(MIDGROUND, (int)lerp(128, 255, playScroll)));
    beginShape();
    for (int i = 0; i < 4; i++) {
      int xi = (i < 2) ? -1 : 1;
      int yi = (i > 0 && i < 3) ? -1 : 1;
      vertex(x+xi*w/2, y+yi*h/2);
    }
    endShape();
    // draw triangle too
    fill(lerpColor(MIDGROUND, color(255), playScroll));
    triangle(x-s/2, y-s*sqrt(3)/2, x-s/2, y+s*sqrt(3)/2, x+s, y);
    if (hover && mouseControlOnceValues[0]) setMode(Mode.GAME);
    
  }
    
  // same deal with menu scroll, but for game
  if (gameScroll > 0) {
    
    // store previous score and keep interpolating to that
    if (prevPlayer != null) prevScore = prevPlayer.getScore();
    score = lerp(score, prevScore, 0.1f);
    if (Math.abs(score-prevScore) < 1) score = prevScore;
    int dscore2 = (int)Math.ceil(score);
    if (dscore != dscore2) {
      dscore = dscore2;
      // score flashing every 0.1s if changing
      if (t-scoreChange > 0.1f) scoreChange = t;
    }
    
    // store previous health bar value and keep interpolating to that
    if (prevPlayer != null) prevBar = prevPlayer.getHealth() / prevPlayer.getMaxHealth();
    bar = lerp(bar, prevBar, 0.25f);
    if (Math.abs(bar-prevBar) < 0.01f) bar = prevBar;
    
    // draw the bar background
    fill(PLAYERCOLOR, 128);
    noStroke();
    
    y = lerp(-UIPAD-BARH, 0, gameScroll);
    
    beginShape();
    vertex(UIPAD, UIPAD+y);
    vertex(UIPAD+BARW, UIPAD+y);
    vertex(UIPAD+BARW-BARTAPER, UIPAD+BARH+y);
    vertex(UIPAD, UIPAD+BARH+y);
    endShape();
    
    // draw the bar foreground with the actual value
    fill(getFlashColor(PLAYERCOLOR, (prevPlayer == null) ? 0 : prevPlayer.getFlash(), ENEMYCOLOR));
    
    beginShape();
    vertex(UIPAD, UIPAD+y);
    vertex(UIPAD+bar*BARW, UIPAD+y);
    if (bar*BARW < BARW-BARTAPER)
      vertex(UIPAD+bar*BARW, UIPAD+BARH+y);
    else {
      vertex(UIPAD+bar*BARW, UIPAD+((1-bar)*BARW/BARTAPER)*BARH+y);
      vertex(UIPAD+BARW-BARTAPER, UIPAD+BARH+y);
    }
    vertex(UIPAD, UIPAD+BARH+y);
    endShape();
    
    // draw the type of upgrade that you have
    fill(PLAYERCOLOR);
    
    y = lerp(-UIPAD-BARH-UIPAD/2-16, 0, gameScroll);
    
    String name = (prevPlayer == null) ? null : (prevPlayer.getUpgrade() == null) ? null : prevPlayer.getUpgrade().getName();
    if (name != null) prevName = name;
    float wantedName = name == null ? 0 : 1;
    nameScroll = lerp(nameScroll, wantedName, 0.25f);
    if (Math.abs(nameScroll-wantedName) < 0.01f) nameScroll = wantedName;
    
    if (nameScroll > 0) {
      textAlign(LEFT, TOP);
      textSize(16*nameScroll);
      if (prevName != null) text(prevName, UIPAD, UIPAD+BARH+UIPAD/2+y);
    }
    
    // draw your score
    float p = ((t-scoreChange) > 0.25f) ? 0 : (1 - (t-scoreChange)/0.25f);
    
    fill(lerpColor(PLAYERCOLOR, color(255), p));
    
    y = lerp(-UIPAD-20, 0, gameScroll);
    
    textAlign(RIGHT, TOP);
    textSize(lerp(16, 20, p));
    text(dscore, W-UIPAD, UIPAD+y);
    
    // draw the autofire popup
    boolean wantedAutofire = (player == null) ? false : player.getAutofire();
    if (autofire != wantedAutofire) {
      autofire = wantedAutofire;
      autofireTime = time();
    }
    autofireScroll = lerp(autofireScroll, (t-autofireTime < 2.5f) ? 1 : 0, 0.1f);
    
    y = lerp(-UIPAD*2-AUTOFIREH, 0, gameScroll*autofireScroll);
    
    fill(PLAYERCOLOR, 128);
    noStroke();
    rect(W/2-AUTOFIREW/2, UIPAD+y, AUTOFIREW, AUTOFIREH, Math.max(AUTOFIREW, AUTOFIREH));
    
    fill(255);
    textAlign(CENTER, CENTER);
    text("AUTOFIRE "+(wantedAutofire ? "ON" : "OFF"), W/2, UIPAD+y+AUTOFIREH/2);
    
    // draw the minimap
    y = lerp(UIPAD+MAPSIZE, 0, gameScroll);
    
    fill(BACKGROUND, 128);
    stroke(border.getColor());
    strokeWeight(2);
    circle(W-UIPAD-MAPSIZE/2, H-UIPAD-MAPSIZE/2+y, MAPSIZE);
    noStroke();
    for (Entity e : entities) {
      if (!e.isCollidable()) continue;
      if (e.getRadius() <= 0) continue;
      if (e instanceof Camera) continue;
      if (e instanceof Border) continue;
      if (e instanceof Particle) continue;
      fill(e.getColor());
      circle(
        lerp(W-UIPAD-MAPSIZE, W-UIPAD, (e.getX()/border.getRadius()+1)/2),
        lerp(H-UIPAD, H-UIPAD-MAPSIZE, (e.getY()/border.getRadius()+1)/2)+y,
        Math.max(4, e.getRadius()/border.getRadius()*MAPSIZE)
      );
    }
  
    // gets potential upgrade ids
    ArrayList<String> nextUpgradeIds = new ArrayList<>();
    if (player != null && player.getUpgrade() != null)
      for (String id : player.getUpgrade().getNext())
        if (upgrades.containsKey(id))
          if (player.getScore() >= upgrades.get(id).getCost())
            nextUpgradeIds.add(id);
    // adds all of the wanted ids if necessary
    for (String id : nextUpgradeIds) {
      if (nextUpgrades.containsKey(id)) continue;
      nextUpgrades.put(id, upgrades.get(id));
      nextUpgradesScroll.put(id, new PVector(-UPGRADEW, 0, 0));
    }
    // keep track of which ids to remove
    ArrayList<String> nextUpgradeRemovalIds = new ArrayList<>();
    int i = 0;
    for (String id : nextUpgrades.keySet()) {
      // checks if this id actually exists in the wanted list
      boolean exists = nextUpgradeIds.contains(id);
      Upgrade upgrade = nextUpgrades.get(id);
      PVector upgradeScroll = nextUpgradesScroll.get(id);
      float xi = upgradeScroll.x;
      float yi = H-UIPAD-UPGRADEH - UIPAD/2*upgradeScroll.y;
      boolean hover = Math.abs(MX-(xi+UPGRADEW/2)) < (UPGRADEW/2) && Math.abs(MY-(yi+UPGRADEH/2)) < (UPGRADEH/2);
      // lerp all the animation values accordingly
      upgradeScroll.x = lerp(upgradeScroll.x, lerp(-UPGRADEW, exists ? UIPAD+(UPGRADEW+UIPAD/2)*i : -UPGRADEW, gameScroll), 0.1f);
      upgradeScroll.y = lerp(upgradeScroll.y, hover ? 1 : 0, 0.1f);
      upgradeScroll.z = lerp(upgradeScroll.z, exists ? 1 : 0, 0.1f);
      // draw the upgrade box, text, and player icon in it
      fill(PLAYERCOLOR, lerp(64, 96, upgradeScroll.y));
      noStroke();
      clip(xi, yi, UPGRADEW, UPGRADEH);
      float slant = (UPGRADEW+UPGRADESLANT)*upgradeScroll.z;
      quad(
        xi-UPGRADESLANT, yi+UPGRADEH,
        xi-UPGRADESLANT, yi,
        xi-UPGRADESLANT+slant, yi,
        xi+slant, yi+UPGRADEH
      );
      noClip();
      renderPlayer(xi+UPGRADEW/2, yi+UPGRADEH/2, time()*30, Math.min(UPGRADEW, UPGRADEH)/10, upgrade);
      // render the upgrade name
      fill(lerpColor(PLAYERCOLOR, color(255), upgradeScroll.y));
      textAlign(LEFT, TOP);
      textSize(16);
      text(upgrade.getName(), xi+UIPAD/2, yi+UIPAD/2);
      // render the upgrade cost
      fill(g.fillColor, 128);
      textAlign(RIGHT, BOTTOM);
      textSize(16);
      text(upgrade.getCost(), xi+UPGRADEW-UIPAD/2, yi+UPGRADEH-UIPAD/2);
      // if this upgrade actually exists in the wanted list, check for mouse clicks
      if (exists) {
        i++;
        if (hover && mouseControlOnceValues[0]) {
          player.setUpgrade(upgrade);
          player.pushUpgradePath(id);
          player.addScore(-upgrade.getCost());
        }
      // otherwise, if we have sufficiently lerped out of the screen, then queue to remove
      } else {
        if (upgradeScroll.z < 0.01f) nextUpgradeRemovalIds.add(id);
      }
    }
    // actually remove the upgrades from the hashmaps
    for (String id : nextUpgradeRemovalIds) {
      nextUpgrades.remove(id);
      nextUpgradesScroll.remove(id);
    }
  
    // lerp the downgrade button
    float wantedUpgradeBack = (player == null) ? 0 : (player.getUpgradePathSize() <= 1) ? 0 : (player.getScore() >= DOWNGRADECOST) ? (i > 0) ? 2 : 1 : 0;
    upgradeBackScroll = lerp(upgradeBackScroll, wantedUpgradeBack, 0.1f);
    if (Math.abs(upgradeBackScroll-wantedUpgradeBack) < 0.01f) upgradeBackScroll = wantedUpgradeBack;
    
    // same deal with the menu scroll thing
    if (upgradeBackScroll > 0) {
      x = UIPAD;
      y = (upgradeBackScroll < 1) ? lerp(H, H-UIPAD-UPGRADEBACKH, upgradeBackScroll) : lerp(H-UIPAD-UPGRADEBACKH, H-UIPAD-UPGRADEH-UIPAD/2-UPGRADEBACKH, upgradeBackScroll-1);
      boolean hover = Math.abs(x+UPGRADEBACKW/2 - MX) < (UPGRADEBACKW/2) && Math.abs(y+UPGRADEBACKH/2 - MY) < (UPGRADEBACKH/2);
      upgradeBackScroll2 = lerp(upgradeBackScroll2, hover ? 1 : 0, 0.1f);
      y -= UIPAD/2 * upgradeBackScroll2;
      // draw the rectangle
      fill(PLAYERCOLOR, lerp(64, 96, upgradeBackScroll2));
      noStroke();
      clip(UIPAD, y, UPGRADEBACKW, UPGRADEBACKH);
      float slant = (UPGRADEBACKW+UPGRADEBACKSLANT)*min(upgradeBackScroll, 1);
      quad(
        x-UPGRADEBACKSLANT, y+UPGRADEBACKH,
        x-UPGRADEBACKSLANT, y,
        x-UPGRADEBACKSLANT+slant, y,
        x+slant, y+UPGRADEBACKH
      );
      noClip();
      fill(lerpColor(PLAYERCOLOR, color(255), upgradeBackScroll2));
      textAlign(CENTER, CENTER);
      textSize(16);
      // i would do some math to properly calculate the positions of the text, but since the font im using is monospace,
      // this works perfectly fine to make two-toned text
      text("Downgrade "+" ".repeat(Integer.toString(DOWNGRADECOST).length()), x+UPGRADEBACKW/2, y+UPGRADEBACKH/2);
      fill(g.fillColor, 128);
      text("          "+DOWNGRADECOST, x+UPGRADEBACKW/2, y+UPGRADEBACKH/2);
      // click detection
      if (hover && mouseControlOnceValues[0]) {
        if (wantedUpgradeBack > 0) {
          player.popUpgradePath();
          String id = player.popUpgradePath();
          player.setUpgrade(upgrades.get(id));
          player.pushUpgradePath(id);
          player.addScore(-DOWNGRADECOST);
        }
      }
    }
    
    // render the tree using the custom function
    float treeWanted = (prevPlayer != null && keyControlValues[7]) ? 1 : 0;
    treeScroll = lerp(treeScroll, treeWanted, 0.25f);
    if (Math.abs(treeScroll-treeWanted) < 0.01f) treeScroll = treeWanted;
    
    if (treeScroll > 0) {
      treeDir += (time()-treeTime) * lerp(360, 15, treeScroll);
      treeTime = time();
      renderUpgradeTree("basic", W/2, H/2, -25*treeScroll, 75*treeScroll, treeDir);
    }
    
    // render the basic pause menu
    float pauseWanted = paused ? 1 : 0;
    pauseScroll = lerp(pauseScroll, pauseWanted, 0.25f);
    if (Math.abs(pauseScroll-pauseWanted) < 0.01f) pauseScroll = pauseWanted;
    
    if (pauseScroll > 0) {
      fill(BACKGROUND, 128*pauseScroll);
      rect(0, 0, W, H);
      
      fill(255);
      textSize(50*pauseScroll);
      textAlign(CENTER, BOTTOM);
      text("PAUSED", W/2, H/2-UIPAD/2);
      fill(PLAYERCOLOR);
      textSize(20*pauseScroll);
      textAlign(CENTER, TOP);
      text("Click [P] to unpause", W/2, H/2+UIPAD/2);
    }
    
  }
  
  // same deal with menu scroll
  if (gameOverScroll > 0) {
    
    // draw overlay
    fill(BACKGROUND, (int)lerp(0, 128, gameOverScroll));
    noStroke();
    rect(0, 0, W, H);
    
    // draw the title (GAME OVER) slighty above
    renderTitleOver(W/2, H/2-125-lerp(H/2, 0, gameOverScroll), 0.75f);
    // draw the score
    fill((prevPlayer == null) ? PLAYERCOLOR : prevPlayer.getColor());
    noStroke();
    textAlign(CENTER, TOP);
    textSize(16*gameOverScroll);
    text((int)Math.ceil(prevScore*gameOverScroll), W/2, H/2-75);
    // draw the player below that
    renderPlayer(W/2, H/2, time()*30, 10*gameOverScroll, (prevPlayer == null) ? Team.PLAYER : prevPlayer.getTeam(), (prevPlayer == null) ? null : prevPlayer.getUpgrade());
    // draw the upgrade that the player was on
    fill((prevPlayer == null) ? PLAYERCOLOR : prevPlayer.getColor());
    noStroke();
    textAlign(CENTER, TOP);
    textSize(16*gameOverScroll);
    text((prevPlayer == null) ? "" : (prevPlayer.getUpgrade() == null) ? "" : prevPlayer.getUpgrade().getName(), W/2, H/2+50);
    // draw the back button
    x = W/2;
    y = H/2+125+lerp(H/2, 0, gameOverScroll);
    float w = 300, h = 50, s = 10;
    boolean hover = Math.abs(x-MX) < w/2 && Math.abs(y-MY) < h/2;
    backScroll = lerp(backScroll, hover ? 1 : 0, 0.25f);
    noStroke();
    fill(color(MIDGROUND, (int)lerp(128, 255, backScroll)));
    rect(x-w/2, y-h/2, w, h);
    fill(lerpColor(MIDGROUND, color(255), backScroll));
    triangle(x+s/2, y-s*sqrt(3)/2, x+s/2, y+s*sqrt(3)/2, x-s, y);
    if (hover && mouseControlOnceValues[0]) setMode(Mode.MENU);
  }
  
  // reset the matrix
  popMatrix();
}

// this is how i store the title pictures!
final String[] titleMain = {
//           1    1    2    2    3    3    4    4    5    5    6   6
// 0    5    0    5    0    5    0    5    0    5    0    5    0   4
  "####.###}.####.##v##.###}{###}###].]..[...@@@].@...[@@].[@@}{@@@}",
  "#....#....#..#.#.#.#.#.....#..#..#.#..#...@..@.@...@..@.@.....@..",
  "#.{#.###..#..#.#.#.#.###...#..###<.{###...@@@<.@...@@@@.{@@]..@..",
  "#..#.#....#..#.#...#.#.....#..#..#....#...@..@.@...@..@....@..@..",
  "####.###].####.#...#.###]..#..#..#.[##}...@@@}.@@@.@..@.[@@}..@.."
};
// these glows mean where the glows should be positioned, in terms of {x, y} on the grid above
final float[][] titleMainGlows = {
  {2, 2}, {6, 2}, {11, 2}, {17, 1}, {22, 2}, {27, 1}, {31, 2}, {37, 2},
  {43, 2}, {47, 3}, {52, 2}, {57, 2}, {62, 1}
};
// and these are the individual color mappings
final color[] titleMainColors = {
  ENEMYCOLOR, ENEMYCOLOR, ENEMYCOLOR, ENEMYCOLOR, ENEMYCOLOR, ENEMYCOLOR, ENEMYCOLOR, ENEMYCOLOR,
  PLAYERCOLOR, PLAYERCOLOR, PLAYERCOLOR, PLAYERCOLOR, PLAYERCOLOR
};
final String[] titleOver = {
//           1    1    2    2    3    3    44
// 0    5    0    5    0    5    0    5    01
  "####.[##].##v##.###}...####.#..#.###}.###]",
  "#....#..#.#.#.#.#......#..#.#..#.#....#..#",
  "#.{#.####.#.#.#.###....#..#.#..#.###..###<",
  "#..#.#..#.#...#.#......#..#.{][}.#....#..#",
  "####.#..#.#...#.###]...####..{}..###].#..#"
};
final float[][] titleOverGlows = {
  {2, 2}, {6, 2}, {11, 1}, {17, 2},
  {24, 2}, {29, 3}, {34, 2}, {39, 2}
};
final color[] titleOverColors = {
  ENEMYCOLOR, ENEMYCOLOR, ENEMYCOLOR, ENEMYCOLOR,
  ENEMYCOLOR, ENEMYCOLOR, ENEMYCOLOR, ENEMYCOLOR
};
// graphic caches
PGraphics titleMainGraphic = null;
PGraphics titleMainGraphicGlow = null;
PGraphics titleOverGraphic = null;
PGraphics titleOverGraphicGlow = null;
// pixel static values
final float pw = 10, ph = 10;
// given the grid, generate the graphic (without glows)
PGraphics generateTitleArrayedGraphic(String[] grid) {
  float w = grid[0].length(), h = grid.length;
  PGraphics pg = createGraphics((int)(w*pw), (int)(h*ph));
  pg.beginDraw();
  pg.noStroke();
  for (int pxi = 0; pxi < w; pxi++) {
    for (int pyi = 0; pyi < h; pyi++) {
      float px = pxi * pw;
      float py = pyi * ph;
      char c = grid[pyi].charAt(pxi);
      switch (c) {
        case '.':
          continue;
        case '@':
          pg.fill(PLAYERCOLOR);
          break;
        case '#':
          pg.fill(ENEMYCOLOR);
          break;
        case '!':
          pg.fill(MIDGROUND);
          break;
      }
      switch (c) {
        case '[':
          pg.triangle(px, py+ph, px+pw, py, px+pw, py+ph);
          break;
        case ']':
          pg.triangle(px+pw, py+ph, px, py, px, py+ph);
          break;
        case '{':
          pg.triangle(px, py, px+pw, py+ph, px+pw, py);
          break;
        case '}':
          pg.triangle(px+pw, py, px, py+ph, px, py);
          break;
        case '<':
          pg.triangle(px+pw/2, py, px+pw, py, px+pw/2, py+ph/2);
          pg.triangle(px+pw/2, py+ph, px+pw, py+ph, px+pw/2, py+ph/2);
          pg.rect(px, py, pw/2, ph);
          break;
        case '>':
          pg.triangle(px+pw/2, py, px, py, px+pw/2, py+ph/2);
          pg.triangle(px+pw/2, py+ph, px, py+ph, px+pw/2, py+ph/2);
          pg.rect(px+pw/2, py, pw/2, ph);
          break;
        case '^':
          pg.triangle(px, py+ph/2, px, py+ph, px+pw/2, py+ph/2);
          pg.triangle(px+pw, py+ph/2, px+pw, py+ph, px+pw/2, py+ph/2);
          pg.rect(px, py, pw, ph/2);
          break;
        case 'v':
          pg.triangle(px, py+ph/2, px, py, px+pw/2, py+ph/2);
          pg.triangle(px+pw, py+ph/2, px+pw, py, px+pw/2, py+ph/2);
          pg.rect(px, py+ph/2, pw, ph/2);
          break;
        default:
          pg.rect(px, py, pw, ph);
          break;
      }
    }
  }
  pg.endDraw();
  return pg;
}
// given the arrays (and the glows and colors) generate JUST the glow layer (since glows need to be rendered with a different blend mode)
PGraphics generateTitleArrayedGraphicGlow(String[] grid, float[][] glows, color[] colors) {
  float w = grid[0].length(), h = grid.length;
  float pad = 10;
  PGraphics pg = createGraphics((int)((w+2*pad)*pw), (int)((h+2*pad)*ph));
  pg.beginDraw();
  for (int i = 0; i < Math.min(glows.length, colors.length); i++) {
    float[] pos = glows[i];
    float x = pos[0], y = pos[1], r = (pos.length > 2) ? pos[2] : 10;
    x += pad; y += pad;
    x *= pw; y *= ph;
    r *= Math.max(pw, ph);
    color c = colors[i];
    PGraphics pgGlow = generateGlow(r, color(c, 96));
    pg.image(pgGlow, (int)(x-r), (int)(y-r));
  }
  pg.endDraw();
  return pg;
}
// individual generation functions for the different types
// but utilizing the cache
PGraphics generateTitleMainGraphic() {
  if (titleMainGraphic == null) titleMainGraphic = generateTitleArrayedGraphic(titleMain);
  return titleMainGraphic;
}
PGraphics generateTitleMainGraphicGlow() {
  if (titleMainGraphicGlow == null) titleMainGraphicGlow = generateTitleArrayedGraphicGlow(titleMain, titleMainGlows, titleMainColors);
  return titleMainGraphicGlow;
}
PGraphics generateTitleOverGraphic() {
  if (titleOverGraphic == null) titleOverGraphic = generateTitleArrayedGraphic(titleOver);
  return titleOverGraphic;
}
PGraphics generateTitleOverGraphicGlow() {
  if (titleOverGraphicGlow == null) titleOverGraphicGlow = generateTitleArrayedGraphicGlow(titleOver, titleOverGlows, titleOverColors);
  return titleOverGraphicGlow;
}
// actual render functions that will blit them onto the screen (with proper blend mode)
void renderTitleMain(float x, float y, float scale) {
  PGraphics pg1 = generateTitleMainGraphic();
  PGraphics pg2 = generateTitleMainGraphicGlow();
  image(pg1, (int)(x-pg1.width*scale/2), (int)(y-pg1.height*scale/2), (int)(pg1.width*scale), (int)(pg1.height*scale));
  blendMode(LIGHTEST);
  image(pg2, (int)(x-pg2.width*scale/2), (int)(y-pg2.height*scale/2), (int)(pg2.width*scale), (int)(pg2.height*scale));
  blendMode(BLEND);
}
void renderTitleMain(PVector pos, float scale) { renderTitleMain(pos.x, pos.y, scale); }
void renderTitleMain(float x, float y) { renderTitleMain(x, y, 1); }
void renderTitleMain(PVector pos) { renderTitleMain(pos.x, pos.y); }
void renderTitleOver(float x, float y, float scale) {
  PGraphics pg1 = generateTitleOverGraphic();
  PGraphics pg2 = generateTitleOverGraphicGlow();
  image(pg1, (int)(x-pg1.width*scale/2), (int)(y-pg1.height*scale/2), (int)(pg1.width*scale), (int)(pg1.height*scale));
  blendMode(LIGHTEST);
  image(pg2, (int)(x-pg2.width*scale/2), (int)(y-pg2.height*scale/2), (int)(pg2.width*scale), (int)(pg2.height*scale));
  blendMode(BLEND);
}
void renderTitleOver(PVector pos, float scale) { renderTitleOver(pos.x, pos.y, scale); }
void renderTitleOver(float x, float y) { renderTitleOver(x, y, 1); }
void renderTitleOver(PVector pos) { renderTitleOver(pos.x, pos.y); }

// key press detection
void keyPressed() {
  // iterate through each control value
  for (int i = 0; i < keyControlValues.length; i++) {
    // if its coded, check if it matches any of the integer mappings
    if (key == CODED) {
      for (int keyControl : keyControlIntMaps[i]) {
        if (keyCode != keyControl) continue;
        keyControlValues[i] = keyControlOnceValues[i] = true;
        break;
      }
      continue;
    }
    // otherwise, use normal characters
    for (char keyControl : keyControlCharMaps[i]) {
      if (key != keyControl) continue;
      keyControlValues[i] = keyControlOnceValues[i] = true;
      break;
    }
  }
}

// same thing as keypressed but does not trigger the "once" because its released and not pressed
void keyReleased() {
  for (int i = 0; i < keyControlValues.length; i++) {
    if (key == CODED) {
      for (int keyControl : keyControlIntMaps[i]) {
        if (keyCode != keyControl) continue;
        keyControlValues[i] = false;
        break;
      }
      continue;
    }
    for (char keyControl : keyControlCharMaps[i]) {
      if (key != keyControl) continue;
      keyControlValues[i] = false;
      break;
    }
  }
}

// these two are a little simpler
// simply using if statements to check
void mousePressed() {
  if (mouseButton == LEFT) mouseControlValues[0] = mouseControlOnceValues[0] = true;
  if (mouseButton == CENTER) mouseControlValues[1] = mouseControlOnceValues[1] = true;
  if (mouseButton == RIGHT) mouseControlValues[2] = mouseControlOnceValues[2] = true;
}

void mouseReleased() {
  if (mouseButton == LEFT) mouseControlValues[0] = false;
  if (mouseButton == CENTER) mouseControlValues[1] = false;
  if (mouseButton == RIGHT) mouseControlValues[2] = false;
}
