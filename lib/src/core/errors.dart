/// Base exception for FINS communication errors.
class FinsException implements Exception {
  /// Human-readable description of the error.
  final String message;

  /// Optional underlying cause of the exception.
  final Object? cause;
  FinsException(this.message, {this.cause});

  @override
  String toString() =>
      'FinsException: $message${cause != null ? ' (cause: $cause)' : ''}';
}

/// Exception raised when a transport or socket operation fails.
class FinsTransportException extends FinsException {
  FinsTransportException(super.message, {super.cause});
}

/// Exception raised when a FINS protocol error occurs.
class FinsProtocolException extends FinsException {
  FinsProtocolException(super.message, {super.cause});
}

/// End code returned by PLC in the FINS response (2 bytes).
class FinsEndCodeException extends FinsException {
  /// FINS end code returned by the PLC.
  final int endCode;
  FinsEndCodeException(this.endCode, {String? message})
      : super(
          message ??
              'PLC returned FINS end code 0x${endCode.toRadixString(16).padLeft(4, '0')}',
        );
}

/// Error field returned by the FINS/TCP envelope (4 bytes).
class FinsTcpEnvelopeException extends FinsException {
  /// Error code contained in the FINS/TCP envelope.
  final int error;
  FinsTcpEnvelopeException(this.error, {String? message})
      : super(message ?? 'FINS/TCP envelope error=$error');
}

/// Exception raised when the PLC does not respond within the specified timeout
class FinsTimeoutException extends FinsTransportException {
  /// Service ID associated with the timed-out request.
  final int? sid;

  FinsTimeoutException({
    this.sid,
    String? message,
    super.cause,
  }) : super(
          message ?? 'Timeout UDP${sid != null ? ' SID=$sid' : ''}',
        );
}
