// camera controller

public class Camera extends Entity {
  private float scale;
  
  // almost every property of the camera has a goal and an actual, for smoother interpolation
  private final PVector goal;
  private float fov;
  private float fovGoal;
  // shaking has a magnitude and a direction
  private float shakeMag;
  private float shakeDir;
  
  public Camera(PVector goal, float fov) {
    super(goal, 0, 0, null);
    setCollidable(false);
    
    scale = 1;
    
    this.goal = new PVector();
    this.fov = 1;
    this.fovGoal = 1;
    shakeMag = 0;
    
    setGoal(goal);
    setFov(fov);
    setFovGoal(fov);
  }
  public Camera() { this(new PVector(0, 0), 1); }
  
  // global scaling of application
  public float getScale() { return scale; }
  public void setScale(float v) { scale = v; }
  
  // position goal
  public PVector getGoal() { return goal; }
  public void setGoal(PVector v) { goal.set(v); }
  public void setGoal(float x, float y) { goal.set(x, y); }
  public void setGoal(float v) { setGoal(v, v); }
  public float getGoalX() { return goal.x; }
  public void setGoalX(float v) { goal.x = v; }
  public float getGoalY() { return goal.y; }
  public void setGoalY(float v) { goal.y = v; }
  
  // fov actual/goal
  public float getFov() { return fov; }
  public void setFov(float v) { fov = Math.max(0, v); }
  public float getFovGoal() { return fovGoal; }
  public void setFovGoal(float v) { fovGoal = Math.max(0, v); }
  
  // shaking magnitude control
  public float getShake() { return shakeMag; }
  public void shake(float v) { shakeMag = Math.max(0, Math.max(shakeMag, v)); }
  public void shake() { shake(10); }
  // modify shake magnitude given distance
  public void shake(Entity e, float v) {
    float dist = getPos().dist(e.getPos());
    if (dist < 500);
    else if (dist < 1000) v *= 1 - (dist-500)/500;
    else return;
    shake(v);
  }
  public void shake(Entity e) { shake(e, 10); }
  
  // gets actual camera position (essentially camera position + shake offset)
  public PVector getActualPos() { return new PVector(getActualX(), getActualY()); }
  public float getActualX() {
    float angle = shakeDir * PI/180;
    return getX() + shakeMag*cos(angle);
  }
  public float getActualY() {
    float angle = shakeDir * PI/180;
    return getY() + shakeMag*sin(angle);
  }
  
  // custom behavior for cameras
  @Override
  public boolean update() {
    // cannot accelerate
    setVel(0);
    super.update();
    // shake magnitude decrement & shake direction randomization
    if (shakeMag < 0.1) shakeMag = 0;
    else {
      shakeMag *= 0.75f;
      shakeDir = 360 * (float)Math.random();
    }
    // moving towards goal
    move(
      (goal.x-getX())*0.2f,
      (goal.y-getY())*0.2f
    );
    // moving fov towards goal
    fov += (fovGoal-fov)*0.2f;
    return false;
  }
  
  // no rendering
  public void renderBG() {}
  public void renderMG() {}
  public void renderFG() {}
  
  // transpose weak means do not apply camera transformation, just screen-space transformation
  // aka: (0, 0) is center of the screen
  public PVector transposeWeak(float x, float y) { return new PVector(width/2 + x*scale, height/2 - y*scale); }
  public PVector transposeWeak(PVector v) { return transposeWeak(v.x, v.y); }
  public float transposeWeak(float v) { return v*scale; }
  
  // transpose means apply the full camera transformation, including screen-space
  // aka: (0, 0) is the center of the world, which must be translated by the camera's position
  public PVector transpose(float x, float y) { return transposeWeak((x-getActualX())/fov, (y-getActualY())/fov); }
  public PVector transpose(PVector v) { return transpose(v.x, v.y); }
  public float transpose(float v) { return transposeWeak(v/fov); }
  
  // untranspose weak is the backwards (inverse) of transpose weak
  public PVector untransposeWeak(float x, float y) { return new PVector((x-width/2) / scale, -(y-height/2) / scale); }
  public PVector untransposeWeak(PVector v) { return untransposeWeak(v.x, v.y); }
  public float untransposeWeak(float v) { return v/scale; }
  
  // untranspose is the backwards (inverse) of transpose
  public PVector untranspose(float x, float y) { return untransposeWeak(x, y).mult(fov).add(getActualX(), getActualY()); }
  public PVector untranspose(PVector v) { return untranspose(v.x, v.y); }
  public float untranspose(float v) { return untransposeWeak(v*fov); }
  
  // note: for the transpose/untranspose methods that take in JUST a float, that means lengths
  // for example, a 10px LENGTH in the game world could be 5px on the screen, etc
}
