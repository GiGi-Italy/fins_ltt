import 'dart:async';
import 'package:fins_ltt/fins_ltt.dart';

Future<void> main() async {
  final plc = await FinsUdpClient.bind(
    plcHost: '192.168.0.5',
    plcPort: 9600,
    network: 0,
    pcNode: 191,
    plcNode: 5,
    pcUnit: 0,
    plcUnit: 0,
  );
  print('UDP bind local:port -> ${plc.localAddress.address}:${plc.localPort}');
  print('Manual Continuos Polling UDP starts...');
  print('To stop the while during test, use ctr+c');

  try {
    while (true) {
      final values = await plc.readWords(
        area: FinsMemoryArea.dmWord,
        start: 100,
        count: 10,
      );

      print('${DateTime.now()} -> $values');
      await Future.delayed(const Duration(seconds: 1));
    }
  } finally {
    await plc.close();
  }
}
