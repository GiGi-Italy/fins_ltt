class FinsException implements Exception {
  final String message;
  final Object? cause;
  FinsException(this.message, {this.cause});

  @override
  String toString() =>
      'FinsException: $message${cause != null ? ' (cause: $cause)' : ''}';
}

class FinsTransportException extends FinsException {
  FinsTransportException(super.message, {super.cause});
}

class FinsProtocolException extends FinsException {
  FinsProtocolException(super.message, {super.cause});
}

/// End code returned by PLC in the FINS response (2 bytes).
class FinsEndCodeException extends FinsException {
  final int endCode;
  FinsEndCodeException(this.endCode, {String? message})
      : super(
          message ??
              'PLC returned FINS end code 0x${endCode.toRadixString(16).padLeft(4, '0')}',
        );
}

/// Error field returned by the FINS/TCP envelope (4 bytes).
class FinsTcpEnvelopeException extends FinsException {
  final int error;
  FinsTcpEnvelopeException(this.error, {String? message})
      : super(message ?? 'FINS/TCP envelope error=$error');
}

class FinsTimeoutException extends FinsTransportException {
  final int? sid;

  FinsTimeoutException({
    this.sid,
    String? message,
    Object? cause,
  }) : super(
          message ?? 'Timeout UDP${sid != null ? ' SID=$sid' : ''}',
          cause: cause,
        );
}
