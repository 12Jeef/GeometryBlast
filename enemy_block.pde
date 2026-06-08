// block enemy: the square that spawns baby squares

public class BlockEnemy extends Enemy {
  public BlockEnemy(PVector pos, float size, float health) {
    super(pos, size, health, 15);
  }
  
  // update method override
  @Override
  public boolean update() {
    // if parent class mandates removal, oblige
    if (super.update()) return true;
    
    // if there isnt a player, do absolutely nothing
    if (player == null) return false;
    
    // turn towards and move towards player
    float angle = toward(getPos(), player.getPos());
    rotate(angleRel(getDir(), angle) * 0.05f);
    knock(angle, 1/(getRadius()*getRadius()) * 20);
    return false;
  }
  
  // rendering implements
  @Override
  public void renderMG() {
    super.renderMG();
    
    color c = getFlashedColor();
    
    float angle = getDir() * PI/180;
    
    float r = getRadius() * (float)Math.sqrt(2);
    
    fill(c);
    noStroke();
    
    // procedurally generate a square (not using processing's quad method cuz i have transformations needed to apply to all of the points)
    beginShape();
    for (int i = 0; i < 4; i++) {
      int d = 45 + 90*i;
      PVector pos = project(d, r);
      pos.rotate(angle).add(getPos());
      pos = camera.transpose(pos);
      vertex(pos);
    }
    endShape();
    
    drawGlow();
  }
  
  // upon removal, spawn a bunch of baby squares
  @Override
  public void onRem() {
    super.onRem();
    // if removed NOT because of death, then do nothing
    if (getHealth() > 0) return;
    // if too small, then do nothing (dont want to cause infinite spawning)
    if (getRadius() < 10) return;
    // halve the radius (because the side length is half the size)
    float r = getRadius()/2;
    PVector pos = new PVector(0, 0);
    // these two for loops essentially generate a 2x2 grid of xy coords with alternating signs
    // so, it would generate: (-1, -1), (-1, 1), (1, -1), (1, 1)
    for (int xi = 0; xi < 2; xi++) {
      int x = xi*2 - 1;
      for (int yi = 0; yi < 2; yi++) {
        int y = yi*2 - 1;
        // spawn the baby square at this spot
        pos.set(x, y);
        pos.mult(r);
        pos.rotate(getDir());
        pos.add(getPos());
        Entity e = addEntity(new BlockEnemy(pos, r, getMaxHealth()/8));
        e.setDir(getDir());
        // make the baby squares shoot out a little
        e.knock(toward(getPos(), e.getPos()), 2.5f);
      }
    }
  }
}
