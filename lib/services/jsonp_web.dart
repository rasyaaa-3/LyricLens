import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

int _seq = 0;

/// JSONP: iTunes Search API tidak mengirim header CORS, sehingga fetch/XHR dari browser
/// diblokir. Parameter `callback` yang didukung API-nya memungkinkan respons dimuat
/// lewat tag <script>, yang tidak terkena aturan CORS.
Future<dynamic> jsonpGet(Uri uri) {
  final completer = Completer<dynamic>();
  final name = '_lyriclensJsonp${_seq++}';
  final script = web.document.createElement('script') as web.HTMLScriptElement;
  Timer? timeout;

  void cleanup() {
    timeout?.cancel();
    script.remove();
    globalContext.setProperty(name.toJS, null);
  }

  globalContext.setProperty(
    name.toJS,
    ((JSAny? data) {
      if (completer.isCompleted) return;
      try {
        // Ubah objek JS jadi teks JSON, lalu decode seperti respons biasa.
        final json = globalContext.getProperty<JSObject>('JSON'.toJS);
        final text = json.callMethod<JSString>('stringify'.toJS, data).toDart;
        completer.complete(jsonDecode(text));
      } catch (e) {
        completer.completeError(e);
      } finally {
        cleanup();
      }
    }).toJS,
  );

  script.addEventListener(
    'error',
    ((web.Event _) {
      if (!completer.isCompleted) completer.completeError(Exception('jsonp-network'));
      cleanup();
    }).toJS,
  );

  timeout = Timer(const Duration(seconds: 12), () {
    if (!completer.isCompleted) completer.completeError(TimeoutException('jsonp timeout'));
    cleanup();
  });

  script.src =
      uri.replace(queryParameters: {...uri.queryParameters, 'callback': name}).toString();
  web.document.head!.appendChild(script);
  return completer.future;
}
