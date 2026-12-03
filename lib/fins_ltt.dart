/// A Dart library for communicating with Omron PLCs using the FINS protocol.
/// Supports UDP communication, word and bit access, data conversion,
/// automatic polling and retry handling.
library;

export 'src/core/errors.dart';
export 'src/core/memory_area.dart';
export 'src/core/word_order.dart';
export 'src/core/codecs.dart';
export 'src/transport/fins_udp_client.dart';
export 'src/core/fins_debug.dart';
export 'src/core/fins_bit_utils.dart';
