import 'dart:math' as math;

import 'package:client/auth/common/common_authGate.dart';
import 'package:client/features/guard/flow/guard_entry_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

void main() {
  runApp(ProviderScope(child: const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(411, 923),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'SCENEX',
          theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
          builder: _buildResponsiveContent,
          home: 
          const CommonAuthGate(),
        ),
    );
  }
}

Widget _buildResponsiveContent(BuildContext context, Widget? child) {
  final media = MediaQuery.of(context);
  final dimensionScale = math
      .min(media.size.width / 411, media.size.height / 923)
      .clamp(0.85, 1.15);
  final platformScale = media.textScaler.scale(1);
  final textScaler = platformScale == 1
      ? TextScaler.linear(dimensionScale.toDouble())
      : media.textScaler;

  return MediaQuery(
    data: media.copyWith(textScaler: textScaler),
    child: ColoredBox(
      color: const Color(0xFFF6F8F7),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
}
