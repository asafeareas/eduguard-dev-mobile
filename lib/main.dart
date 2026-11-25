import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Contas novas começam vazias e recebem o guia de primeiros passos;
  // os dados de exemplo podem ser carregados a partir dele.
  runApp(const EduGuardApp(populateSamples: false));
}
