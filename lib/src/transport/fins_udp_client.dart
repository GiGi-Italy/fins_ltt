import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:math';

import 'package:fins_ltt/src/core/model_log_event.dart';

import '../core/codecs.dart';
import '../core/errors.dart';
import '../core/fins_frame.dart';
import '../core/memory_area.dart';
import '../core/word_order.dart';

/// UDP client for communicating with Omron PLCs using the FINS protocol.
/// Provides word and bit reading and writing, data conversion,
/// automatic polling and configurable retry handling.
class FinsUdpClient {
  /// IP address of the target PLC.
  final InternetAddress plcAddress;

  /// UDP port of the target PLC.
  final int plcPort;

  /// FINS network number.
  final int network;

  /// FINS node number of the local device.
  final int pcNode;

  /// FINS node number of the target PLC.
  final int plcNode;

  /// FINS unit number of the local device.
  final int pcUnit;

  /// FINS unit number of the target PLC.
  final int plcUnit;

// retry param, default set to automatic, setting can change with the following
  /// Enables automatic retry handling for read operations.
  final bool retryEnabled;

  /// Number of additional attempts after a failed read operation.
  final int retryCount;

  /// Delay in milliseconds between retry attempts.
  final int retryDelayMs;

  /// Enables detailed communication logging.
  final bool verboseMode;

  /// Optional callback for communication log events.
  final void Function(LogEvent event)? onLog;

  final RawDatagramSocket _socket;

  final Map<int, Completer<Uint8List>> _pending = {};

  int _sid = 0;
  bool _closed = false;

  late final StreamSubscription _subscription;

  FinsUdpClient._({
    required this.plcAddress,
    required this.plcPort,
    required this.network,
    required this.pcNode,
    required this.plcNode,
    required this.pcUnit,
    required this.plcUnit,
    required RawDatagramSocket socket,
    required this.retryEnabled,
    required this.retryCount,
    required this.retryDelayMs,
    required this.verboseMode,
    this.onLog,
  }) : _socket = socket {
    _subscription = _socket.listen(_onEvent);
  }

  /// Opens a local UDP socket and creates a FINS client.
  /// Configures PLC addressing, retry handling and verbose logging.
  /// The default PLC UDP port is 9600.
  static Future<FinsUdpClient> bind({
    required String plcHost,
    int plcPort = 9600,
    required int network,
    required int pcNode,
    required int plcNode,
    int pcUnit = 0,
    int plcUnit = 0,
    String localHost = '0.0.0.0',
    int localPort = 0,
    bool retryEnabled = true,
    int retryCount = 2,
    int retryDelayMs = 50,
    bool verboseMode = false,
    void Function(LogEvent event)? onLog,
  }) async {
    final socket = await RawDatagramSocket.bind(localHost, localPort);

    socket.readEventsEnabled = true;
    socket.writeEventsEnabled = false;

    return FinsUdpClient._(
      plcAddress: InternetAddress(plcHost),
      plcPort: plcPort,
      network: network,
      pcNode: pcNode,
      plcNode: plcNode,
      pcUnit: pcUnit,
      plcUnit: plcUnit,
      socket: socket,
      retryEnabled: retryEnabled,
      retryCount: retryCount,
      retryDelayMs: retryDelayMs,
      verboseMode: verboseMode,
      onLog: onLog,
    );
  }

  /// IP address of the local UDP socket.
  InternetAddress get localAddress => _socket.address;

  /// Port number of the local UDP socket.
  int get localPort => _socket.port;

  /// Closes the UDP socket and cancels pending requests.
  /// Calling this method multiple times is safe.
  Future<void> close() async {
    if (_closed) return;

    _closed = true;

    await _subscription.cancel();
    _socket.close();

    for (final c in _pending.values) {
      if (!c.isCompleted) {
        c.completeError(FinsTransportException('UDP socket closed'));
      }
    }

    _pending.clear();
  }

