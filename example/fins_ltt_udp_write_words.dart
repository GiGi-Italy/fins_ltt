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
    localHost: '0.0.0.0',
    localPort: 0,
  );

  print('Local Udb bind: ${plc.localAddress.address}:${plc.localPort}');

// write
// WR46 = 10
// WR47 = 20
// WR48 = 30
  try {
    await plc.writeWords(
      area: FinsMemoryArea.wrWord,
      start: 46,
      words: [10, 20, 30],
    );

    print('Writing complete');
  } catch (e) {
    print('UPD Error: $e');
  } finally {
    await plc.close();
  }
}
