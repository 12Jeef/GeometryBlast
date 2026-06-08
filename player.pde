// player operations including upgrades

final int DOWNGRADECOST = 500;

public class Upgrade {
  // description is unused i believe
  private String id, name, description;
  // cost and tier
  private int cost, tier;
  // wanted camera fov for a specific upgrade
  private float fov;
  // lines for animation
  private ArrayList<Line> lines;
  // array of next upgrade ids
  private ArrayList<String> next;
  
  public Upgrade(String id, String name, String description, int cost, int tier) {
    this.id = id;
    this.cost = 0;
    this.tier = 0;
    
    fov = 1;
    
    lines = new ArrayList<>();
    next = new ArrayList<>();
    
    setName(name);
    setDescription(description);
    setCost(cost);
    setTier(tier);
  }
  
  // get id
  public String getId() { return id; }
  
  // get/set name/description
  public String getName() { return name; }
  public void setName(String v) { name = v; }
  public String getDescription() { return description; }
  public void setDescription(String v) { description = v; }
  
  // get/set cost
  public int getCost() { return cost; }
  public void setCost(int v) { cost = Math.max(0, v); }
  
  // get/set tier
  public int getTier() { return tier; }
  public void setTier(int v) { tier = Math.max(0, v); }
  
  // get/set wanted camera fov
  public float getFov() { return fov; }
  public void setFov(float v) { fov = Math.max(0, v); }
  
  // get/set lines (unsecured setting - null allowed - because re-implementing all add/remove methods of arraylist is a little annoying)
  public ArrayList<Line> getLines() { return lines; }
  public void setLines(ArrayList<Line> v) { lines = v; }
  
  // get/set next ids (same deal with lines)
  public ArrayList<String> getNext() { return next; }
  public void setNext(ArrayList<String> v) { next = v; }
}
public class Line {
  // points
  private ArrayList<PVector> points;
  // animation controller
  private Animation animation;
  
  public Line() {
    points = new ArrayList<PVector>();
    animation = null;
  }
  
  // arraylist operations (this was a little annoying to implement)
  public int size() { return points.size(); }
  public PVector get(int i) { return points.get(i); }
  public PVector set(int i, PVector v) { return points.set(i, v); }
  public void add(int i, PVector v) { points.add(i, v); }
  public boolean add(PVector v) { return points.add(v); }
  public PVector remove(int i) { return points.remove(i); }
  public boolean remove(PVector v) { return points.remove(v); }
  
  // generate computed vector points by transforming them by the generated transform of the animation (if there is one)
  // the interpolate value (p), if equal to 1, means full animation should be applied. otherwise, 0 means no animation is applied
  public ArrayList<PVector> getComputed(float p) {
    PVector offset = new PVector();
    if (animation != null) offset.set(animation.getComputed(p));
    // new arraylist is needed
    ArrayList<PVector> points2 = new ArrayList<>();
    for (PVector point : points) points2.add(PVector.add(point, offset));
    return points2;
  }
  
  // get/set animation
  public Animation getAnimation() { return animation; }
  public void setAnimation(Animation v) { animation = v; }
}
public class Animation {
  // initial position (p0) and final position (p1)
  private PVector p0, p1;
  
  public Animation(PVector p0, PVector p1) {
    this.p0 = new PVector();
    this.p1 = new PVector();
    
    setP0(p0);
    setP1(p1);
  }
  
  // getters and setters for initial/final positions
  
  public PVector getP0() { return p0; }
  public void setP0(PVector v) { p0.set(v); }
  public void setP0(float x, float y) { p0.set(x, y); }
  public void setP0(float v) { setP0(v, v); }
  public float getP0X() { return p0.x; }
  public void setP0X(float v) { p0.x = v; }
  public float getP0Y() { return p0.y; }
  public void setP0Y(float v) { p0.y = v; }
  
  public PVector getP1() { return p1; }
  public void setP1(PVector v) { p1.set(v); }
  public void setP1(float x, float y) { p1.set(x, y); }
  public void setP1(float v) { setP1(v, v); }
  public float getP1X() { return p1.x; }
  public void setP1X(float v) { p1.x = v; }
  public float getP1Y() { return p1.y; }
  public void setP1Y(float v) { p1.y = v; }
  
