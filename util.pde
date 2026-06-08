// utility functions for easy use

// function for calculating heading angle from the vector position FROM to the vector position TO
// this first function is the PVector macro of the second one
float toward(PVector from, PVector to) { return toward(from.x, from.y, to.x, to.y); }
// this uses atan2 to calculate angle (in degrees)
float toward(float fx, float fy, float tx, float ty) { return (float)Math.atan2(ty-fy, tx-fx) * 180/PI; }

// calculates the smallest angle NECESSARY to rotate d1 to d2
// for example:
// if d1 = 0°, d2 = 90°, then it would return 90°
// if d1 = 90°, d2 = 0°, then it would return -90°
// if d1 = 15°, d2 = 345°, then it would return -30°, not 330°, because rotating backwards 30° is faster than rotating forwards 330°
float angleRel(float d1, float d2) {
  // normalizes directions to be in the range [0, 360)
  d1 = ((d1%360)+360)%360;
  d2 = ((d2%360)+360)%360;
  // normalizes angle difference
  float rel = (((d2-d1)%360)+360)%360;
  if (rel > 180) rel -= 360;
  return rel;
}

// gets current system time in seconds (converted from milliseconds for precision)
float time() { return millis()/1000f; }

// generates flash color from a source color and a inter/lerp variable
// if the lerp = 1, then it is flashing wildy, meaning the return color would oscillate between white (255) and some alternate color (alt)
// if the lerp = 0, then it is not flashing at all, meaning the return color would be equivalent to source
// values between 0 and 1 are smoothly interpolated using lerp
color getFlashColor(color source, float lerp, color alt) {
  lerp = Math.min(1, Math.max(-1, lerp));
  return lerpColor(source, (lerp < 0) ? lerpColor(color(255), alt, (float)Math.pow((time()*20)%1, 2)) : color(255), Math.abs(lerp));
}
// macro for previous function with the alternate color being default white (255)
color getFlashColor(color source, float lerp) { return getFlashColor(source, lerp, color(255)); }

// returns a vector that is a projection a certain distance (mag) in the direction (dir) relative to +x axis
PVector project(float dir, float mag) {
  // trig only works in radians
  dir *= PI/180;
  return new PVector(mag*cos(dir), mag*sin(dir));
}
// macro for previous function with magnitude being 1 by default
PVector project(float dir) { return project(dir, 1); }

// easing functions taken from https://easings.net/
float easeIn(float t) { return 1-cos((t*PI)/2); }
float easeOut(float t) { return sin((t*PI)/2); }
float easeInOut(float t) { return (1-cos(t*PI))/2; }

// given a normal and an incoming vector, generate the reflected vector, without modifying input vectors
// taken from https://math.stackexchange.com/questions/13261/how-to-get-a-reflection-vector
PVector getReflected(PVector n, PVector in) {
  // n needs to be normalized i think
  n = n.copy().normalize();
  in = in.copy();
  return PVector.sub(in, PVector.mult(n, 2*in.dot(n)));
}
// macro for previous function, except inputs and output are all angles relative to +x instead of vectors
float getReflectedAngle(float n, float in) {
  return getReflected(project(n), project(in)).heading() * 180/PI;
}

// macros for processing functions that DONT SUPPORT PVectors for some random reason
// i really dont like that they didnt write these themselves...
// bad library designers - create a vector class and refuse to use them in their own code...

void arc(PVector pos, PVector size, float start, float stop, int mode) { arc(pos.x, pos.y, size.x, size.y, start, stop, mode); }
void arc(PVector pos, float c, float d, float start, float stop, int mode) { arc(pos.x, pos.y, c, d, start, stop, mode); }
void arc(float a, float b, PVector size, float start, float stop, int mode) { arc(a, b, size.x, size.y, start, stop, mode); }
void arc(PVector pos, PVector size, float start, float stop) { arc(pos.x, pos.y, size.x, size.y, start, stop); }
void arc(PVector pos, float c, float d, float start, float stop) { arc(pos.x, pos.y, c, d, start, stop); }
void arc(float a, float b, PVector size, float start, float stop) { arc(a, b, size.x, size.y, start, stop); }

