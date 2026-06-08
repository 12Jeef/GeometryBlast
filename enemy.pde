// enemy class for all to enemies inherit from

public class Enemy extends Entity {
  public Enemy(PVector pos, PVector vel, float dir, float radius, float health, int score) {
    // team is always enemy
    super(pos, vel, dir, radius, health, Team.ENEMY);
    setDir(360 * (float)Math.random());
    setDamage(1);
    setScore(score);
  }
  public Enemy(PVector pos, float dir, float radius, float health, int score) { this(pos, new PVector(0, 0), dir, radius, health, score); }
  public Enemy(PVector pos, float radius, float health, int score) { this(pos, 0, radius, health, score); }
  
  // update method override
  @Override
  public boolean update() {
    // if parent class mandates removal, oblige
    if (super.update()) return true;
    
    // do collisions
    Entity e = performCollision();
    if (e != null) {
      if (e.getTeam() != getTeam()) {
        e.damage(this, 2.5, getDamage());
        damage(e, 2.5, e.getDamage());
        if (getHealth() <= 0) e.addScore(getScore());
      }
    }
    return false;
  }
  
  // render implements
  public void renderBG() {}
  public void renderMG() {}
  public void renderFG() {
    // unused health bar code
    
    if (true) return;
    
    PVector pos = camera.transpose(getPos());
    pos.y -= camera.transpose(getRadius()*2);
    float w = camera.transpose(getRadius()*3);
    float w2 = w * getHealth()/getMaxHealth();
    float h = 10;
    
    pos.sub(w/2, h/2);
    
    fill(getColor(), 128);
    noStroke();
    rect(pos, w, h);
    
    fill(getFlashedColor());
    rect(pos, w2, h);
  }
  
  // explosion sprays upon add and removal
  @Override
  public void onAdd() {
    super.onAdd();
    createSpray(10, getPos(), color(255), getColor(), getRadius()*10);
  }
  @Override
  public void onRem() {
    super.onRem();
    createSpray(10, getPos(), color(255), getColor(), getRadius()*10);
    camera.shake(this, getRadius()/2);
  }
}