  // interplate between initial and final positions depending on interpolate value p
  // if p = 1, then return final
  // if p = 0, then return initial
  public PVector getComputed(float p) { return new PVector(lerp(p0.x, p1.x, p), lerp(p0.y, p1.y, p)); }
}

// json object of upgrades
JSONObject JSONupgrades;
// actual object of upgrades
final HashMap<String, Upgrade> upgrades = new HashMap<>();

// load player data
void loadPlayer(JSONObject data) {
  // get upgrades
  JSONupgrades = data.getJSONObject("upgrades");
  // iterate through each id
  for (Object objectId : JSONupgrades.keys()) {
    
    String id = objectId.toString();
    JSONObject JSONupgrade = JSONupgrades.getJSONObject(id);
    // double check null
    if (JSONupgrade == null) continue;
    
    // create actual upgrade object (not json)
    Upgrade upgrade = new Upgrade(id, JSONupgrade.getString("name"), JSONupgrade.getString("description"), JSONupgrade.getInt("cost"), JSONupgrade.getInt("tier"));
    upgrades.put(id, upgrade);
    
    // check if custom fov should be set
    if (JSONupgrade.hasKey("fov")) upgrade.setFov(JSONupgrade.getFloat("fov"));
    
    // get lines and animations
    JSONArray JSONlines = JSONupgrade.getJSONArray("lines");
    JSONArray JSONanimates = JSONupgrade.getJSONArray("animates");
    // generate all lines
    for (int i = 0; i < JSONlines.size(); i++) {
      JSONArray JSONline = JSONlines.getJSONArray(i);
      // create line
      Line line = new Line();
      upgrade.getLines().add(line);
      // if there should be an animation attached, add that
      if (JSONanimates != null && i < JSONanimates.size()) {
        // in json, it looks like this: [ [ p0x, p0y ], [ p1x, p1y ] ]
        JSONArray JSONanimate = JSONanimates.getJSONArray(i);
        JSONArray JSONp0 = JSONanimate.getJSONArray(0);
        JSONArray JSONp1 = JSONanimate.getJSONArray(1);
        PVector p0 = new PVector(JSONp0.getFloat(0), JSONp0.getFloat(1));
        PVector p1 = new PVector(JSONp1.getFloat(0), JSONp1.getFloat(1));
        line.setAnimation(new Animation(p0, p1));
      }
      for (int j = 0; j < JSONline.size(); j++) {
        // in json, it looks like this: [ x, y ]
        JSONArray JSONpoint = JSONline.getJSONArray(j);
        // add that vector to the line
        line.add(new PVector(JSONpoint.getFloat(0), JSONpoint.getFloat(1)));
      }
    }
    
    // get next id list
    JSONArray JSONnext = JSONupgrade.getJSONArray("next");
    for (int i = 0; i < JSONnext.size(); i++) {
      String nextId = JSONnext.getString(i);
      upgrade.getNext().add(nextId);
    }
  }
}

HashMap<String, Integer> upgradeChildrens = new HashMap<>();
// calculate the number of children an upgrade has
int upgradeChildren(String id) {
  // use dfs to traverse
  // this does ignore potential circular upgrades... too lazy to fix it
  // store a cache because dfs traversal is slow when repeatedly called
  if (upgradeChildrens.containsKey(id)) return upgradeChildrens.get(id);
  Upgrade u = upgrades.get(id);
  if (u == null) return 0;
  int n = 1;
  for (String nextId : u.getNext())
    n += upgradeChildren(nextId);
  upgradeChildrens.put(id, n);
  return n;
}

HashMap<String, Integer> upgradeDepths = new HashMap<>();
// calculate the maximum upgrade depth from an upgrade (aka what is the most deeply nested child)
int upgradeDepth(String id) {
  // use dfs to traverse - has the same issues as upgradeChildren
  // store a cache because dfs traversal is slow when repeatedly called
  if (upgradeDepths.containsKey(id)) return upgradeDepths.get(id);
  Upgrade u = upgrades.get(id);
  if (u == null) return 0;
  int n = 1;
  for (String nextId : u.getNext())
    n = Math.max(n, upgradeDepth(nextId));
  upgradeDepths.put(id, n);
  return n;
}

