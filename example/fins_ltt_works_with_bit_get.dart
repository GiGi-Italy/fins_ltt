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

  final h10 = (await plc.readWords(
    area: FinsMemoryArea.hrWord,
    start: 10,
    count: 1,
  ))
      .first;

  final bit0 = FinsBitUtils.getBit(h10, 0);
  print('bit0:$bit0');
  final bit1 = FinsBitUtils.getBit(h10, 1);
  print('bit1:$bit1');
  final bit2 = FinsBitUtils.getBit(h10, 2);
  print('bit2:$bit2');
}