void circle(PVector pos, float extent) { circle(pos.x, pos.y, extent); }

void ellipse(PVector pos, PVector size) { ellipse(pos.x, pos.y, size.x, size.y); }
void ellipse(PVector pos, float c, float d) { ellipse(pos.x, pos.y, c, d); }
void ellipse(float a, float b, PVector size) { ellipse(a, b, size.x, size.y); }

void line(PVector pos1, PVector pos2) { line(pos1.x, pos1.y, pos2.x, pos2.y); }
void line(PVector pos, float x, float y) { line(pos.x, pos.y, x, y); }
void line(float x, float y, PVector pos) { line(x, y, pos.x, pos.y); }

void point(PVector pos) { point(pos.x, pos.y); }

// vvvv
void quad(PVector a, PVector b, PVector c, PVector d) { quad(a.x, a.y, b.x, b.y, c.x, c.y, d.x, d.y); }
// vvv_
void quad(PVector a, PVector b, PVector c, float dx, float dy) { quad(a.x, a.y, b.x, b.y, c.x, c.y, dx, dy); }
// vv_v
void quad(PVector a, PVector b, float cx, float cy, PVector d) { quad(a.x, a.y, b.x, b.y, cx, cy, d.x, d.y); }
// v_vv
void quad(PVector a, float bx, float by, PVector c, PVector d) { quad(a.x, a.y, bx, by, c.x, c.y, d.x, d.y); }
// _vvv
void quad(float ax, float ay, PVector b, PVector c, PVector d) { quad(ax, ay, b.x, b.y, c.x, c.y, d.x, d.y); }
// vv__
void quad(PVector a, PVector b, float cx, float cy, float dx, float dy) { quad(a.x, a.y, b.x, b.y, cx, cy, dx, dy); }
// v__v
void quad(PVector a, float bx, float by, float cx, float cy, PVector d) { quad(a.x, a.y, bx, by, cx, cy, d.x, d.y); }
// __vv
void quad(float ax, float ay, float bx, float by, PVector c, PVector d) { quad(ax, ay, bx, by, c.x, c.y, d.x, d.y); }
// v_v_
void quad(PVector a, float bx, float by, PVector c, float dx, float dy) { quad(a.x, a.y, bx, by, c.x, c.y, dx, dy); }
// _v_v
void quad(float ax, float ay, PVector b, float cx, float cy, PVector d) { quad(ax, ay, b.x, b.y, cx, cy, d.x, d.y); }
// v___
void quad(PVector a, float bx, float by, float cx, float cy, float dx, float dy) { quad(a.x, a.y, bx, by, cx, cy, dx, dy); }
// _v__
void quad(float ax, float ay, PVector b, float cx, float cy, float dx, float dy) { quad(ax, ay, b.x, b.y, cx, cy, dx, dy); }
// __v_
void quad(float ax, float ay, float bx, float by, PVector c, float dx, float dy) { quad(ax, ay, bx, by, c.x, c.y, dx, dy); }
// ___v
void quad(float ax, float ay, float bx, float by, float cx, float cy, PVector d) { quad(ax, ay, bx, by, cx, cy, d.x, d.y); }

