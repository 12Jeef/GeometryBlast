// entity class! everything in the game inherits from this!

abstract public class Entity {
  // self explanatory values for an entity
  private final PVector pos, vel;
  private float dir;
  private float radius;
  private boolean collidable;
  private boolean inverted;
  private float maxHealth, health;
  private float damage;
  private Team team;
  private int score;
  private float friction;
  
  private float flashTime;
  private boolean flashGain;
  
  public Entity(PVector pos, PVector vel, float dir, float radius, float health, Team team) {
    this.pos = new PVector();
    this.vel = new PVector();
    this.dir = 0;
    this.radius = 0;
    this.collidable = true;
    this.inverted = false;
    this.maxHealth = 0;
    this.health = 0;
    this.damage = 0;
    this.team = null;
    this.score = 0;
    this.friction = 0.8f;
    
    flashTime = 0;
    flashGain = true;
    
    getPos().set(pos);
    getVel().set(vel);
    setDir(dir);
    setRadius(radius);
    setMaxHealth(health);
    setHealth(health);
    setTeam(team);
  }
  public Entity(PVector pos, float dir, float radius, float health, Team team) { this(pos, new PVector(0, 0), dir, radius, health, team); }
  public Entity(PVector pos, float radius, float health, Team team) { this(pos, 0, radius, health, team); }
  
  // get/set position
  public PVector getPos() { return pos; }
  public void setPos(PVector v) { pos.set(v); }
  public void setPos(float x, float y) { pos.set(x, y); }
  public void setPos(float v) { setPos(v, v); }
  public float getX() { return pos.x; }
  public void setX(float v) { pos.x = v; }
  public float getY() { return pos.y; }
  public void setY(float v) { pos.y = v; }
  
  // moving (aka adding some value to the position vector)
  public void move(PVector v) { pos.add(v); }
  public void move(float x, float y) { pos.add(x, y); }
  public void move(float v) { move(v); }
  // pushing (aka moving but with projection)
  public void push(float dir, float mag) { move(project(dir, mag)); }
  public void push(float dir) { push(dir, 10); }
  
  // get/set velocity
  public PVector getVel() { return vel; }
  public void setVel(PVector v) { vel.set(v); }
  public void setVel(float x, float y) { vel.set(x, y); }
  public void setVel(float v) { setVel(v, v); }
  public float getVelX() { return vel.x; }
  public void setVelX(float v) { vel.x = v; }
  public float getVelY() { return vel.y; }
  public void setVelY(float v) { vel.y = v; }
  
  // accelerating (aka adding some value to the velocity vector)
  public void accel(PVector v) { vel.add(v); }
  public void accel(float x, float y) { vel.add(x, y); }
  public void accel(float v) { accel(v, v); }
  // knocking (aka accelerating but with projection)
  public void knock(float dir, float mag) { accel(project(dir, mag)); }
  public void knock(float dir) { knock(dir, 10); }
  
  // get/set direction
  public float getDir() { return dir; }
  public void setDir(float v) { dir = ((v%360)+360)%360; }
  // rotating (aka adding some value to the direction)
  public void rotate(float v) { setDir(getDir()+v); }
  
  // get/set radius, collidable, and inverted
  public float getRadius() { return radius; }
  public void setRadius(float v) { radius = Math.max(0, v); }
  public boolean isCollidable() { return collidable; }
  public void setCollidable(boolean v) { collidable = v; }
  public boolean isInverted() { return inverted; }
  public void setInverted(boolean v) { inverted = v; }
  
  // get/set health (actual and max)
  public float getMaxHealth() { return maxHealth; }
  // setting max health triggers the clamping of the actual health value
  public void setMaxHealth(float v) { maxHealth = Math.max(0, v); setHealth(health); }
  public float getHealth() { return health; }
  public void setHealth(float v) {
    v = Math.min(maxHealth, Math.max(0, v));
    if (health == v) return;
    flash(v > health);
    health = v;
  }
  
  // apply a specific damage value
  public void damage(float v) { setHealth(health-v); }
  // apply damage and knockback from a point
  public void damage(PVector from, float kb, float v) {
    damage(v);
    knock(toward(from, pos), kb / (radius/15));
  }
  // apply damage and knockback from an entity
  public void damage(Entity from, float kb, float v) {
    damage(from.pos, kb * ((inverted ? -1 : 1) * (from.inverted ? -1 : 1)), v);
  }
  // apply damage from a point with knockback = 10px
  public void damage(PVector from, float v) { damage(from, 10, v); }
  // apply damage from an entity with knockback = 10px
  public void damage(Entity from, float v) {
    damage(from.pos, 10 * ((inverted ? -1 : 1) * (from.inverted ? -1 : 1)), v);
  }
  
  // each entity has its own "body" damage aka damage dealt upon ramming
  public float getDamage() { return damage; }
  public void setDamage(float v) { damage = Math.max(0, v); }
  
  // each entity has a specified team
  public Team getTeam() { return team; }
  public void setTeam(Team v) { team = v; }
  // colors depend on team
  public color getColor() { return getTeamColor(team); }
  public color getDmgColor() { return getTeamDmgColor(team); }
  public color getFlashedColor() { return getFlashColor(getColor(), getFlash(), getDmgColor()); }
  
