// Pictures painted for the obstacles, shown on their cards:
// assets/images/obstacles/obstacle_«stage»_«number».png, numbered from 1 in
// the order the stage meets them. Obstacles without one keep their drawing.

/// How many obstacles of each painted stage have pictures.
const paintedObstacles = {
  1: 4,
  2: 4,
  3: 4,
  4: 4,
  5: 4,
  // The chronicle's chapters are counted from 101.
  101: 4,
  102: 4,
  103: 4,
  104: 4,
  105: 4,
  106: 4,
  107: 4,
  108: 4,
  109: 4,
  110: 4,
  111: 4,
  112: 4,
};

/// The picture of the obstacle that is step [step] (from 0) of [stage], or
/// null if it has none. A stage's obstacles come before its battle.
String? obstaclePainting(int stage, int step) {
  if (step < 0 || step >= (paintedObstacles[stage] ?? 0)) return null;
  return 'assets/images/obstacles/obstacle_${stage}_${step + 1}.png';
}
