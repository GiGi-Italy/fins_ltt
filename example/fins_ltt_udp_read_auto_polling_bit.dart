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

  // Polling only one bit: H150.3
  final sub = plc
      .autoPollingBit(
    area: FinsMemoryArea.hrBit,
    start: 150,
    bit: 3,
    intervalMs: 500,
  )
      .listen(
    (value) {
      print('H150.3 = $value');
    },
    onError: (e) {
      print('Error polling single bit: $e');
    },
  );

  // 10 seconds polling
  await Future.delayed(Duration(seconds: 10));

  await sub.cancel();
  await plc.close();

  print("Polling ended");
}
