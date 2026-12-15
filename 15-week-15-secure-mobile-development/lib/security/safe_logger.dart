import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import 'log_sanitizer.dart';

/// Logger yang hanya aktif pada debug dan selalu meredaksi data sensitif.
class SafeLogger {
  SafeLogger({
    this.name = 'secure_campus_notes',
    this.enabled = kDebugMode,
    this.sink,
  });

  final String name;
  final bool enabled;
  final void Function(String line)? sink;

  void info(String message, {Map<String, Object?>? fields}) {
    if (!enabled) {
      return;
    }

    final buffer = StringBuffer(LogSanitizer.sanitize(message));
    if (fields != null && fields.isNotEmpty) {
      final safeFields = fields.map(
        (key, value) =>
            MapEntry(key, LogSanitizer.sanitizeField(key, value?.toString())),
      );
      buffer.write(' $safeFields');
    }

    final line = buffer.toString();
    final output = sink;
    if (output != null) {
      output(line);
    } else {
      developer.log(line, name: name);
    }
  }
}
