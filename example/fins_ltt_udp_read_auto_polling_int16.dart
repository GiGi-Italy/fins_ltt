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
      .autoPollingInt16(
    area: FinsMemoryArea.dmWord,
    start: 100,
    count: 10,
    intervalMs: 500,
  )
      .listen(
    (values) {
      print("${DateTime.now()} int16 = $values");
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
