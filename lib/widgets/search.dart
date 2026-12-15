import 'package:acs_ui/state/favorites.dart';
import 'package:acs_ui/settings/l10n.dart';
import 'package:acs_ui/state/names.dart';
import 'package:acs_ui/data/requests.dart';
import 'package:acs_ui/screens/screen_partition.dart';
import 'package:acs_ui/screens/screen_space.dart';
import 'package:acs_ui/widgets/state_labels.dart';
import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('Search');

// Search of areas and doors by name, from the search button of the AppBar.
// When it's opened, the whole building is asked to the server once (get_tree) and turned
// into a flat list of SearchItem. Then each letter typed filters that list, without more
// requests. It searches the shown name (custom or translated) and the id, ignoring case
// and accents. Tapping a result opens its screen (a door opens the screen of its space)

// An area or a door of the building, as found by the search
class SearchItem {
  final String kind; // kindPartition, kindSpace or kindDoor (favorites.dart)
  final String id;
  final String? parentId; // area that contains it: its partition, or its space for doors
  final String state;
  final bool closed; // only for doors

  const SearchItem(this.kind, this.id, this.parentId, this.state, {this.closed = true});
}

// the whole building as a flat list: partitions, spaces and the doors of each space
Future<List<SearchItem>> loadSearchItems() async {
  final Map<String, dynamic> root = await getFullTree("building");
  final List<SearchItem> items = <SearchItem>[];

  void visit(Map<String, dynamic> node, String? parentId) {
    final String id = node['id'];
    final String state = node['state'] ?? "no_doors";
    if (node['class'] == "partition") {
      items.add(SearchItem(kindPartition, id, parentId, state));
      for (final dynamic child in node['areas'] ?? <dynamic>[]) {
        visit(child as Map<String, dynamic>, id);
      }
    } else if (node['class'] == "space") {
      items.add(SearchItem(kindSpace, id, parentId, state));
      for (final dynamic door in node['access_doors'] ?? <dynamic>[]) {
        items.add(SearchItem(kindDoor, door['id'], id, door['state'],
            closed: door['closed']));
      }
    }
  }

  visit(root, null);
  return items;
}

// lower case and without accents, so "sotano" finds "Sótano" and "ground floor" finds
// "ground_floor"
String _normalize(String text) {
  const Map<String, String> replacements = {
    'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a',
    'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
    'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
    'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
    'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
    'ç': 'c', 'ñ': 'n', '·': '', '_': ' ',
  };
  final StringBuffer buffer = StringBuffer();
  for (final String char in text.toLowerCase().split('')) {
    buffer.write(replacements[char] ?? char);
  }
  return buffer.toString();
}

// Search screen of Flutter (showSearch): text field in the AppBar and the results below
class AcsSearchDelegate extends SearchDelegate<void> {
  // asked once, when the search is opened
  final Future<List<SearchItem>> _items = loadSearchItems();

  AcsSearchDelegate({required String hint}) : super(searchFieldLabel: hint);

  @override
  List<Widget> buildActions(BuildContext context) => <Widget>[
        if (query.isNotEmpty)
          IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
      ];

  @override
  Widget buildLeading(BuildContext context) =>
      BackButton(onPressed: () => close(context, null));

  // the results are updated with each letter, so both show the same
  @override
  Widget buildResults(BuildContext context) => _results(context);

  @override
  Widget buildSuggestions(BuildContext context) => _results(context);

  Widget _results(BuildContext context) {
    return FutureBuilder<List<SearchItem>>(
      future: _items,
      builder: (BuildContext context, AsyncSnapshot<List<SearchItem>> snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text(tr(context, 'search.error')));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final String text = _normalize(query.trim());
        // with nothing typed, everything: it works as an index of the building
        final List<SearchItem> found = <SearchItem>[
          for (final SearchItem item in snapshot.data!)
            if (text.isEmpty || _matches(context, item, text)) item,
        ];
        if (found.isEmpty) {
          return Center(child: Text(tr(context, 'search.none')));
        }
        return ListView.separated(
          itemCount: found.length,
          itemBuilder: (BuildContext context, int i) => _tile(context, found[i]),
          separatorBuilder: (BuildContext context, int i) => const Divider(height: 1),
        );
      },
    );
  }

  String _nameKind(SearchItem item) => item.kind == kindDoor ? nameDoor : nameArea;

  // the shown name (custom or translated) or the id contains the text
  bool _matches(BuildContext context, SearchItem item, String text) {
    return _normalize(placeName(context, _nameKind(item), item.id)).contains(text) ||
        _normalize(item.id).contains(text);
  }

  Widget _tile(BuildContext context, SearchItem item) {
    return ListTile(
      leading: KindIcon(item.kind), // the kind as an icon, not as a word before the name
      title: Text(placeName(context, _nameKind(item), item.id)),
      // where it is and its state (the state when the search was opened)
      subtitle: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          if (item.parentId != null)
            Text(placeName(context, nameArea, item.parentId!),
                style: const TextStyle(fontSize: 14)),
          StateChip(
              item.kind == kindDoor
                  ? doorStyle(item.state, item.closed)
                  : areaStyle(item.state),
              compact: true),
        ],
      ),
      onTap: () {
        final Widget screen = item.kind == kindPartition
            ? ScreenPartition(id: item.id)
            : ScreenSpace(id: item.kind == kindDoor ? item.parentId! : item.id);
        final NavigatorState navigator = Navigator.of(context);
        _logger.info("Search: open ${item.kind} ${item.id}");
        close(context, null); // close the search, then open the screen
        navigator.push(MaterialPageRoute<void>(builder: (BuildContext context) => screen));
      },
    );
  }
}

void _openSearch(BuildContext context) => showSearch<void>(
    context: context, delegate: AcsSearchDelegate(hint: tr(context, 'search.hint')));

// Magnifying glass of the header that opens the search, in all the screens but the home one
class SearchButton extends StatelessWidget {
  const SearchButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.search),
      tooltip: tr(context, 'search.hint'),
      onPressed: () => _openSearch(context),
    );
  }
}

// Search bar of the header of the home screen: a pill that looks like a text field and opens
// the search when tapped
class SearchBarButton extends StatelessWidget {
  const SearchBarButton({super.key});

  @override
  Widget build(BuildContext context) {
    const Color onHeader = Color(0xFFFFFFFF);
    return Material(
      color: onHeader.withAlpha(38), // translucent white on the black header
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openSearch(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              const Icon(Icons.search, color: onHeader),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr(context, 'search.hint'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: onHeader.withAlpha(200)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
