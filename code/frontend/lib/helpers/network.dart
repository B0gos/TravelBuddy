# Handles making network calls

import 'package:http/http.dart' as http;

Future<http.Response> fetchAll() {
  return http.get(Uri.parse('http://localhost:3000/api/getAll'));
}

Future<http.Response> fetchItinerary() {
  return http.get(Uri.parse('http://localhost:3000/api/getItinerary'));
}


