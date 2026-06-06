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

// mette true su h150.0 (bit 0)
  try {
    await plc.writeBit(
      area: FinsMemoryArea.hrBit,
      start: 150,
      bit: 0,
      value: true,
    );

// mette true h150.15 (bit 15)
    await plc.writeBit(
      area: FinsMemoryArea.hrBit,
      start: 150,
      bit: 15,
      value: true,
    );
    // mette true 150.3 e 150.4
    await plc.writeBits(
      area: FinsMemoryArea.hrBit,
      start: 150,
      bit: 3,
      values: [true, true],
    );

    print('Writing complete');
  } catch (e) {
    print('UPD Error: $e');
  } finally {
    await plc.close();
  }
}
