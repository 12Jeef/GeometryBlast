// spitter enemy: the pentagon that spits bombs

public class SpitterEnemy extends Enemy {
  // bomb array for storage
  private final Bomb[] bombs = new Bomb[2];
  // internal entity mode
  private int mode;
  // timers to keep track of reloading
  private float t0, tReload;
  
  public SpitterEnemy(PVector pos) {
    super(pos, 30, 30, 50);
    
    mode = 0;
    t0 = 0;
    reload();
  }
  
  // given a bomb index (0 thru 1 minus length of bombs)
  // generate an angle that the bomb should be positioned relative to +x
  // for example, currently, in the game, i=0 means (0-(1)/2f) * 360/5 = (0-0.5f) * 360/5 = -0.5f * 360/5 = -180f/5 = -36f
  // which makes sense because it should be positioned below the x-axis 36° (as one slice of a pentagon is 72° and the bomb is in the center of that slice)
  private float getBombDir(int i) { return (i-(bombs.length-1)/2f) * 360/5; }
  
  // update method override
  @Override
  public boolean update() {
    // if parent class mandates removal, oblige
    if (super.update()) return true;
    
    float t = time();
    // if there is a player, move and turn towards it
    if (player != null) {
      float angle = toward(getPos(), player.getPos());
      rotate(angleRel(getDir(), angle) * 0.1f);
      knock(angle, 0.25f);
    }
    // mode 0 : reloading and tracking player, no bombs loaded
    if (mode == 0) {
      // if there is a player, and we should be shooting soon
      if (player != null && t-t0 > tReload) {
        // too far from player? mode 2
        if (getPos().dist(player.getPos()) > 300) {
          mode = 2;
          t0 = t;
        // close to player? mode 1
        } else {
          mode = 1;
          t0 = t;
          // upon switching to mode 1, create bombs
          for (int i = 0; i < bombs.length; i++) {
            // bombs have fuse timer = 5s
            bombs[i] = (Bomb) addEntity(new Bomb(this, 0, 100, 5, 2.5f));
            // bombs arent collidable for two reasons:
            // 1) they would collide with the spitter enemy and push it back (because of physics engine)
            // 2) they would "shield" the spitter enemy's front (as bombs are invincible) which would make killing the spitter enemy impossible
            bombs[i].setCollidable(false);
          }
        }
      }
    // mode 1 : growing bombs, still tracking player
    } else if (mode == 1) {
      // bombs have fuse timer = 5s, so at the last 1s (after 4s), release bombs
      if (t-t0 > 4f) {
        // reset to mode 0, released bombs
        mode = 0;
        t0 = t;
        reload();
        for (int i = 0; i < bombs.length; i++) {
          // boop! there go the bombs!
          float d = getDir()+getBombDir(i);
          bombs[i].knock(d, 10);
          knock(d+180, 5);
          // bombs are now collidable
          bombs[i].setCollidable(true);
          bombs[i] = null;
        }
      // 4s hasnt passed, keep growing bombs and wait
      } else {
        float p = (t-t0 > 0.5f) ? 1 : ((t-t0)/0.5f);
        for (int i = 0; i < bombs.length; i++) {
          bombs[i].setVel(0);
          bombs[i].setBombSize(10*p);
          bombs[i].setPos(project(getDir()+getBombDir(i), getRadius()*cos(360/10 * PI/180)).add(getPos()));
        }
      }
    // mode 2 : create bomb behind itself, then instantly switch back to mode 0
    } else if (mode == 2) {
      addEntity(new Bomb(this, 10, 100, 0.25f, 1)).setPos(project(getDir()+180, getRadius()*1.5f).add(getPos()));
      mode = 0;
      t0 = t;
      reload();
    }
    return false;
  }
  
  // generate a random reload time
  private void reload() {
    tReload = 2 + lerp(-0.5f, 0.5f, (float)Math.random());
  }
  
  // rendering implements
  @Override
  public void renderMG() {
    super.renderMG();
    
    color c = getFlashedColor();
    
    fill(c);
    noStroke();
    
    beginShape();
    for (int i = 0; i < 5; i++) {
      float d = i/5f*360 + getDir();
      PVector pos = project(d, getRadius()).add(getPos());
      pos = camera.transpose(pos);
      vertex(pos);
    }
    endShape();
    
    drawGlow();
  }
  
  // when removed, make all bombs collidable
  @Override
  public void onRem() {
    super.onRem();
    for (Bomb b : bombs) {
      if (b == null) continue;
      b.setCollidable(true);
    }
  }
}
