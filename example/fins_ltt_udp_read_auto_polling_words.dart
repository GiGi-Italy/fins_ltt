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
      .autoPollingWords(
    area: FinsMemoryArea.dmWord,
    start: 10,
    count: 6,
    intervalMs: 1000,
    jitterMs: 20, // jitter enabled
  )
      .listen(
    (values) {
      print("${DateTime.now()}  = $values");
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
