import 'package:flutter/widgets.dart';

// Web and default Android builds have no external advertising SDK.
// Android preparation replaces this file only when explicitly configured.
const adMobEnabled = false;

class AdMobBanner extends StatelessWidget {
  const AdMobBanner({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

Future<String?> showAdPrivacyOptions() async => null;
