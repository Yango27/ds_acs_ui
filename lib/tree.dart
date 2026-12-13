import 'package:logging/logging.dart';

final Logger _logger = Logger('Tree');

abstract class Area{
  late String id;
  late List<dynamic> children;
  // summary of the doors inside, computed by the server:
  // propped, open, locked, unlocked, partial or no_doors
  late String state;
  // how many doors there are inside the area and how many are locked, computed by the server
  late int doorsTotal;
  late int doorsLocked;
  Area(this.id, this.children,
      {this.state = "no_doors", this.doorsTotal = 0, this.doorsLocked = 0});
}

class Partition extends Area {
  Partition(super.id, List<Area> super.children,
      {super.state, super.doorsTotal, super.doorsLocked});
}

class Space extends Area {
  Space(super.id, List<Door> super.children,
      {super.state, super.doorsTotal, super.doorsLocked});
}

class Door {
  late String id;
  late bool closed;
  late String state;
  // the two areas that the door connects (e.g. exterior and parking), null if the server
  // doesn't send them
  String? from;
  String? to;
  Door({required this.id, this.state="unlocked", this.closed=true, this.from, this.to});
}

// A propped door inside the area of a tree, sent by the server in the field 'propped_doors'
class ProppedDoor {
  final String id;
  final String spaceId; // space where the door is, the screen to navigate to

  const ProppedDoor(this.id, this.spaceId);
}

// A door inside an area together with the space where it is, sent by the server in get_doors.
// Used to choose which doors of an area a lock / unlock of the whole area affects
class AreaDoor {
  final String id;
  final String state;
  final bool closed;
  final String spaceId;
  // the two areas that the door connects, null if the server doesn't send them
  final String? from;
  final String? to;

  const AreaDoor(this.id, this.state, this.closed, this.spaceId, {this.from, this.to});
}

// at the moment this class seems unnecessary but later we will extend it
class Tree {
  late Area root;
  // propped doors inside root and its sub areas, empty if there is none (see propped_banner)
  final List<ProppedDoor> proppedDoors = <ProppedDoor>[];

  Tree(Map<String, dynamic> dec) {
    // 1 level tree, root and children only, root is either Partition or Space.
    // If Partition children are Partition or Space, that is, Area. If root
    // is a Space, children are Door.
    // There is a JSON field 'class' that tells the type of Area.
    if (dec['class'] == "partition") {
      List<Area> children = <Area>[]; // is growable
      for (Map<String, dynamic> area in dec['areas']) {
        if (area['class'] == "partition") {
          children.add(Partition(area['id'], <Area>[],
              state: area['state'] ?? "no_doors",
              doorsTotal: area['doors_total'] ?? 0,
              doorsLocked: area['doors_locked'] ?? 0));
        } else if (area['class'] == "space") {
          children.add(Space(area['id'], <Door>[],
              state: area['state'] ?? "no_doors",
              doorsTotal: area['doors_total'] ?? 0,
              doorsLocked: area['doors_locked'] ?? 0));
        } else {
          _logger.warning("Unknown class of area: ${area['class']}");
          assert(false);
        }
      }
      root = Partition(dec['id'], children,
          state: dec['state'] ?? "no_doors",
          doorsTotal: dec['doors_total'] ?? 0,
          doorsLocked: dec['doors_locked'] ?? 0);
    } else if (dec['class'] == "space") {
      List<Door> children = <Door>[];
      for (Map<String, dynamic> d in dec['access_doors']) {
        children.add(Door(
            id: d['id'], state: d['state'], closed: d['closed'], from: d['from'], to: d['to']));
      }
      root = Space(dec['id'], children,
          state: dec['state'] ?? "no_doors",
          doorsTotal: dec['doors_total'] ?? 0,
          doorsLocked: dec['doors_locked'] ?? 0);
    } else {
      _logger.warning("Unknown class of area: ${dec['class']}");
      assert(false);
    }
    for (final dynamic d in (dec['propped_doors'] as List<dynamic>?) ?? <dynamic>[]) {
      proppedDoors.add(ProppedDoor(d['id'], d['space']));
    }
  }
}