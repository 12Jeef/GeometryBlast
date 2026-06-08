// all bombs (and explosions) in the game use this

public class Bomb extends Entity {
  // each bomb has a source
  private Entity source;
  
  // and some other configurations
  private float bombSize;
  private float explosionSize;
  private float fuseTime;
  
  // keeping track of the first frame of the explosion
  private boolean firstExplosion = true;
  
  // timers to keep track of existence time
  private final float t0;
  private float previousSmoke;
  
  public Bomb(PVector pos, float bombSize, float explosionSize, float fuseTime, float damage) {
    super(pos, new PVector(), 0, 0, 1, null);
    setDamage(damage);
    setFriction(0.95f);
    
    this.bombSize = 0;
    this.explosionSize = 0;
    this.fuseTime = 0;
    
    t0 = time();
    previousSmoke = 0;
    
    setBombSize(bombSize);
    setExplosionSize(explosionSize);
    setFuseTime(fuseTime);
  }
  public Bomb(Entity source, float bombSize, float explosionSize, float fuseTime, float damage) {
    this(source.getPos(), bombSize, explosionSize, fuseTime, damage);
    setSource(source);
  }
  
  // bomb source
  public Entity getSource() { return source; }
  public void setSource(Entity e) {
    if (e == null) {
      source = null;
      setTeam(null);
      return;
    }
    source = e;
    setTeam(e.getTeam());
  }
  
  // get/set bomb size, explosion size
  public float getBombSize() { return bombSize; }
  public void setBombSize(float v) { bombSize = Math.max(0, v); }
  public float getExplosionSize() { return explosionSize; }
  public void setExplosionSize(float v) { explosionSize = Math.max(0, v); }
  
  // get/set fuse time
  public float getFuseTime() { return fuseTime; }
  public void setFuseTime(float v) { fuseTime = Math.max(0, v); }
  
  // when this gains score, the source should instead
  @Override
  public void addScore(int v) {
    if (source == null) return;
    source.addScore(v);
  }
  
  @Override
  public boolean update() {
    // cannot die even if parent mandates so
    super.update();
    float t = time() - t0;
    // if fuse has not blown yet, keep flashing and creating smoke
    if (t < fuseTime) {
      if (t-previousSmoke > 0.1f) {
        previousSmoke = t;
        createSplat(1, getPos(), getBombColor(), getColor(), getDir()+180, 30, getBombSize()*2, getBombSize());
      }
      setRadius(getBombSize());
      // damage colliding entities with just 1 health pt
      Entity e = performCollision();
      if (e != null) {
        if (e.getTeam() != getTeam()) {
          e.damage(this, 2.5, 1);
          if (e.getHealth() <= 0) addScore(e.getScore());
        }
      }
      return false;
    }
    // if fuse has blown and the explosion time has gone past 0.25s
    if (t-fuseTime > 0.25f) return true;
    // first frame of explosion: shake camera and create explosion spray
    if (firstExplosion) {
      firstExplosion = false;
      camera.shake(this, getExplosionSize()/10);
      createSpray(20, getPos(), color(255), getColor(), getExplosionSize()*2);
    }
    // cannot move as an explosion
    setVel(0);
    setRadius(getExplosionSize());
    // damage colliding entities
    Entity e = performCollision();
    if (e != null) {
      if (e.getTeam() != getTeam()) {
        e.damage(this, 5, getDamage());
        if (e.getHealth() <= 0) addScore(e.getScore());
      }
    }
    return false;
  }
  
  // get flashing bomb color before fuse is blown
  public color getBombColor() {
    float t = time() - t0;
    float p = Math.min(1, Math.max(0, t / fuseTime));
    return getFlashColor(getColor(), -p, getDmgColor());
  }
  
  // render implements
  public void renderBG() {
    // background: render warning circle if fuse has not blown yet
    float t = time() - t0;
    if (t >= fuseTime) return;
      
    PVector pos = camera.transpose(getPos());
  
    float p = t / fuseTime;
    float size = camera.transpose(p*getExplosionSize()*2);
    
    noFill();
    stroke(getColor(), lerp(0, 64, p));
    strokeWeight(camera.transpose(5));
    circle(pos, size);
  }
  public void renderMG() {
    // midground: render bomb if fuse has not blown yet
    float t = time() - t0;
    if (t >= fuseTime) return;
    
    PVector pos = camera.transpose(getPos());
    
    float size = camera.transpose(getBombSize()*2);
    
    fill(getBombColor());
    noStroke();
    circle(pos, size);
    
    drawGlow();
  }
  public void renderFG() {
    // foreground: render explosion after fuse has blown
    float t = time() - t0;
    if (t < fuseTime) return;
    t -= fuseTime;
    
    PVector pos = camera.transpose(getPos());
    
    float p1 = (t < 0.125f) ? (t/0.125f) : 1;
    float p2 = (t < 0.05f) ? 0 : (t < 0.175f) ? ((t-0.05f)/0.125f) : 1;
    p1 = easeOut(p1);
    p2 = easeOut(p2);
    float size1 = camera.transpose(p1*getExplosionSize()*2);
    float size2 = camera.transpose(p2*getExplosionSize()*2);
    
    color c = getFlashColor(getColor(), -1, getDmgColor());
    noFill();
    stroke(c);
    strokeWeight(size1-size2);
    circle(pos, (size1+size2)/2);
  }
}
