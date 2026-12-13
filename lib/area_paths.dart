import 'package:acs_ui/requests.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('AreaPaths');

// Where each area is inside the building: its parent, and the path from the building to it.
// Used by the breadcrumbs of the header ("Building › Ground floor › Room 1") and by the
// favorite cards (the place that contains them).
// The tree of the building doesn't change while the server runs, so it is asked only once
// (get_tree), the first time it is needed. Singleton: AreaPaths.instance
class AreaPaths {
  static final AreaPaths instance = AreaPaths._();

  AreaPaths._();

  Future<Map<String, String?>>? _parents; // id of the area -> id of its parent (null: root)

  Future<Map<String, String?>> _load() async {
    final Map<String, dynamic> root = await getFullTree("building");
    final Map<String, String?> parents = <String, String?>{};

    void visit(Map<String, dynamic> node, String? parentId) {
      final String id = node['id'];
      parents[id] = parentId;
      for (final dynamic child in node['areas'] ?? <dynamic>[]) {
        visit(child as Map<String, dynamic>, id);
      }
    }

    visit(root, null);
    _logger.fine("Parents of the areas: $parents");
    return parents;
  }

  Future<Map<String, String?>> _getParents() async {
    _parents ??= _load();
    try {
      return await _parents!;
    } catch (e) {
      _parents = null; // try again the next time (e.g. the server was not running)
      rethrow;
    }
  }

  // ids from the building to the area, both included: ["building", "ground_floor", "room1"]
  Future<List<String>> pathTo(String areaId) async {
    final Map<String, String?> parents = await _getParents();
    final List<String> path = <String>[];
    String? current = areaId;
    while (current != null) {
      path.insert(0, current);
      current = parents[current];
    }
    return path;
  }

  // the area that contains it, null for the building or an unknown area
  Future<String?> parentOf(String areaId) async => (await _getParents())[areaId];
}