// render an upgrade tree from a single upgrade id
void renderUpgradeTree(String id, float x, float y, float ri, float r, float d) { renderUpgradeTreePart(id, x, y, ri, ri+r, d, d+360, false); }
void renderUpgradeTreePart(String id, float x, float y, float r1, float r2, float d1, float d2, boolean drawInner) {
  Upgrade u = upgrades.get(id);
  // draw the inner loop if requested
  if (drawInner) {
    // calculate the averages
    float r = (r1+r2) / 2;
    float d = (d1+d2) / 2;
    float x2 = x + r*cos(d*PI/180);
    float y2 = y - r*sin(d*PI/180);
    float shift1 = ((UIPAD/4) / r1) * 180/PI;
    float shift2 = ((UIPAD/4) / r2) * 180/PI;
    // render the pie slice
    fill(PLAYERCOLOR, 64);
    noStroke();
    beginShape();
    for (float di = d1+shift1;; di += 5) {
      if (di > d2-shift1) di = d2-shift1;
      vertex(x + r1*cos(di*PI/180), y - r1*sin(di*PI/180));
      if (di >= d2-shift1) break;
    }
    for (float di = d2-shift1;; di -= 5) {
      if (di < d1+shift2) di = d1+shift2;
      vertex(x + r2*cos(di*PI/180), y - r2*sin(di*PI/180));
      if (di <= d1+shift2) break;
    }
    endShape();
    // render the player inn the middle of the pie slice
    renderPlayer(x2, y2, d, (r2-r1)/10, u);
  }
  if (u == null) return;
  // draw the next upgrades
  ArrayList<String> nexts = u.getNext();
  int nSum = upgradeChildren(id) - 1;
  int n = 0;
  for (String nextId : nexts) {
    int nPart = upgradeChildren(nextId);
    renderUpgradeTreePart(
      nextId,
      x, y,
      r2+UIPAD/2, r2+UIPAD/2+(r2-r1),
      d1 + (d2-d1)*n/nSum,
      d1 + (d2-d1)*(n+nPart)/nSum,
      true
    );
    n += nPart;
  }
}

public class Player extends Entity {
  // laser for some upgrades that use lasers
  private final Laser laser;
  
  // keep track of previous shot and the shot count (for cycling patterned shots like twin, triplet, or quad)
  private float previousShot;
  private int previousShotCount;
  
  // autofire enabling/disabling so users dont have to hold mouse all the time
  private boolean autofire;
  
  // upgrade reference
  private Upgrade upgrade;
  // keep track of upgrade path
  private ArrayList<String> upgradePath;
  
  // const player speed configuration
  private final float SPEED = 0.75f;
  
  public Player() {
    super(new PVector(0, 0), 15, 100, Team.PLAYER);
    setDamage(1);
    
    // initializations:
    
    laser = new Laser(this, 0, 0);
    
    previousShot = 0;
    previousShotCount = 0;
    
    autofire = false;
    
    upgrade = null;
    upgradePath = new ArrayList<>();
  }
  
  // get/set autofire
  public boolean getAutofire() { return autofire; }
  public void setAutofire(boolean v) { autofire = v; }
  
  // get if player should be shooting: aka autofire on or if mouse clicked
  public boolean getShooting() { return autofire || mouseControlValues[0]; }
  
