// laser enemy: the hexagon that creates a laser

public class LaserEnemy extends Enemy {
  // laser entity reference
  private final Laser laser;
  // internal entity mode
  private int mode;
  // timers to keep track of reloading
  private float t0, tReload;
  
  // random seed (just for rendering randomness)
  private float seed;
  
  public LaserEnemy(PVector pos) {
    super(pos, 30, 20, 50);
    
    laser = new Laser(this, 30, 2.5f);
    
    mode = 0;
    t0 = 0;
    reload();
    
    seed = (float)Math.random();
  }
  
  // update method override
  @Override
  public boolean update() {
    // if parent class mandates removal, oblige
    if (super.update()) return true;
    
    float t = time();
    float rel = 0;
    // if there is a player, generate angle difference to turn towards player, and move towards player
    if (player != null) {
      float angle = toward(getPos(), player.getPos());
      knock(angle, 0.05f);
      rel = angleRel(getDir(), angle);
    }
    // mode 0 : recharging laser
    if (mode == 0) {
      // in mode 0, laser turns pretty fast
      rel *= 0.05f;
      if (player != null && t-t0 > tReload) {
        mode = 1;
        t0 = t;
        addEntity(laser);
        laser.setScale(0);
      }
    // mode 1,2,3 : actual firing sequence
    } else {
      // during these modes, laser turns really slow (5x as slow)
      rel *= 0.01f;
      // also, the laser's turning is also clamped at half a degree per frame! that way the laser doesnt instantly seek you causing you to die
      rel = Math.min(0.5f, Math.max(-0.5f, rel));
      // mode 1 : laser's growing animation (0.25s)
      if (mode == 1) {
        if (t-t0 > 0.25f) {
          mode = 2;
          t0 = t;
        } else {
          laser.setScale((t-t0)/0.25f);
        }
      // mode 2 : laser's sustained animation (3s)
      } else if (mode == 2) {
        if (t-t0 > 3) {
          mode = 3;
          t0 = t;
        } else {
          knock(getDir()+180, 0.1f);
          camera.shake(this, 2);
        }
      // mode 3 : laser's shrinking animation (0.25s)
      } else if (mode == 3) {
        if (t-t0 > 0.25f) {
          mode = 0;
          t0 = t;
          remEntity(laser);
          reload();
        } else {
          laser.setScale(1 - (t-t0)/0.25f);
        }
      }
    }
    // actually rotates enemy the wanted angle
    rotate(rel);
    // snaps laser to current position
    laser.setPos(getPos());
    laser.setDir(getDir());
    return false;
  }
  
  // generate a random reload time
  private void reload() {
    tReload = 5 + lerp(-0.5f, 0.5f, (float)Math.random());
  }
  // gets reload interpolation (0 to 1) given reload time 
  public float getReload() {
    float t = time();
    if (mode == 0) return Math.min(1, Math.max(0, (t-t0) / tReload));
    if (mode == 3) return 1 - (t-t0) / 0.25f;
    return 1;
  }
  
  // rendering implements
  @Override
  public void renderMG() {
    super.renderMG();
    
    color c = getFlashedColor();
    
    // basic hexagonal shape
    
    fill(c);
    noStroke();
    
    beginShape();
    for (int i = 0; i < 6; i++) {
      float d = i/6f*360 + seed*360 + 30*time();
      PVector pos = project(d, getRadius()).add(getPos());
      pos = camera.transpose(pos);
      vertex(pos);
    }
    endShape();
    
    float p = getReload();
    
    // inner flashing hexagon to show the charging up of the laser
    
    fill(getFlashColor(c, -p, getDmgColor()));
    
    beginShape();
    for (int i = 0; i < 6; i++) {
      float d = i/6f*360 + seed*360 + 30*time();
      PVector pos = project(d, getRadius()*lerp(0, 0.5f, p)).add(getPos());
      pos = camera.transpose(pos);
      vertex(pos);
    }
    endShape();
    
    drawGlow();
  }
  
  // when removed, also remove the laser (prevent stray lasers from staying on the field)
  @Override
  public void onRem() {
    super.onRem();
    remEntity(laser);
  }
}
