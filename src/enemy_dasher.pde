// dasher enemy: triangle that boosts towards you

public class DasherEnemy extends Enemy {
  // timer for keeping track of dashes
  private float previousDash;
  
  public DasherEnemy(PVector pos) {
    super(pos, 15, 15, 20);
    setDamage(5);
    
    previousDash = time();
  }
  
  // if the previous dash was less than 0.25s ago, then it would interpolate between 1 (0s ago) to 0 (0.25s ago). otherwise, 0
  public float getDashFlash() {
    float t = time();
    if (t-previousDash > 0.25f) return 0;
    return 1 - (t-previousDash)/0.25f;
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
    rotate(angleRel(getDir(), angle) * 0.1f);
    knock(angle, 0.15f);
    float t = time();
    // if we can dash, dash (there is random variation in the time between dashes: 1.25s to 1.75s)
    if (t-previousDash > lerp(1.25f, 1.75f, (float)Math.random())) {
      previousDash = t;
      knock(getDir(), 20);
    }
    return false;
  }
  
  // rendering implements
  @Override
  public void renderMG() {
    super.renderMG();
    
    float p = getDashFlash();
    
    color c = lerpColor(getFlashedColor(), color(255), p);
    float scale = lerp(1, 0.5f, p);
    
    float angle = getDir() * PI/180;
    
    fill(c);
    noStroke();
    
    // procedurally generate a triangle (not using processing's triangle method cuz i have transformations needed to apply to all of the points)
    beginShape();
    for (int i = 0; i < 3; i++) {
      PVector pos = project(i*120, getRadius()*1.25f);
      pos.y *= scale;
      pos.rotate(angle).add(getPos());
      pos = camera.transpose(pos);
      vertex(pos);
    }
    endShape();
    
    drawGlow();
  }
}