  // update override
  @Override
  public boolean update() {
    // if parent class mandates removal, oblige
    if (super.update()) return true;
    
    // if 5th control value clicked, toggle autofire
    if (keyControlOnceValues[5]) setAutofire(!getAutofire());
    
    // if 8th control value pressed, gain score quickly, for feature exploring / testing / debugging
    if (keyControlValues[8]) addScore(100);
    
    // gets individual axis movement values
    // for example, if D is pressed then shift.x = 1
    // if D and A are pressed, then shift.x = 0 due to canceling
    PVector shift = new PVector(
      (keyControlValues[0] ? 1 : 0) - (keyControlValues[1] ? 1 : 0),
      (keyControlValues[2] ? 1 : 0) - (keyControlValues[3] ? 1 : 0)
    );
    // normalizes shift, because frankly, for example:
    // if you hold down D and W, you would accelerate with a vector of magnitude SPEED√2
    // when, in reality, it should be still SPEED
    shift.normalize();
    // multiplies by speed finally
    shift.mult(SPEED);
    // accelerate
    accel(shift);
    // rotate TOWARDS angle with specific interpolation factor, so that you actually
    // DONT instantaneously snap to an angle
    float wantedDir = toward(getPos(), camera.untranspose(mouseX, mouseY));
    rotate(angleRel(getDir(), wantedDir)*0.25f);
    
    // if we have an upgrade
    if (upgrade != null) {
      // get id to use for conditional fire animations n stuff
      String id = upgrade.getId();
      // only types that allow the laser to exist
      if (!(id.equals("beamer") || id.equals("reflector"))) remEntity(laser);
      float t = time();
      Bullet e;
      // big switch!!!
      switch (id) {
        case "basic":
        case "gunner":
        case "rifle":
        case "sprayer":
        case "centerfire":
        case "recoiler":
        case "streamliner":
        case "railgun":
        case "shrapnel":
        case "destroyer":
          // these upgrades all have the same pattern: a single shot
          // so, we can have a buncha ternerary operators to make it work
          float reloadScale =
            id.equals("basic") ? 1 :
            id.equals("gunner") ? 3 :
            id.equals("rifle") ? 1f/3 :
            id.equals("sprayer") ? 7.5f :
            id.equals("centerfire") ? 1f/5 :
            id.equals("recoiler") ? 7.5f :
            id.equals("streamliner") ? 7.5f :
            id.equals("railgun") ? 1f/5 :
            id.equals("shrapnel") ? 1f/5 :
            id.equals("destroyer") ? 1f/5 :
            0;
          float knockScale = reloadScale;
          float sizeScale =
            id.equals("sprayer") ? 3 :
            id.equals("centerfire") ? 1f/5 :
            id.equals("recoiler") ? 3 :
            id.equals("streamliner") ? 3 :
            id.equals("railgun") ? 1/7.5f :
            id.equals("shrapnel") ? 1/7.5f :
            id.equals("destroyer") ? -0.5f :
            reloadScale;
          float speedScale =
            id.equals("sprayer") ? 3 :
            id.equals("centerfire") ? 1f/3 :
            id.equals("recoiler") ? 3 :
            id.equals("streamliner") ? 1 :
            id.equals("railgun") ? 1f/3 :
            id.equals("shrapnel") ? 1f/3 :
            id.equals("destroyer") ? 2.5f :
            reloadScale;
          float damageScale =
            id.equals("gunner") ? 2 :
            id.equals("sprayer") ? 1.5f :
            id.equals("recoiler") ? 1 :
            id.equals("streamliner") ? 1 :
            id.equals("shrapnel") ? 3 :
            id.equals("destroyer") ? 15 :
            reloadScale;
          float sprayScale =
            id.equals("sprayer") ? 7.5f :
            id.equals("recoiler") ? 1.5f :
            id.equals("streamliner") ? 0.1f :
            id.equals("shrapnel") ? 0.1f :
            id.equals("destroyer") ? 0.1f :
            reloadScale;
          // all the firing code
          if (getShooting() && t-previousShot >= 0.1f/reloadScale) {
            // recoil
            knock(getDir()+180, 2.5f/knockScale);
            e = (Bullet) addEntity(new Bullet(this, 10/lerp(sizeScale, 1, 0.75f), 20/lerp(speedScale, 1, 0.5f), 1/damageScale) {
              // overriding on removal function for custom bullet types
              @Override
              public void onRem() {
                super.onRem();
                if (id.equals("railgun")) {
                  // railguns create bombs upon removal
                  float d = 360 * (float)Math.random();
                  for (int i = 0; i < 3; i++) {
                    Bomb b = (Bomb) addEntity(new Bomb(this, 10, 100, 0.5f, 3));
                    b.setVel(project(i/3f*360 + d, 5));
                  }
                  return;
                }
                if (id.equals("shrapnel")) {
                  // shrapnel creates bullets (shrapnel) upon removal
                  for (int i = 0; i < 6; i++) {
                    Bullet b = (Bullet) addEntity(new Bullet(this, 10, 20, 3));
                    b.getVel().rotate(lerp(-45, 45, i/6f) * PI/180);
                  }
                  return;
                }
                if (id.equals("destroyer")) {
                  // destroyer creates a big explosion (so basically bomb with fuse time = 0)
                  addEntity(new Bomb(this, 0, 150, 0, 5));
                  return;
                }
              }
            });
            // apply custom position
            e.setPos(project(getDir(), getRadius()*2).add(getPos()));
            e.getVel().rotate(lerp(-2.5f, 2.5f, (float)Math.random())*sprayScale * PI/180);
            if (id.equals("recoiler")) e.setBounce(1);
            previousShot = t;
            previousShotCount = 0;
          }
          break;
        case "twin":
          // twins have a shot count that cycles between 0 and 1 (so mod 2)
          previousShotCount %= 2;
          if (getShooting() && t-previousShot >= 0.05f) {
            knock(getDir()+180, 2.5f);
            e = (Bullet) addEntity(new Bullet(this, 7.5f, 10, 1.25f));
            // custom position is shifted left and right of turret center
            e.setPos(project(getDir(), getRadius()*2).add(project(getDir()+90, getRadius()*0.5f*((previousShotCount*2)-1))).add(getPos()));
            e.getVel().rotate(lerp(-2.5f, 2.5f, (float)Math.random()) * PI/180);
            previousShot = t;
            previousShotCount++;
          }
          break;
        case "beamer":
        case "reflector":
          // lasers are different - no reload
          // essentially, if shooting, create laser, otherwise, remove it
          if (getShooting()) {
            addEntity(laser);
            laser.setWidth(id.equals("reflector") ? 30 : 15);
            laser.setDamage(10);
            laser.setPos(project(getDir(), getRadius()*4).add(getPos()));
            laser.setDir(getDir());
            laser.setReflect(id.equals("reflector") ? 2 : 0);
            knock(getDir()+180, 0.5f);
            previousShot = t;
          } else remEntity(laser);
          break;
        case "triplet":
          // similar to twin, but with some modifications
          // instead of every bullet the same, one bigger bullet is created in the center once, and that bullet explodes
          previousShotCount %= 3;
          if (getShooting() && t-previousShot >= (previousShotCount == 0 ? 0.075f : 0.05f)) {
            knock(getDir()+180, 2.5f);
            e = (Bullet) addEntity(new Bullet(this, (previousShotCount > 0) ? 7.5f : 12.5f, 10, (previousShotCount > 0) ? 3 : 1.5f) {
              @Override
              public void onRem() {
                super.onRem();
                // this if-statement is a little janky; i dont like that bullet explosion depends on its size
                if (getRadius() < 10) return;
                // explode!!!
                addEntity(new Bomb(this, 0, 50, 0, 3));
              }
            });
            // self explanatory, see above
            e.setPos(project(getDir(), getRadius()*2).add(project(getDir()+90, getRadius()*0.5f*(previousShotCount == 0 ? 0 : ((previousShotCount-1)*2)-1))).add(getPos()));
            e.getVel().rotate(lerp(-2.5f, 2.5f, (float)Math.random()) * PI/180);
            previousShot = t;
            previousShotCount++;
          }
          break;
        case "quad":
          // quad is basically identical to twin but with more turrets
          previousShotCount %= 4;
          if (getShooting() && t-previousShot >= 0.0375f) {
            knock(getDir()+180, 1);
            e = (Bullet) addEntity(new Bullet(this, 7.5f, 10, 2));
            e.setPos(project(getDir(), getRadius()*2).add(project(getDir()+90, getRadius()*0.75f*lerp(-1, 1, previousShotCount/3f))).add(getPos()));
            e.getVel().rotate(lerp(-2.5f, 2.5f, (float)Math.random()) * PI/180);
            previousShot = t;
            previousShotCount++;
          }
          break;
      }
    }
    
    performCollision();
    
    return false;
  }
  
