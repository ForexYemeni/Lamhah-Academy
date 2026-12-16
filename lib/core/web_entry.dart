// Web-entry bootstrap: conditional import so mobile/desktop builds compile
// a no-op stub while Flutter Web gets the path URL strategy + legacy-hash
// normalization required for public deep links (/verify?code=..., /download).
export 'web_entry_stub.dart'
    if (dart.library.html) 'web_entry_web.dart';
