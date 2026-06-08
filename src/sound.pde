// sound control
// i believe this isnt used

// store main file reference
final main M = this;

public class Sound extends Entity {
  // native processing sound file
  private final SoundFile sf;
  // start time
  private float t0;
  // wanted volume
  private float volume;
  
  public Sound(PVector pos, String name, float volume) {
    super(pos, 0, 0, null);
    
    sf = new SoundFile(M, name);
    
    this.volume = 0;
    
    setVolume(volume);
  }
  
  // get/set wanted volume
  public float getVolume() { return volume; }
  public void setVolume(float v) { volume = Math.min(1, Math.max(0, v)); }
  
  // update override
  @Override
  public boolean update() {
    super.update();
    float d = getPos().dist(camera.getPos());
    sf.amp(volume * (d > 500 ? 0 : d > 250 ? ((500-d)/250) : 1));
    float t = time();
    return (t-t0) > sf.duration();
  }
  
  // implementing of abstract methods (no content because no rendering)
  public void renderBG() {}
  public void renderMG() {}
  public void renderFG() {}
  
  // start sound upon add
  @Override
  public void onAdd() {
    super.onAdd();
    sf.cue(0);
    sf.play();
    t0 = time();
  }
  // stop sound upon removal
  @Override
  public void onRem() {
    super.onRem();
    sf.stop();
  }
}
