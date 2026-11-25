import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/auth_screens.dart';
import 'features/husband/husband_shell.dart';
import 'features/ibu/ibu_shell.dart';
import 'features/immunization/immunization_provider.dart';
import 'features/mood/mood_provider.dart';
import 'shared/theme/pb_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const PulihBundaApp());
}

class PulihBundaApp extends StatelessWidget {
  const PulihBundaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ImmunizationProvider()),
        ChangeNotifierProvider(create: (_) => MoodProvider()),
      ],
      child: MaterialApp(
        title: 'PulihBunda',
        debugShowCheckedModeBanner: false,
        theme: buildPbTheme(),
        home: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            if (!auth.loggedIn) return const RoleScreen();
            return auth.role == UserRole.ibu ? const IbuShell() : const HusbandShell();
          },
        ),
      ),
    );
  }
}
