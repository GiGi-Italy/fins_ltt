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

  final sub = plc
      .autoPollingFloat32(
    area: FinsMemoryArea.dmWord,
    start: 300,
    count: 3,
    intervalMs: 1000,
    order: WordOrder.swapped,
  )
      .listen(
    (values) {
      print("${DateTime.now()} Float32 = $values");
    },
    onError: (err) {
      print("Error: $err");
    },
  );

  // 10 seconds polling
  await Future.delayed(Duration(seconds: 10));

  await sub.cancel();
  await plc.close();

  print("Polling ended");
}