  // get reload animation value
  public float getReload() {
    float t = time();
    if (t-previousShot > 0.1f) return 1;
    return (t-previousShot) / 0.1f;
  }
  
  // get/set upgrade
  public Upgrade getUpgrade() { return upgrade; }
  public void setUpgrade(Upgrade v) { upgrade = v; }
  
  // some path operations that make it operate like a stack (that still has every element accessible)
  public int getUpgradePathSize() { return upgradePath.size(); }
  public String getUpgradePath(int i) { return upgradePath.get(i); }
  public String pushUpgradePath(String v) { upgradePath.add(v); return v; }
  public String popUpgradePath() { return upgradePath.remove(upgradePath.size()-1); }
  
  // implementation of abstract methods
  public void renderBG() {}
  public void renderMG() {
    float t = time();
    float anim = ((t-previousShot) > 0.25f) ? 0 : (1 - (t-previousShot)/0.25f);
    
    PVector pos = camera.transpose(getPos());
    float radius = camera.transpose(getRadius());
    
    // player rendering function call
    renderPlayer(pos.x, pos.y, getDir(), radius, getTeam(), upgrade, getFlashedColor(), anim);
    
    drawGlow();
  }
  public void renderFG() {}
  
  public void onAdd() {
    super.onAdd();
  }
  public void onRem() {
    super.onRem();
    remEntity(laser);
  }
  
