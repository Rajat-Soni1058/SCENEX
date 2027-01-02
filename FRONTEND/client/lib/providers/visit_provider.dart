import 'package:flutter_riverpod/legacy.dart';


//1 = ENTRY, 0 = EXIT, null = no QR mode selected
final visitProvider = StateProvider<int?>((ref) => null);