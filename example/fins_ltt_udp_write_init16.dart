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

// write valuse as int16
// DM46 = 65535
// DM47 = 10
// DM48 = 32767
  try {
    await plc.writeInt16(
      area: FinsMemoryArea.dmWord,
      start: 46,
      values: [-1, 10, 32767],
    );

    print('Writing complete');
  } catch (e) {
    print('UPD Error: $e');
  } finally {
    await plc.close();
  }
}
