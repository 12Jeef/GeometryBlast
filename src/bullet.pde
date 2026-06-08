// all bullets in the game use this

public class Bullet extends Entity {
  // each bullet has a source
  private Entity source;
  // and a bounce count
  private int bounce;
  
  public Bullet(PVector pos, float size, float dir, float speed, float damage) {
    super(pos, project(dir, Math.max(0, speed)*1), dir, size, 1, null);
    setDamage(damage);
    setFriction(0.995f);
    
    bounce = 0;
  }
  public Bullet(Entity source, float size, float speed, float damage) {
    this(PVector.add(source.getPos(), project(source.getDir(), source.getRadius()*2)), size, source.getDir(), speed, damage);
    setSource(source);
  }
  
  // bullet source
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
  
  // get/set bounce count
  public int getBounce() { return bounce; }
  public void setBounce(int n) { bounce = Math.max(0, n); }
  
  // when this gains score, the source should instead
  @Override
  public void addScore(int v) {
    if (source == null) return;
    source.addScore(v);
  }
  
  public boolean update() {
    // if parent class mandates removal, oblige
    if (super.update()) return true;
    // if bullet is moving too slow, remove
    if (getVel().magSq() < 1) return true;
    // get colliding entity
    Entity e = performCollision();
    // if no colliding entity, ignore
    if (e == null) return false;
    // if same team, ignore
    if (e.getTeam() == getTeam()) return false;
    // damage entity
    e.damage(this, 2.5, getDamage());
    // if killed entity, add score
    if (e.getHealth() <= 0) addScore(e.getScore());
    // create spray depending on team
    if (e.getTeam() != null)
      createSpray(5, getPos(), color(255), e.getColor(), toward(e.getPos(), getPos()), 45, getRadius()*10);
    // no bounces left? remove
    if (bounce <= 0) return true;
    // reflect off of wall, decrement bounce count
    bounce--;
    setVel(getReflected(getNormal(e), getVel()));
    return false;
  }
  
  // render implements
  public void renderBG() {}
  public void renderMG() {
    // bullets stretch depending on their velocity, and i could not find a way to easily draw a rotated ellipse (other than abusing matrix operations)
    // so, i jus drew a 12-gon because it looks close enough
    
    fill(getFlashedColor());
    noStroke();
    beginShape();
    float vel = getVel().mag();
    float dir = getVel().heading();
    float scale = (vel < 5) ? 1 : (vel > 30) ? 0.25f : lerp(1, 0.25f, (vel-5)/25);
    for (int i = 0; i < 12; i++) {
      PVector p = project(i/12f * 360, getRadius());
      p.x /= scale;
      p.y *= scale;
      p.rotate(dir);
      p.add(getPos());
      p = camera.transpose(p);
      vertex(p);
    }
    endShape();
    
    drawGlow();
  }
  public void renderFG() {}
  
  // upon creation and removal, create sprays
  @Override
  public void onAdd() {
    super.onAdd();
    createSpray(5, getPos(), color(255), getColor(), getDir(), 45, getRadius()*10);
  }
  @Override
  public void onRem() {
    super.onRem();
    if (getVel().magSq() < 1)
      createSpray(5, getPos(), color(255), getColor(), getRadius()*10);
    else createSpray(5, getPos(), color(255), getColor(), getDir()+180, 45, getRadius()*10);
  }
}
