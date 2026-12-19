import 'package:acs_ui/state/sim_time.dart';
import 'package:acs_ui/state/users.dart';
import 'package:acs_ui/data/utils.dart';
import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'dart:convert' as convert;
import 'tree.dart';

final Logger _logger = Logger('Requests');

//different types of requests, to exchange information with the backend

// address of the ACU web server (acs_students). By default the server of this computer; to use
// another one, e.g. the server published with ngrok, run or build the app with
//   flutter run --dart-define=ACU_URL=https://<domain>.ngrok-free.dev
const String _acuUrl = String.fromEnvironment('ACU_URL', defaultValue: "http://localhost:8080");
final String baseUrl =
    _acuUrl.endsWith('/') ? _acuUrl.substring(0, _acuUrl.length - 1) : _acuUrl;

// ngrok (free plan) answers browsers with a warning page instead of the JSON, unless the request
// has this header. Only sent to ngrok: in a browser any extra header makes it ask the server first
// with OPTIONS (CORS preflight), which the server answers (WebServer.makePreflightAnswer)
final Map<String, String> _headers = baseUrl.contains('ngrok')
    ? const <String, String>{'ngrok-skip-browser-warning': '1'}
    : const <String, String>{};

// credential of the user chosen in ScreenUsers (users.dart), Ana (admin) by default
String get credential => CurrentUser.instance.user.credential;

//gets the building structure
Future<Tree> getTree(String areaId) async {
  Uri uri = Uri.parse("$baseUrl/get_children?$areaId");
  final response = await http.get(uri, headers: _headers);
  // response is NOT a Future because of await
  if (response.statusCode == 200) {
    // fine: each time a screen loads or refreshes, only shown with Level.FINE (see main.dart)
    _logger.fine("$uri -> ${response.statusCode} ${response.body}");
    // If the server did return a 200 OK response, then parse the JSON.
    Map<String, dynamic> decoded = convert.jsonDecode(response.body);
    return Tree(decoded);
  } else {
    // If the server did not return a 200 OK response, then throw an exception.
    _logger.warning("$uri -> ${response.statusCode}");
    throw Exception('failed to get answer to request $uri');
  }
}

// returns the answer of the server for the door: authorized, done, actionError, reasons...
// sends action for a given door
Future<Map<String, dynamic>> sendAction(String action, String doorId) async{
  // real date and time, or the simulated one (sim_time.dart)
  DateTime date = SimulatedTime.instance.now();
  TimeOfDay time = TimeOfDay.fromDateTime(date);
  late String datetime = Utils.formattedDateTime(date, time);
  Uri uri = Uri.parse(
    "$baseUrl/reader?credential=$credential"
        "&action=$action&datetime=$datetime&doorId=$doorId",
  );
  final response = await http.get(uri, headers: _headers);
  // response is NOT a Future because of await
  if (response.statusCode == 200) {
  _logger.info("$uri -> ${response.body}");
  // If the server did return a 200 OK response, then parse the JSON.
  return convert.jsonDecode(response.body);
  } else {
  // If the server did not return a 200 OK response, then throw an exception.
  _logger.warning("$uri -> ${response.statusCode}");
  throw Exception('failed to get answer to request $uri');
  }
}

// the whole tree below an area, all the levels with their doors (get_tree). Used by the search
Future<Map<String, dynamic>> getFullTree(String areaId) async {
  final Uri uri = Uri.parse("$baseUrl/get_tree?$areaId");
  final response = await http.get(uri, headers: _headers);
  if (response.statusCode == 200) {
    _logger.fine("$uri -> ${response.statusCode}");
    return convert.jsonDecode(response.body);
  } else {
    _logger.warning("$uri -> ${response.statusCode}");
    throw Exception('failed to get answer to request $uri');
  }
}

// all the doors inside an area (recursively), with their state and their space (get_doors)
Future<List<AreaDoor>> getAreaDoors(String areaId) async {
  final Uri uri = Uri.parse("$baseUrl/get_doors?$areaId");
  final response = await http.get(uri, headers: _headers);
  if (response.statusCode == 200) {
    _logger.fine("$uri -> ${response.body}");
    final Map<String, dynamic> decoded = convert.jsonDecode(response.body);
    return <AreaDoor>[
      for (final dynamic d in decoded['doors'])
        AreaDoor(d['id'], d['state'], d['closed'], d['space'], from: d['from'], to: d['to']),
    ];
  } else {
    _logger.warning("$uri -> ${response.statusCode}");
    throw Exception('failed to get answer to request $uri');
  }
}

// returns the answer of the server for the area, with one answer per door in requestsDoors.
// doorIds: only these doors of the area, null for all of them
Future<Map<String, dynamic>> sendActionArea(String action, String areaId,
    {List<String>? doorIds}) async{
  // real date and time, or the simulated one (sim_time.dart)
  DateTime date = SimulatedTime.instance.now();
  TimeOfDay time = TimeOfDay.fromDateTime(date);
  late String datetime = Utils.formattedDateTime(date, time);
  Uri uri = Uri.parse(
    "$baseUrl/area?credential=$credential"
        "&action=$action&datetime=$datetime&areaId=$areaId"
        "${doorIds == null ? '' : '&doors=${doorIds.join(',')}'}",
  );
  final response = await http.get(uri, headers: _headers);
  // response is NOT a Future because of await
  if (response.statusCode == 200) {
    _logger.info("$uri -> ${response.body}");
    // If the server did return a 200 OK response, then parse the JSON.
    return convert.jsonDecode(response.body);
  } else {
    // If the server did not return a 200 OK response, then throw an exception.
    _logger.warning("$uri -> ${response.statusCode}");
    throw Exception('failed to get answer to request $uri');
  }
}