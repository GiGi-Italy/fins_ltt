import 'package:fins_ltt/fins_ltt.dart';

Future<void> main() async {
  final plc = await FinsUdpClient.bind(
    plcHost: '192.168.0.5',
    network: 0,
    pcNode: 191,
    plcNode: 5,
    pcUnit: 0,
    plcUnit: 0,
  );

  print('UDP bind local:port -> ${plc.localAddress.address}:${plc.localPort}');
  print("Auto Polling start...");

  // Polling on H150.0 , H150.1 ... H150.15
  final sub = plc
      .autoPollingBits(
    area: FinsMemoryArea.hrBit,
    start: 150,
    bit: 0,
    count: 16,
    intervalMs: 500,
    jitterMs: 20,
  )
      .listen(
    (bits) {
      print('H150.0..15 = $bits');
    },
    onError: (e) {
      print('Error polling bits: $e');
    },
  );

  // 10 seconds polling
  await Future.delayed(Duration(seconds: 10));

  await sub.cancel();
  await plc.close();

  print("Polling ended");
}