  // a way to quickly draw a glow around the entity of their color
  public void drawGlow() {
    fill(color(getColor(), 64));
    glow(camera.transpose(pos), camera.transpose(radius*4));
  }
  
  // start a flash (gain means whether or not entity gained health)
  public void flash(boolean gain) {
    flashTime = time();
    flashGain = gain;
  }
  // if the previous flash was not because the entity gained health, then flash is negative
  public float getFlash() {
    float t = time();
    if (t-flashTime > 0.25f) return 0;
    return (1 - (t-flashTime)/0.25f) * (flashGain ? 1 : -1);
  }
  
  // each entity has its own score value
  public int getScore() { return score; }
  public void setScore(int v) { score = Math.max(0, v); }
  public void addScore(int v) { setScore(getScore() + v); }
  
  // each entity has a friction coefficient that is multiplied to the entity's velocity every frame
  public float getFriction() { return friction; }
  public void setFriction(float v) { friction = Math.min(1, Math.max(0, v)); }
  
  // checks if an entity collides with another
  public boolean collides(Entity e) {
    if (radius <= 0 || e.radius <= 0) return false;
    if (!collidable || !e.collidable) return false;
    if (inverted && e.inverted) return true;
    float x1 = pos.x, x2 = e.pos.x;
    float y1 = pos.y, y2 = e.pos.y;
    float r1 = radius, r2 = e.radius;
    float dx = Math.abs(x1 - x2);
    if (dx > r1+r2) return inverted || e.inverted;
    float dy = Math.abs(y1 - y2);
    if (dy > r1+r2) return inverted || e.inverted;
    float d = dx*dx + dy*dy;
    float r = r1*(e.inverted?-1:1) + r2*(inverted?-1:1);
    r *= r;
    return (inverted || e.inverted) ? (d > r) : (d <= r);
  }
  // checks if an entity collides with a point
  public boolean collides(PVector p) {
    if (radius <= 0) return false;
    if (!collidable) return false;
    float x1 = pos.x, x2 = p.x;
    float y1 = pos.y, y2 = p.y;
    float r = radius;
    float dx = Math.abs(x1 - x2);
    if (dx > r) return inverted;
    float dy = Math.abs(y1 - y2);
    if (dy > r) return inverted;
    float d = dx*dx + dy*dy;
    r *= r;
    return inverted ? (d > r) : (d <= r);
  }
  // generates a normal vector to "push" an entity out of another
  public PVector getNormal(Entity e) {
    if (radius <= 0 || e.radius <= 0) return new PVector(0, 0);
    if (!collidable || !e.collidable) return new PVector(0, 0);
    if (inverted && e.inverted) return new PVector(0, 0);
    float angle = toward(pos, e.pos);
    if (inverted || e.inverted) angle += 180;
    angle -= 180;
    float dist = pos.dist(e.pos);
    dist -= radius*(e.inverted?-1:1) + e.radius*(inverted?-1:1);
    return project(angle, dist).mult((inverted || e.inverted) ? -1 : 1);
  }
  // generates a normal vector to "push" a point out of this entity
  public PVector getNormal(PVector p) {
    if (radius <= 0) return new PVector(0, 0);
    if (!collidable) return new PVector(0, 0);
    float angle = toward(pos, p);
    if (inverted) angle += 180;
    angle -= 180;
    float dist = pos.dist(p);
    dist -= radius;
    return project(angle, dist).mult(inverted ? -1 : 1);
  }
  // gets first collided entity
  public Entity getCollided() {
    if (radius <= 0) return null;
    for (Entity e : entities) {
      if (e == this) continue;
      if (e.radius <= 0) continue;
      if (!collides(e)) continue;
      return e;
    }
    return null;
  }
  // performs the collision on the first collided entity
  public Entity performCollision() {
    Entity e = getCollided();
    if (e != null) performCollision(e);
    return e;
  }
  // performs collision directly on an entity
  // note: you might notice that im using accel instead of push
  // accel only changes the velocity, not the position, so after this function call, the entity will still be "inside" the colliding entity
  // however, this makes the game feel slightly more smooth, as everything is essentially "soft"
  // using push instead of accel will cause the entire game to feel snappy, as with push, you are INSTANTLY pushed out of ANYTHING you collide with,
  // instead of being kindly ushered out, yknow. jus game feel stuff
  public Entity performCollision(Entity e) {
    PVector normal = getNormal(e);
    normal.mult(-0.1);
    accel(normal);
    return e;
  }
  
  // update function! most classes override this
  public boolean update() {
    move(vel);
    vel.x *= friction;
    vel.y *= friction;
    return health <= 0;
  }
  
  // abstract render methods
  public abstract void renderBG();
  public abstract void renderMG();
  public abstract void renderFG();
  
  // hitbox rendering (for debugging only)
  public void renderHB() {
    PVector p1 = camera.transpose(pos);
    PVector p2 = camera.transpose(project(dir, radius*2).add(pos));
    float r = camera.transpose(2*radius);
    
    noFill();
    strokeWeight(1);
    stroke(color(0, 255, 0));
    circle(p1, r);
    stroke(color(0, 0, 255));
    strokeCap(SQUARE);
    strokeJoin(MITER);
    line(p1, p2);
  }
  
  // add and removal detection functions
  public void onAdd() {};
  public void onRem() {};
}
