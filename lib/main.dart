import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:service_manager_front/provider_container.dart';
import 'package:service_manager_front/src/domain/repository/repository.dart';
import 'package:service_manager_front/src/modules/home/view/home_screen.dart';
import 'package:service_manager_front/src/modules/login/view/logins_view.dart';
import 'package:service_manager_front/src/services/exceptions/http_exceptions.dart';
import 'package:service_manager_front/src/services/session_storage.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderContainer(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Servin Manager',
        home: _SessionGate(),
      ),
    );
  }
}

class _SessionGate extends StatefulWidget {
  const _SessionGate();

  @override
  State<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<_SessionGate> {
  late final Future<bool> _restoreFuture;

  @override
  void initState() {
    super.initState();
    _restoreFuture = _restoreSession();
  }

  Future<bool> _restoreSession() async {
    await SessionStorage.instance.init();
    if (!SessionStorage.instance.hasSession) {
      return false;
    }

    if (!mounted) return false;
    final authRepo = context.read<AuthsRepository>();
    try {
      final refreshed = await authRepo.refreshSession();
      return refreshed != null;
    } on NoInternetException {
      return SessionStorage.instance.hasSession;
    } catch (_) {
      return SessionStorage.instance.hasSession;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _restoreFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data == true) {
          return const HomeScreen();
        }
        return const LoginsScreen();
      },
    );
  }
}
