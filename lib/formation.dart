part of 'main.dart';

// The painter, hit areas and spacing use the same fraction of the board width.
// Repeated wave rewards can take a full roster beyond the old 69-unit ceiling.
double _allyExtent(int count) => count > 90 ? .060 : count > 30 ? .072
    : count > 18 ? .083 : count > 10 ? .096 : .115;

const _yardCenter = Offset(.5, .464);
const _yardWidth = .316;
const _yardHeight = .237;
const _heroClearance = .084;
// Centers stay at least 50% of the sprite width apart, allowing 50% overlap.
const _spacing = .50;

Offset _clampToFriendlyZone(Offset p) {
  final d = p - _yardCenter;
  final length = d.dx.abs() / _yardWidth + d.dy.abs() / _yardHeight;
  final inside = length <= 1 ? p : _yardCenter + d / length;
  final delta = inside - heroSpot;
  if (delta.distanceSquared >= _heroClearance * _heroClearance) return inside;
  // Slide along the lower arc of the fixed hero instead of displacing it.
  final y = math.sqrt(_heroClearance * _heroClearance - delta.dx * delta.dx);
  return Offset(inside.dx, heroSpot.dy + y);
}

// Resolve on a copy. A blocked drag never commits a partially separated group.
bool _separateAllies(List<Defender> units, {({int index, Offset target})? drag}) {
  final gap = _allyExtent(units.length) * _spacing;
  final points = [for (final unit in units) unit.position];
  if (drag != null) points[drag.index] = _clampToFriendlyZone(drag.target);
  for (var pass = 0; pass < 24; pass++) {
    var clear = true;
    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        final delta = points[j] - points[i];
        if (delta.distanceSquared >= gap * gap) continue;
        clear = false;
        final distance = delta.distance;
        final direction = distance > 0 ? delta / distance : const Offset(1, 0);
        // A subpixel margin lets chains of contacts settle in finite passes.
        final push = direction * (gap - distance + .0003);
        // Keep the grabbed unit under the finger unless a wall blocks the push.
        if (pass < 8 && i == drag?.index) {
          points[j] = _clampToFriendlyZone(points[j] + push);
        } else if (pass < 8 && j == drag?.index) {
          points[i] = _clampToFriendlyZone(points[i] - push);
        } else {
          points[i] = _clampToFriendlyZone(points[i] - push / 2);
          points[j] = _clampToFriendlyZone(points[j] + push / 2);
        }
      }
    }
    if (clear) {
      for (var i = 0; i < units.length; i++) {
        units[i].position = points[i];
      }
      return true;
    }
  }
  return false;
}

void _settleAfterPlacement(List<Defender> units) {
  if (_separateAllies(units)) return;
  // A merge can enlarge every sprite at once. Only if the local pushes jam,
  // use the nearest free grid points in the yard, keeping roster order intact.
  final step = _allyExtent(units.length) * _spacing + .0003;
  final cols = (_yardWidth / step).floor();
  final rows = (_yardHeight / step).floor();
  final slots = <Offset>[];
  for (var x = -cols; x <= cols; x++) {
    for (var y = -rows; y <= rows; y++) {
      final p = _yardCenter + Offset(x * step, y * step);
      if (_clampToFriendlyZone(p) == p) slots.add(p);
    }
  }
  // Preserve existing positions whenever there are enough slots left for
  // every remaining ally, even if all of them still need to be relocated.
  final placed = <Offset>[];
  for (final unit in units) {
    bool tooClose(Offset p) => (p - unit.position).distanceSquared < step * step;
    if (!placed.any(tooClose) &&
        slots.length - slots.where(tooClose).length >= units.length - placed.length - 1) {
      slots.removeWhere(tooClose);
      placed.add(unit.position);
      continue;
    }
    var nearest = 0;
    for (var i = 1; i < slots.length; i++) {
      if ((slots[i] - unit.position).distanceSquared <
          (slots[nearest] - unit.position).distanceSquared) nearest = i;
    }
    unit.position = slots.removeAt(nearest);
    placed.add(unit.position);
  }
}
