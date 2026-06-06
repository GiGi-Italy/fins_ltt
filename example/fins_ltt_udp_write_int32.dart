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

// Write 85875 as int32 starting from DM16, so due to two words Int 32 space needed,  DM16 and DM17 qill be occupied

  try {
    await plc.writeInt32(
      area: FinsMemoryArea.dmWord,
      start: 16,
      values: [85875],
    );

    print('Writing complete');
  } catch (e) {
    print('UPD Error: $e');
  } finally {
    await plc.close();
  }
}
