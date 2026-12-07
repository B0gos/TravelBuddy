import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

Future<String?> readItineraryFile() async {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = '.json,application/json'
    ..hidden = true.toJS;
  final picked = Completer<web.File?>();
  input.onchange = ((web.Event _) {
    picked.complete(input.files?.item(0));
  }).toJS;
  input.oncancel = ((web.Event _) => picked.complete(null)).toJS;

  web.document.body!.appendChild(input);
  try {
    input.click();
    final file = await picked.future;
    if (file == null) return null;
    return (await file.text().toDart).toDart;
  } finally {
    input.onchange = null;
    input.oncancel = null;
    input.remove();
  }
}

void downloadItineraryFile(String json) {
  final blob = web.Blob(
    [json.toJS].toJS,
    web.BlobPropertyBag(type: 'application/json'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = 'travelbuddy-itinerary.json'
    ..hidden = true.toJS;
  try {
    web.document.body!.appendChild(anchor);
    anchor.click();
  } finally {
    anchor.remove();
    Timer(const Duration(seconds: 1), () => web.URL.revokeObjectURL(url));
  }
}
