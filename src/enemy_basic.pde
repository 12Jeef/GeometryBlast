// basic enemy: circle that shoots bullets

public class BasicEnemy extends Enemy {
  // timers to keep track of reloading
  private float t0, tReload;
  
  public BasicEnemy(PVector pos) {
    super(pos, 15, 5, 15);
    
    t0 = 0;
    reload();
  }
  
  // generate a random reload time
  private void reload() {
    tReload = 3 + lerp(-0.5f, 0.5f, (float)Math.random());
  }
  
  // update method override
  @Override
  public boolean update() {
    // if parent class mandates removal, oblige
    if (super.update()) return true;
    
    // if there isnt a player, do absolutely nothing
    if (player == null) return false;
    
    float t = time();
    // turn towards and move towards player
    float angle = toward(getPos(), player.getPos());
    rotate(angleRel(getDir(), angle) * 0.1f);
    knock(angle, 0.25f);
    // if applicable, shoot bullet
    if (t-t0 > tReload) {
      t0 = t;
      Entity e = addEntity(new Bullet(this, 7.5f, 10, 1));
      e.setPos(project(getDir(), getRadius()*2).add(getPos()));
      e.setDir(getDir()+lerp(-2, 2, (float)Math.random()));
      knock(getDir()+180, 5);
      reload();
    }
    return false;
  }
  
  // rendering implements
  @Override
  public void renderMG() {
    super.renderMG();
    
    color c = getFlashedColor();
    PVector pos = camera.transpose(getPos());
    
    // draws simple circle
    fill(c);
    noStroke();
    circle(pos, camera.transpose(getRadius()*2));
    
    drawGlow();
  }
}
