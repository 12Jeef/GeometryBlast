// function for creating a spray of streak particles
// n = number of particles
// pos = center position
// c1 = initial color
// c2 = final color
// dir = spray direction
// spread = amount of spread of spray
// size = size of particles
void createSpray(int n, PVector pos, color c1, color c2, float dir, float spread, float size) {
  while (n-- > 0) {
    float scale = (float)Math.random();
    addEntity(new Streak(
      c1, c2,
      pos, project(dir+lerp(-spread, spread, (float)Math.random()), size*lerp(0.25f, 1, scale)).add(pos),
      lerp(0.25f, 0.5f, (float)Math.random())
    ));
  }
}
// macros
void createSpray(int n, PVector pos, color c, float dir, float spread, float size) { createSpray(n, pos, c, c, dir, spread, size); }
// if dir and spread are not provided, assume in any direction (dir = 0, spread = 180)
void createSpray(int n, PVector pos, color c1, color c2, float size) { createSpray(n, pos, c1, c2, 0, 180, size); }
void createSpray(int n, PVector pos, color c, float size) { createSpray(n, pos, c, c, size); }

// function for creating a splat of blob particles
// n = number of particles
// pos = center position
// c1 = initial color
// c2 = final color
// dir = spray direction
// spread = amount of spread of spray
// reach = distance blobs will travel
// size1 = initial size
// size2 = final size
void createSplat(int n, PVector pos, color c1, color c2, float dir, float spread, float reach, float size1, float size2) {
  while (n-- > 0) {
    float scale = (float)Math.random();
    addEntity(new Blob(
      c1, c2,
      size1*lerp(0.5f, 1, scale), size2*lerp(0.5f, 1, scale),
      pos, project(dir+lerp(-spread, spread, (float)Math.random()), reach*lerp(0.25f, 1, scale)).add(pos),
      lerp(0.25f, 0.5f, (float)Math.random())
    ));
  }
}
// macros
// if only one size is provided, assume size1 = size2
// if no dir and spread is provided, assume in any direction (dir = 0, spread = 180)
// if only one color is provided, assume c1 = c2
void createSplat(int n, PVector pos, color c, float dir, float spread, float reach, float size1, float size2) { createSplat(n, pos, c, c, dir, spread, reach, size1, size2); }
void createSplat(int n, PVector pos, color c1, color c2, float reach, float size1, float size2) { createSplat(n, pos, c1, c2, 0, 180, reach, size1, size2); }
void createSplat(int n, PVector pos, color c, float reach, float size1, float size2) { createSplat(n, pos, c, c, reach, size1, size2); }
void createSplat(int n, PVector pos, color c1, color c2, float dir, float spread, float reach, float size) { createSplat(n, pos, c1, c2, dir, spread, reach, size, 0); }
void createSplat(int n, PVector pos, color c, float dir, float spread, float reach, float size) { createSplat(n, pos, c, c, dir, spread, reach, size); }
void createSplat(int n, PVector pos, color c1, color c2, float reach, float size) { createSplat(n, pos, c1, c2, 0, 180, reach, size); }
void createSplat(int n, PVector pos, color c, float reach, float size) { createSplat(n, pos, c, c, reach, size); }

// timed particle abstract class
public abstract class Particle extends Entity {
  private final float t, t0;
  
  public Particle(PVector pos, float t) {
    super(pos, 0, 0, null);
    
    this.t = Math.max(0, t);
    t0 = time();
  }
  
  // give a number from 0 to 1 meaning current animation time
  public float getLerp() { return Math.min(1, Math.max(0, (time()-t0)/t)); }
  
  // update method override
  @Override
  public boolean update() {
    float t1 = time();
    return t1-t0 > t;
  }

  // particles can only be rendered in background
  public void renderFG() {}  
  public void renderMG() {}
}

// streak implementation
public class Streak extends Particle {
  // color lerping
  private final color c1, c2;
  // position lerping
  private final PVector p1, p2;
  
  // some calculations that are performed beforehand to reduce computation time
  private final float l, d;
  
  public Streak(color c1, color c2, PVector p1, PVector p2, float t) {
    super(p1, t);
    
    this.c1 = c1;
    this.c2 = c2;
    this.p1 = new PVector();
    this.p1.set(p1);
    this.p2 = new PVector();
    this.p2.set(p2);
    l = p1.dist(p2);
    d = toward(p1, p2);
  }
  public Streak(color c, PVector p1, PVector p2, float t) { this(c, c, p1, p2, t); }
  
  // how a streak is rendered:
  // determine head and tail position:
  //   tail moves faster than head and reaches p2 faster
  //   head moves slower and stays at p1 for some time
  // create diamond from that line
  // draw diamond!!!
  public void renderBG() {
    float p = getLerp();
    float l1 = l * (p < 0.3f ? 0 : (p-0.3f)/0.7f);
    float l2 = l * (p < 0.7f ? p/0.7f : 1);
    float l3 = l * 0.05f * sin(p * PI);
    PVector head = project(d, l1).add(p1);
    PVector tail = project(d, l2).add(p1);
    PVector mid = PVector.add(head, tail).div(2);
    PVector shift = project(d+90, l3);
    head = camera.transpose(head);
    tail = camera.transpose(tail);
    mid = camera.transpose(mid);
    shift.x = camera.transpose(shift.x);
    shift.y = camera.transpose(shift.y);
    fill(lerpColor(c1, c2, p));
    noStroke();
    quad(
      head,
      mid.x+shift.x, mid.y-shift.y,
      tail,
      mid.x-shift.x, mid.y+shift.y
    );
  }
}

// blob implementation
public class Blob extends Particle {
  // color lerping
  private final color c1, c2;
  // size lerping
  private final float r1, r2;
  // position lerping
  private final PVector p1, p2;
  
  // some calculations that are performed beforehand to reduce computation time
  private final float l, d;
  
  public Blob(color c1, color c2, float r1, float r2, PVector p1, PVector p2, float t) {
    super(p1, t);
    
    this.c1 = c1;
    this.c2 = c2;
    this.r1 = Math.max(r1, 0);
    this.r2 = Math.max(r2, 0);
    this.p1 = new PVector();
    this.p1.set(p1);
    this.p2 = new PVector();
    this.p2.set(p2);
    l = p1.dist(p2);
    d = toward(p1, p2);
  }
  public Blob(color c, float r1, float r2, PVector p1, PVector p2, float t) { this(c, c, r1, r2, p1, p2, t); }
  public Blob(color c1, color c2, float r, PVector p1, PVector p2, float t) { this(c1, c2, r, 0, p1, p2, t); }
  public Blob(color c, float r, PVector p1, PVector p2, float t) { this(c, c, r, p1, p2, t); }
  
  // its just a circle... nothing much
  public void renderBG() {
    float p = getLerp();
    PVector pos = camera.transpose(project(d, l*p).add(getPos()));
    fill(lerpColor(c1, c2, p));
    noStroke();
    circle(pos, camera.transpose(lerp(r1, r2, p)*2));
  }
}
