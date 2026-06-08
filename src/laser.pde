public class Laser extends Entity {
  // laser has a source and a hit entity reference
  private Entity source, hit;
  // width and reflect count
  private float width;
  private int reflect;
  
  // some other stuff like laser scale, length, and timing
  private float scale;
  private float length;
  private float t0;
  // reflected laser! see more below!
  private Laser reflectLaser;
  
  public Laser(PVector pos, float width, float dir, float damage) {
    super(pos, dir, 0, 1, null);
    setDamage(damage);
    
    this.width = 0;
    this.reflect = 0;
    
    scale = 1;
    length = 0;
    t0 = time();
    reflectLaser = null;
    
    setWidth(width);
  }
  public Laser(Entity source, float width, float damage) {
    this(project(source.getDir(), source.getRadius()*2).add(source.getPos()), width, source.getDir(), damage);
    setSource(source);
  }
  
  // laser source
  public Entity getSource() { return source; }
  public void setSource(Entity e) {
    if (reflectLaser != null) reflectLaser.setSource(e);
    if (e == null) {
      source = null;
      setTeam(null);
      return;
    }
    source = e;
    setTeam(e.getTeam());
  }
  
  // get hit entity
  public Entity getHit() { return hit; }
  // get length
  public float getLength() { return length; }
  
  // get/set width
  public float getWidth() { return width; }
  public void setWidth(float v) { width = Math.max(0, v); }
  
  // get/set reflect count
  public int getReflect() { return reflect; }
  public void setReflect(int v) {
    v = Math.max(0, v);
    if (reflect == v) return;
    reflect = v;
    // if laser will reflect zero times, then remove reflected laser
    if (reflect <= 0) {
      remEntity(reflectLaser);
      reflectLaser = null;
      return;
    }
    // if laser will reflect 1 ore more times, then create a reflected laser with ONE less reflected count
    // essentially, use this getter/setter to create RECURSIVE INSTANTIATION - cool stuff
    reflectLaser = new Laser(source, width, getDamage());
    reflectLaser.setReflect(reflect-1);
    if (hasEntity(this)) addEntity(reflectLaser);
  }
  
  // get/set scale
  public float getScale() { return scale; }
  public void setScale(float v) { scale = Math.min(1, Math.max(0, v)); }
  
  // when this gains score, the source should instead
  @Override
  public void addScore(int v) {
    if (source == null) return;
    source.addScore(v);
  }
  
  @Override
  public boolean update() {
    hit = null;
    float t = time();
    // define maximum distance possible as 4x border radius
    float mx = border.getRadius()*4;
    length = 0;
    while (true) {
      // try to find minimum distance to move, and the entity it is closest to
      float mn = mx;
      Entity eMn = null;
      for (Entity e : entities) {
        // filter!
        if (!e.isCollidable()) continue;
        if (e instanceof Bullet) continue;
        if (e instanceof Particle) continue;
        if (e.getTeam() == getTeam()) continue;
        // get distance!
        float dist = project(getDir(), length).add(getPos()).dist(e.getPos());
        if (e.isInverted()) dist = e.getRadius() - dist;
        else dist -= e.getRadius();
        // subtract width
        dist -= width/4;
        // cant have negative dist
        dist = Math.max(0, dist);
        // not the min? continue
        if (dist >= mn) continue;
        // we found a min
        mn = dist;
        eMn = e;
      }
      // this means the threshold is reached where the laser should be colliding with this entity
      if (mn < 0.1f) {
        hit = eMn;
        break;
      }
      // otherwise, move forward the minimum possible distance and recalculate
      length += mn;
      // if we're way too far out, just stop and prevent an infinite loop
      if (length > mx) break;
    }
    // calculate head and tail positions for particle creation
    PVector head = project(getDir(), -width/2).add(getPos());
    PVector tail = project(getDir(), length+width/2).add(getPos());
    if (width > 30) {
      // if width is a little too big, just create more particles but constant size
      createSpray((int)Math.ceil(width/10)-2, head, color(255), getColor(), getDir(), 45, 30*5);
      createSpray((int)Math.ceil(width/10)-2, tail, color(255), getColor(), getDir()+180, 45, 30*5);
    } else {
      createSpray(1, head, color(255), getColor(), getDir(), 45, width*5);
      createSpray(1, tail, color(255), getColor(), getDir()+180, 45, width*5);
    }
    // damage hitting entity every 0.1s
    if (t-t0 > 0.1f) {
      t0 = t;
      // if hitting entity exists, continue
      if (hit != null) {
        // damage hitting entity
        hit.damage(tail, 5, getDamage());
        // if killed entity, add score
        if (hit.getHealth() <= 0) addScore(hit.getScore());
      }
    }
    // if we have a reflected laser, have it clone this laser's properties
    // have it also reflect off the tail of the laser
    if (reflectLaser != null) {
      if (hit == null) remEntity(reflectLaser);
      else {
        addEntity(reflectLaser);
        reflectLaser.setWidth(width);
        reflectLaser.setScale(scale);
        reflectLaser.setDamage(getDamage());
        float normal = hit.getNormal(tail).heading()*180/PI;
        float dir = getReflectedAngle(normal, getDir());
        reflectLaser.setPos(project(dir, width/2).add(project(getDir(), length).add(getPos())));
        reflectLaser.setDir(dir);
      }
    }
    return false;
  }
  
  // render implementations
  public void renderBG() {}
  public void renderMG() {
    // compute some screen coordinate positions
    PVector head = camera.transpose(getPos());
    PVector tail = camera.transpose(PVector.add(getPos(), project(getDir(), length)));
    float len = camera.transpose(length);
    
    color c = lerpColor(getColor(), color(255), lerp(0, 0.5f, (float)Math.random()));
    float w = camera.transpose(width * scale);
    
    strokeCap(SQUARE);
    strokeJoin(MITER);
    
    // draw line
    stroke(c);
    strokeWeight(w*lerp(0.95f, 1.05f, (float)Math.random()));
    line(head, tail);
    w += Math.min(w*0.5f, 10);
    // draw circles with some random variation
    fill(c);
    noStroke();
    circle(head, w*lerp(0.85f, 1.15f, (float)Math.random()));
    circle(tail, w*lerp(0.85f, 1.15f, (float)Math.random()));
    
    fill(color(c, 128));
    // draws glow at two points
    glow(head, w*2);
    glow(tail, w*2);
    // draw glows along line
    if (w > 5) {
      for (float l = 0; l < len; l += w) {
        float p = l/len;
        glow(lerp(head.x, tail.x, p), lerp(head.y, tail.y, p), w);
      }
    }
  }
  public void renderFG() {
    // similar to the midground render, but without glow along the line
    PVector head = camera.transpose(getPos());
    PVector tail = camera.transpose(PVector.add(getPos(), project(getDir(), length)));
    float len = camera.transpose(length);
    
    color c = color(255);
    float w = camera.transpose(width/2 * scale);
    
    stroke(c);
    strokeWeight(w*lerp(0.95f, 1.05f, (float)Math.random()));
    line(head, tail);
    w += Math.min(w*0.25f, 10);
    fill(c);
    noStroke();
    circle(head, w*lerp(0.85f, 1.15f, (float)Math.random()));
    circle(tail, w*lerp(0.85f, 1.15f, (float)Math.random()));
    
    fill(color(c, 192));
    glow(head, w);
    glow(tail, w);
  }
  
  @Override
  public void onAdd() {
    super.onAdd();
    addEntity(reflectLaser);
  }
  @Override
  public void onRem() {
    super.onRem();
    remEntity(reflectLaser);
  }
}