  // gets camera goal position (lookahead) which is slightly in the direction of the player's turret
  public PVector getLookAt() { return new PVector(getLookAtX(), getLookAtY()); }
  public float getLookAtX() { return getX() + 30*cos(getDir() * PI/180); }
  public float getLookAtY() { return getY() + 30*sin(getDir() * PI/180); }
}

// render player function is separate for upgrade rendering
void renderPlayer(float x, float y, float dir, float radius, Team team, Upgrade upgrade, color c1, float anim) {
  // flash color
  color c2 = getFlashColor(c1, anim, getTeamDmgColor(team));
  
  // angle (radians)
  float angle = dir * PI/180;
  
  // basic circle
  fill(c1);
  noStroke();
  circle(x, y, 2*radius);
  
  // start drawing lines
  noFill();
  strokeWeight(radius/3);
  strokeCap(SQUARE);
  strokeJoin(MITER);
  
  if (upgrade != null) {
    // lines
    for (Line line : upgrade.getLines()) {
      stroke(line.getAnimation() == null ? c1 : c2);
      beginShape();
      for (PVector p : line.getComputed(anim)) {
        vertex(p
          .mult(radius)
          .rotate(-angle)
          .add(x, y)
        );
      }
      endShape();
    }
  }
}
// a crazy amount of macros
void renderPlayer(float x, float y, float dir, float radius, Team team, Upgrade upgrade, color c1) { renderPlayer(x, y, dir, radius, team, upgrade, c1, 0f); }
void renderPlayer(float x, float y, float dir, float radius, Upgrade upgrade, color c1, float anim) { renderPlayer(x, y, dir, radius, Team.PLAYER, upgrade, c1, anim); }
void renderPlayer(float x, float y, float dir, float radius, Upgrade upgrade, color c1) { renderPlayer(x, y, dir, radius, upgrade, c1, 0f); }
void renderPlayer(float x, float y, float dir, float radius, Team team, Upgrade upgrade, float anim) { renderPlayer(x, y, dir, radius, team, upgrade, getTeamColor(team), anim); }
void renderPlayer(float x, float y, float dir, float radius, Team team, Upgrade upgrade) { renderPlayer(x, y, dir, radius, team, upgrade, 0f); }
void renderPlayer(float x, float y, float dir, float radius, Upgrade upgrade, float anim) { renderPlayer(x, y, dir, radius, Team.PLAYER, upgrade, anim); }
void renderPlayer(float x, float y, float dir, float radius, Upgrade upgrade) { renderPlayer(x, y, dir, radius, upgrade, 0f); }
void renderPlayer(PVector pos, float dir, float radius, Team team, Upgrade upgrade, color c1, float anim) { renderPlayer(pos.x, pos.y, dir, radius, team, upgrade, c1, anim); }
void renderPlayer(PVector pos, float dir, float radius, Team team, Upgrade upgrade, color c1) { renderPlayer(pos.x, pos.y, dir, radius, team, upgrade, c1); }
void renderPlayer(PVector pos, float dir, float radius, Upgrade upgrade, color c1, float anim) { renderPlayer(pos.x, pos.y, dir, radius, upgrade, c1, anim); }
void renderPlayer(PVector pos, float dir, float radius, Upgrade upgrade, color c1) { renderPlayer(pos.x, pos.y, dir, radius, upgrade, c1); }
void renderPlayer(PVector pos, float dir, float radius, Team team, Upgrade upgrade, float anim) { renderPlayer(pos.x, pos.y, dir, radius, team, upgrade, anim); }
void renderPlayer(PVector pos, float dir, float radius, Team team, Upgrade upgrade) { renderPlayer(pos.x, pos.y, dir, radius, team, upgrade); }
void renderPlayer(PVector pos, float dir, float radius, Upgrade upgrade, float anim) { renderPlayer(pos.x, pos.y, dir, radius, upgrade, anim); }
void renderPlayer(PVector pos, float dir, float radius, Upgrade upgrade) { renderPlayer(pos.x, pos.y, dir, radius, upgrade); }
