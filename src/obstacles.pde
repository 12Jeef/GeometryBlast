// obstacle classes

// a border consists of an inverted circle
public class Border extends Entity {
  public Border(float radius) {
    super(new PVector(0, 0), radius, 0, null);
    setInverted(true);
  }
  public Border() { this(1000); }
  
  // cannot be damaged
  @Override
  public void setMaxHealth(float v) {}
  @Override
  public void setHealth(float v) {}
  
  @Override
  public boolean update() {
    setVel(0);
    super.update();
    return false;
  }
  
  // simply draw a circle
  public void renderBG() {
    PVector pos = camera.transpose(getPos());
    noFill();
    stroke(getColor());
    strokeWeight(camera.transpose(5));
    circle(pos, camera.transpose(getRadius()*2));
  }
  public void renderMG() {}
  public void renderFG() {}
}

// walls are like a regular entity, but unable to move or die
public class Wall extends Entity {
  public Wall(PVector pos, float radius) {
    super(pos, radius, 0, null);
  }
  public Wall(PVector pos) { this(pos, 100); }
  public Wall(float radius) { this(new PVector(0, 0), radius); }
  
  // cannot be damaged
  @Override
  public void setMaxHealth(float v) {}
  @Override
  public void setHealth(float v) {}
  
  @Override
  public boolean update() {
    // halt the object (set vel = 0) so that it cant move either
    setVel(0);
    super.update();
    return false;
  }
  
  // background is the light grey-blue ring
  public void renderBG() {
    PVector pos = camera.transpose(getPos());
    noFill();
    stroke(getColor());
    strokeWeight(camera.transpose(10));
    circle(pos, camera.transpose(getRadius()*2));
  }
  public void renderMG() {}
  // foreground is the black-blue center
  public void renderFG() {
    PVector pos = camera.transpose(getPos());
    fill(BACKGROUND);
    noStroke();
    circle(pos, camera.transpose(getRadius()*2));
  }
}
