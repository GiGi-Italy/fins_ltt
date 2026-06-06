import 'package:fins_ltt/fins_ltt.dart';

/// binding PLC with default Retry active of 2 automatic attempts
Future<void> main() async {
  final plc = await FinsUdpClient.bind(
    plcHost: '192.168.0.5',
    plcPort: 9600,
    network: 0,
    pcNode: 195,
    plcNode: 5,
    pcUnit: 0,
    plcUnit: 0,
    localHost: '0.0.0.0',
    localPort: 0,
  );

  print('Local Udb bind: ${plc.localAddress.address}:${plc.localPort}');

  // timeout betwen retry is set to 2 second
  try {
    final words = await plc.readWords(
        area: FinsMemoryArea.wrWord,
        start: 46,
        count: 10,
        timeout: Duration(seconds: 2));

    print('from WR40 to WR45: = $words');
  } catch (e) {
    print('UPD Error: $e');
  } finally {
    await plc.close();
  }
}
