export 'local_io_bridge_io.dart'
    if (dart.library.js_interop) 'local_io_bridge_web.dart'
    if (dart.library.html) 'local_io_bridge_web.dart';