void rect(PVector pos, PVector size) { rect(pos.x, pos.y, size.x, size.y); }
void rect(PVector pos, float w, float h) { rect(pos.x, pos.y, w, h); }
void rect(float x, float y, PVector size) { rect(x, y, size.x, size.y); }
void rect(PVector pos, PVector size, float r) { rect(pos.x, pos.y, size.x, size.y, r); }
void rect(PVector pos, float w, float h, float r) { rect(pos.x, pos.y, w, h, r); }
void rect(float x, float y, PVector size, float r) { rect(x, y, size.x, size.y, r); }
void rect(PVector pos, PVector size, float r1, float r2, float r3, float r4) { rect(pos.x, pos.y, size.x, size.y, r1, r2, r3, r4); }
void rect(PVector pos, float w, float h, float r1, float r2, float r3, float r4) { rect(pos.x, pos.y, w, h, r1, r2, r3, r4); }
void rect(float x, float y, PVector size, float r1, float r2, float r3, float r4) { rect(x, y, size.x, size.y, r1, r2, r3, r4); }

void square(PVector pos, float extent) { square(pos.x, pos.y, extent); }

void triangle(PVector a, PVector b, PVector c) { triangle(a.x, a.y, b.x, b.y, c.x, c.y); }
void triangle(PVector a, PVector b, float cx, float cy) { triangle(a.x, a.y, b.x, b.y, cx, cy); }
void triangle(PVector a, float bx, float by, PVector c) { triangle(a.x, a.y, bx, by, c.x, c.y); }
void triangle(float ax, float ay, PVector b, PVector c) { triangle(ax, ay, b.x, b.y, c.x, c.y); }
void triangle(PVector a, float bx, float by, float cx, float cy) { triangle(a.x, a.y, bx, by, cx, cy); }
void triangle(float ax, float ay, PVector b, float cx, float cy) { triangle(ax, ay, b.x, b.y, cx, cy); }
void triangle(float ax, float ay, float bx, float by, PVector c) { triangle(ax, ay, bx, by, c.x, c.y); }

void text(char c, PVector pos) { text(c, pos.x, pos.y); }
void text(String str, PVector pos) { text(str, pos.x, pos.y); }
void text(char[] chars, int start, int stop, PVector pos) { text(chars, start, stop, pos.x, pos.y); }
void text(String str, PVector pos1, PVector pos2) { text(str, pos1.x, pos1.y, pos2.x, pos2.y); }
void text(float num, PVector pos) { text(num, pos.x, pos.y); }

void bezierVertex(PVector pos2, PVector pos3, PVector pos4) { bezierVertex(pos2.x, pos2.y, pos3.x, pos3.y, pos4.x, pos4.y); }
void bezierVertex(PVector pos2, PVector pos3, float x4, float y4) { bezierVertex(pos2.x, pos2.y, pos3.x, pos3.y, x4, y4); }
void bezierVertex(PVector pos2, float x3, float y3, PVector pos4) { bezierVertex(pos2.x, pos2.y, x3, y3, pos4.x, pos4.y); }
void bezierVertex(float x2, float y2, PVector pos3, PVector pos4) { bezierVertex(x2, y2, pos3.x, pos3.y, pos4.x, pos4.y); }
void bezierVertex(PVector pos2, float x3, float y3, float x4, float y4) { bezierVertex(pos2.x, pos2.y, x3, y3, x4, y4); }
void bezierVertex(float x2, float y2, PVector pos3, float x4, float y4) { bezierVertex(x2, y2, pos3.x, pos3.y, x4, y4); }
void bezierVertex(float x2, float y2, float x3, float y3, PVector pos4) { bezierVertex(x2, y2, x3, y3, pos4.x, pos4.y); }

void curveVertex(PVector pos) { curveVertex(pos.x, pos.y); }

void quadraticVertex(PVector c, PVector pos) { quadraticVertex(c.x, c.y, pos.x, pos.y); }
void quadraticVertex(PVector c, float x, float y) { quadraticVertex(c.x, c.y, x, y); }
void quadraticVertex(float cx, float cy, PVector pos) { quadraticVertex(cx, cy, pos.x, pos.y); }

void vertex(PVector pos) { vertex(pos.x, pos.y); }
void vertex(PVector pos, float u, float v) { vertex(pos.x, pos.y, u, v); }
