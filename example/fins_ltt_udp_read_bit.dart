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

  try {
    // read h150.0 bit
    final h150_0 = await plc.readBit(
      area: FinsMemoryArea.hrBit,
      start: 150,
      bit: 0,
    );

    // read h150.15 bit
    final h150_15 = await plc.readBit(
      area: FinsMemoryArea.hrBit,
      start: 150,
      bit: 15,
    );

    // read all 16 bits of h150
    final h150Bits = await plc.readBits(
      area: FinsMemoryArea.hrBit,
      start: 150,
      bit: 0,
      count: 16,
    );

    print('h150_0: = $h150_0');
    print('h150_15: = $h150_15');
    print('h150 tutti: = $h150Bits');
  } catch (e) {
    print('UPD Error: $e');
  } finally {
    await plc.close();
  }
}