  void _verboseLog(
    String message,
  ) {
    if (!verboseMode) return;
    final event = LogEvent(
      timestamp: DateTime.now(),
      message: message,
    );
    onLog?.call(event);
  }

  void _onEvent(RawSocketEvent event) {
    if (_closed) return;

    if (event == RawSocketEvent.read) {
      final dg = _socket.receive();
      if (dg == null) return;

      if (dg.address.address != plcAddress.address || dg.port != plcPort) {
        return;
      }

      final resp = Uint8List.fromList(dg.data);

      if (resp.length < 10) return;

      final sid = resp[9] & 0xFF;

      final completer = _pending.remove(sid);

      if (completer == null) return;

      try {
        completer.complete(resp);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    }
  }

// ----------------------  Reading from PLC --------------------------------
  /// Reads consecutive unsigned 16-bit words from PLC memory.
  /// Large requests can be automatically split into smaller blocks.
  /// Set [maxWordsPerRequest] to zero to disable request splitting.
  /// The [timeout] applies to each communication attempt.
  Future<List<int>> readInt16({
    required FinsMemoryArea area,
    required int start,
    required int count,
    Duration timeout = const Duration(milliseconds: 300),
  }) async {
    final words = await readWords(
      area: area,
      start: start,
      count: count,
      timeout: timeout,
    );

    return FinsCodecs.wordsToInt16(words);
  }

  /// Reads consecutive signed 32-bit integers from PLC memory.
  /// Each value occupies two 16-bit words.
  /// The [order] parameter specifies the word order.
  /// The [count] parameter specifies the number of 32-bit values to read.
  Future<List<int>> readInt32({
    required FinsMemoryArea area,
    required int start,
    required int count,
    WordOrder order = WordOrder.normal,
    Duration timeout = const Duration(milliseconds: 300),
  }) async {
    final words = await readWords(
      area: area,
      start: start,
      count: count * 2,
      timeout: timeout,
    );

    return FinsCodecs.wordsToInt32(words, order: order);
  }

  /// Reads consecutive IEEE 754 32-bit floating-point values.
  /// Each value occupies two 16-bit words.
  /// The [order] parameter specifies the word order.
  /// The [count] parameter specifies the number of floating-point values.
  Future<List<double>> readFloat32({
    required FinsMemoryArea area,
    required int start,
    required int count,
    WordOrder order = WordOrder.normal,
    Duration timeout = const Duration(milliseconds: 300),
  }) async {
    final words = await readWords(
      area: area,
      start: start,
      count: count * 2,
      timeout: timeout,
    );

    return FinsCodecs.wordsToFloat32(words, order: order);
  }

  /// Reads consecutive unsigned 16-bit words from PLC memory.
  /// Large requests can be automatically split into smaller blocks.
  /// Set [maxWordsPerRequest] to zero to disable request splitting.
  /// The [timeout] applies to each communication attempt.
  Future<List<int>> readWords({
    required FinsMemoryArea area,
    required int start,
    required int count,
    Duration timeout = const Duration(milliseconds: 300),
    int maxWordsPerRequest = 100,
  }) async {
    if (!area.isWordArea) {
      throw ArgumentError('readBits requie a word area');
    }
    if (start < 0) {
      throw ArgumentError.value(
        start,
        'start',
        'must be greater than or equal to 0',
      );
    }
    if (count <= 0) {
      throw ArgumentError.value(
        count,
        'count',
        'must be greater than 0',
      );
    }

    if (maxWordsPerRequest < 0) {
      throw ArgumentError.value(
        maxWordsPerRequest,
        'maxWordsPerRequest',
        'must be greater than 0 to use it or 0 to disable it',
      );
    }
    if (maxWordsPerRequest == 0) {
      _verboseLog(
          '[Fins_LTT] chunk disabled by user... read all $count together');
    } else if (count > maxWordsPerRequest) {
      _verboseLog(
        '[Fins_LTT] readWords split request start=$start count=$count maxWordsPerRequest=$maxWordsPerRequest',
      );
    }
    final result = <int>[];
    int currentStart = start;
    int remaining = count;

    while (remaining > 0) {
      int chunkCount = count;
      if (maxWordsPerRequest > 0) {
        chunkCount =
            remaining > maxWordsPerRequest ? maxWordsPerRequest : remaining;
      }
      if (count > maxWordsPerRequest) {
        _verboseLog(
            '[Fins_LTT] readWords chunk start=$currentStart count=$chunkCount');
      }

      final bytes = await _readBytes(
        area: area,
        start: currentStart,
        count: chunkCount,
        timeout: timeout,
      );

      final words = FinsCodecs.bytesToWords(bytes, count: chunkCount);
      result.addAll(words);

      currentStart += chunkCount;
      remaining -= chunkCount;
    }

    return result;
  }

  Future<Uint8List> _readBytes({
    required FinsMemoryArea area,
    required int start,
    required int count,
    Duration timeout = const Duration(milliseconds: 300),
  }) async {
    int attempts = retryEnabled ? retryCount + 1 : 1;

    Object? lastError;

    for (int attempt = 0; attempt < attempts; attempt++) {
      _verboseLog('[Fins_LTT] retry:$attempt of $attempts');
      try {
        final result = await _readBytesOnce(
          area: area,
          start: start,
          count: count,
          timeout: timeout,
        );
        return result;
      } catch (e) {
        lastError = e;
        _verboseLog('[Fins_LTT] attempt:$attempt --- FAILED ❌:$e');
        if (attempt < attempts - 1) {
          await Future.delayed(Duration(milliseconds: retryDelayMs));
        }
      }
    }
    _verboseLog('\n[Fins_LTT]❌❌❌ all $attempts attempts fails ❌❌❌\n');
    throw lastError!;
  }

  Future<Uint8List> _readBytesOnce({
    required FinsMemoryArea area,
    required int start,
    required int count,
    required Duration timeout,
  }) async {
    _ensureOpen();

    final sid = _nextSid();

    final addr = FinsAddresses(
      network: network,
      pcNode: pcNode,
      plcNode: plcNode,
      pcUnit: pcUnit,
      plcUnit: plcUnit,
    );

    final frame = FinsFrame.buildMemoryAreaRead(
      area: area,
      addr: addr,
      startAddress: start,
      elementCount: count,
      sid: sid,
    );

    final completer = Completer<Uint8List>();

    _pending[sid] = completer;

    final sent = _socket.send(frame, plcAddress, plcPort);

    if (sent <= 0) {
      _pending.remove(sid);
      throw FinsTransportException('UDP send failed');
    }
/*     if (verboseMode)
      print(
          '[Fins_LTT] ⏱ waiting TIMEOUT ${timeout.inMilliseconds}ms for SID=$sid '); */
    final resp = await completer.future.timeout(
      timeout,
      onTimeout: () {
        _pending.remove(sid);
        throw FinsTimeoutException(sid: sid);
      },
    );

    return FinsFrame.parseMemoryAreaReadResponse(
      resp,
      wordCount: count,
    );
  }

  /// Periodically reads consecutive 16-bit words from PLC memory.
  /// Returns a stream of word lists.
  /// The polling interval is specified by [intervalMs].
  Stream<List<int>> autoPollingWords({
    required FinsMemoryArea area,
    required int start,
    required int count,
    required int intervalMs,
    int jitterMs = 0,
    Duration timeout = const Duration(seconds: 2),
  }) {
    return _autoPolling<List<int>>(
      intervalMs: intervalMs,
      jitterMs: jitterMs,
      reader: () => readWords(
        area: area,
        start: start,
        count: count,
        timeout: timeout,
      ),
    );
  }

  /// Periodically reads signed 16-bit integers from PLC memory.
  /// Returns a stream of integer lists.
  Stream<List<int>> autoPollingInt16({
    required FinsMemoryArea area,
    required int start,
    required int count,
    required int intervalMs,
    int jitterMs = 0,
    Duration timeout = const Duration(seconds: 2),
  }) {
    return _autoPolling<List<int>>(
      intervalMs: intervalMs,
      jitterMs: jitterMs,
      reader: () => readInt16(
        area: area,
        start: start,
        count: count,
        timeout: timeout,
      ),
    );
  }

  /// Periodically reads signed 32-bit integers from PLC memory.
  /// Returns a stream of integer lists using the specified word order.
  Stream<List<int>> autoPollingInt32({
    required FinsMemoryArea area,
    required int start,
    required int count,
    required int intervalMs,
    int jitterMs = 0,
    WordOrder order = WordOrder.normal,
    Duration timeout = const Duration(seconds: 2),
  }) {
    return _autoPolling<List<int>>(
      intervalMs: intervalMs,
      jitterMs: jitterMs,
      reader: () => readInt32(
        area: area,
        start: start,
        count: count,
        order: order,
        timeout: timeout,
      ),
    );
  }

  /// Periodically reads 32-bit floating-point values from PLC memory.
  /// Returns a stream of floating-point value lists.
  Stream<List<double>> autoPollingFloat32({
    required FinsMemoryArea area,
    required int start,
    required int count,
    required int intervalMs,
    int jitterMs = 0,
    WordOrder order = WordOrder.normal,
    Duration timeout = const Duration(seconds: 2),
  }) {
    return _autoPolling<List<double>>(
      intervalMs: intervalMs,
      jitterMs: jitterMs,
      reader: () => readFloat32(
        area: area,
        start: start,
        count: count,
        order: order,
        timeout: timeout,
      ),
    );
  }

  Stream<T> _autoPolling<T>({
    required Future<T> Function() reader,
    required int intervalMs,
    int jitterMs = 0,
  }) {
    final controller = StreamController<T>();
    final random = Random();

    Timer? timer;
    bool busy = false;
    bool cancelled = false;

    int computeNextDelayMs() {
      if (jitterMs <= 0) return intervalMs;

      final variation = random.nextInt(jitterMs * 2 + 1) - jitterMs;
      final next = intervalMs + variation;
      return next <= 0 ? 1 : next;
    }

    Future<void> tick() async {
      if (_closed || cancelled) return;
      if (busy) return;

      busy = true;

      try {
        final value = await reader();

        if (!controller.isClosed) {
          controller.add(value);
        }
      } catch (e, st) {
        if (!controller.isClosed) {
          controller.addError(e, st);
        }
      } finally {
        busy = false;
      }
    }

    void scheduleNext() {
      if (cancelled || _closed) return;

      final delayMs = computeNextDelayMs();

      timer = Timer(Duration(milliseconds: delayMs), () async {
        await tick();
        scheduleNext();
      });
    }

    controller.onListen = () {
      tick().then((_) {
        scheduleNext();
      });
    };

    controller.onCancel = () {
      cancelled = true;
      timer?.cancel();
    };

    return controller.stream;
  }

// ----------------------  Funzioni per la scrittura --------------------------------
  /// Writes consecutive 16-bit words to PLC memory.
  Future<void> writeWords({
    required FinsMemoryArea area,
    required int start,
    required List<int> words,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _ensureOpen();

    final sid = _nextSid();

    final addr = FinsAddresses(
      network: network,
      pcNode: pcNode,
      plcNode: plcNode,
      pcUnit: pcUnit,
      plcUnit: plcUnit,
    );

    final frame = FinsFrame.buildMemoryAreaWrite(
      addr: addr,
      area: area,
      startAddress: start,
      words: words,
      sid: sid,
    );

    final completer = Completer<Uint8List>();
    _pending[sid] = completer;

    final sent = _socket.send(frame, plcAddress, plcPort);

    if (sent <= 0) {
      _pending.remove(sid);
      throw FinsTransportException('UDP send failed');
    }

    final resp = await completer.future.timeout(
      timeout,
      onTimeout: () {
        _pending.remove(sid);
        throw FinsTimeoutException(sid: sid);
      },
    );

    FinsFrame.parseMemoryAreaWriteResponse(resp);
  }

  /// Writes signed 16-bit integers to PLC memory.
  /// Each value occupies one 16-bit word.
  Future<void> writeInt16({
    required FinsMemoryArea area,
    required int start,
    required List<int> values,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final words = FinsCodecs.int16ToWords(values);

    await writeWords(
      area: area,
      start: start,
      words: words,
      timeout: timeout,
    );
  }

  /// Writes signed 32-bit integers to PLC memory.
  /// Each value occupies two 16-bit words.
  /// The [order] parameter specifies the word order.
  Future<void> writeInt32({
    required FinsMemoryArea area,
    required int start,
    required List<int> values,
    WordOrder order = WordOrder.normal,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final words = FinsCodecs.int32ToWords(values, order: order);

    await writeWords(
      area: area,
      start: start,
      words: words,
      timeout: timeout,
    );
  }

  /// Writes IEEE 754 32-bit floating-point values to PLC memory.
  /// Each value occupies two 16-bit words.
  /// The [order] parameter specifies the word order.
  Future<void> writeFloat32({
    required FinsMemoryArea area,
    required int start,
    required List<double> values,
    WordOrder order = WordOrder.normal,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final words = FinsCodecs.float32ToWords(values, order: order);

    await writeWords(
      area: area,
      start: start,
      words: words,
      timeout: timeout,
    );
  }

// ----------------------  Lettura bit --------------------------------
  /// Reads consecutive bits from PLC memory.
  /// The [area] must be a bit memory area.
  /// The [bit] parameter specifies the starting bit position (0 to 15).
  /// The [count] parameter specifies the number of bits to read.
  Future<List<bool>> readBits({
    required FinsMemoryArea area,
    required int start,
    required int bit,
    required int count,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _ensureOpen();

    if (!area.isBitArea) {
      throw ArgumentError('readBits richiede una bit area');
    }
    if (start < 0 || start > 65535) {
      throw ArgumentError('start must be between 0 and 65535');
    }
    if (bit < 0 || bit > 15) {
      throw ArgumentError('bit must be between 0 and 15');
    }
    if (count <= 0 || count > 65535) {
      throw ArgumentError('count must be between 1 and 65535');
    }

    int attempts = retryEnabled ? retryCount + 1 : 1;

    Object? lastError;
    for (int attempt = 0; attempt < attempts; attempt++) {
      _verboseLog('[Fins_LTT] retry:$attempt of $attempts');
      try {
        final result = await _readBitsOnce(
          area: area,
          start: start,
          bit: bit,
          count: count,
          timeout: timeout,
        );
        return result;
      } catch (e) {
        lastError = e;
        _verboseLog('[Fins_LTT] attempt:$attempt --- FAILED ❌:$e');
        if (attempt < attempts - 1) {
          await Future.delayed(Duration(milliseconds: retryDelayMs));
        }
      }
    }
    _verboseLog('\n[Fins_LTT]❌❌❌ all $attempts attempts fails ❌❌❌\n');
    throw lastError!;
  }

  Future<List<bool>> _readBitsOnce({
    required FinsMemoryArea area,
    required int start,
    required int bit,
    required int count,
    Duration timeout = const Duration(milliseconds: 300),
  }) async {
    _ensureOpen();

    if (!area.isBitArea) {
      throw ArgumentError('readBits requie a bit area');
    }

    final sid = _nextSid();

    final addr = FinsAddresses(
      network: network,
      pcNode: pcNode,
      plcNode: plcNode,
      pcUnit: pcUnit,
      plcUnit: plcUnit,
    );

    final frame = FinsFrame.buildMemoryAreaRead(
      addr: addr,
      area: area,
      startAddress: start,
      bitOffset: bit,
      elementCount: count,
      sid: sid,
    );

    final completer = Completer<Uint8List>();
    _pending[sid] = completer;

    final sent = _socket.send(frame, plcAddress, plcPort);
    if (sent <= 0) {
      _pending.remove(sid);
      throw FinsTransportException('UDP send failed');
    }

    final resp = await completer.future.timeout(
      timeout,
      onTimeout: () {
        _pending.remove(sid);
        throw FinsTimeoutException(sid: sid);
      },
    );

    return FinsFrame.parseMemoryAreaReadBitResponse(
      resp,
      bitCount: count,
    );
  }

  Future<bool> readBit({
    required FinsMemoryArea area,
    required int start,
    required int bit,
    Duration timeout = const Duration(milliseconds: 300),
  }) async {
    final values = await readBits(
      area: area,
      start: start,
      bit: bit,
      count: 1,
      timeout: timeout,
    );
    return values.first;
  }

  Stream<bool> autoPollingBit({
    required FinsMemoryArea area,
    required int start,
    required int bit,
    required int intervalMs,
    int jitterMs = 0,
    Duration timeout = const Duration(seconds: 2),
  }) {
    return _autoPolling<bool>(
      intervalMs: intervalMs,
      jitterMs: jitterMs,
      reader: () => readBit(
        area: area,
        start: start,
        bit: bit,
        timeout: timeout,
      ),
    );
  }

  Stream<List<bool>> autoPollingBits({
    required FinsMemoryArea area,
    required int start,
    required int bit,
    required int count,
    required int intervalMs,
    int jitterMs = 0,
    Duration timeout = const Duration(seconds: 2),
  }) {
    return _autoPolling<List<bool>>(
      intervalMs: intervalMs,
      jitterMs: jitterMs,
      reader: () => readBits(
        area: area,
        start: start,
        bit: bit,
        count: count,
        timeout: timeout,
      ),
    );
  }

// ----------------------  Scrittura bit --------------------------------
  Future<void> writeBits({
    required FinsMemoryArea area,
    required int start,
    required int bit,
    required List<bool> values,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    _ensureOpen();

    if (!area.isBitArea) {
      throw ArgumentError('writeBits richiede una bit area');
    }

    final sid = _nextSid();

    final addr = FinsAddresses(
      network: network,
      pcNode: pcNode,
      plcNode: plcNode,
      pcUnit: pcUnit,
      plcUnit: plcUnit,
    );

    final frame = FinsFrame.buildMemoryAreaWriteBits(
      addr: addr,
      area: area,
      startAddress: start,
      bitOffset: bit,
      values: values,
      sid: sid,
    );

    final completer = Completer<Uint8List>();
    _pending[sid] = completer;

    final sent = _socket.send(frame, plcAddress, plcPort);
    if (sent <= 0) {
      _pending.remove(sid);
      throw FinsTransportException('UDP send failed');
    }

    final resp = await completer.future.timeout(
      timeout,
      onTimeout: () {
        _pending.remove(sid);
        throw FinsTimeoutException(sid: sid);
      },
    );

    FinsFrame.parseMemoryAreaWriteResponse(resp);
  }

  /// Writes a single boolean value to a PLC memory bit.
  /// The [bit] position must be between 0 and 15.
  Future<void> writeBit({
    required FinsMemoryArea area,
    required int start,
    required int bit,
    required bool value,
    Duration timeout = const Duration(seconds: 2),
  }) async {
    await writeBits(
      area: area,
      start: start,
      bit: bit,
      values: [value],
      timeout: timeout,
    );
  }

  int _nextSid() {
    _sid = (_sid + 1) & 0xFF;
    if (_sid == 0) _sid = 1;
    return _sid;
  }

  void _ensureOpen() {
    if (_closed) {
      throw FinsTransportException('Client closed');
    }
  }
}
