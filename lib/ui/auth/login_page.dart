import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../logic/auth/auth_models.dart';
import 'auth_providers.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _usernameController = TextEditingController(text: 'admin');
  final _passwordController = TextEditingController();
  bool _firstLaunch = false;
  bool _loading = true;
  bool _setupComplete = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final firstLaunch = await ref.read(authServiceProvider).isFirstLaunch();
    if (!mounted) return;
    setState(() {
      _firstLaunch = firstLaunch;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final service = ref.read(authServiceProvider);
    try {
      if (_firstLaunch && !_setupComplete) {
        await service.createFirstAdmin(password: _passwordController.text);
        if (!mounted) return;
        setState(() {
          _setupComplete = true;
          _firstLaunch = false;
          _passwordController.clear();
          _loading = false;
        });
        return;
      }
      final result = await service.login(
        username: _usernameController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      if (result.user == null) {
        setState(() {
          _error = result.errorMessage;
          _loading = false;
        });
        return;
      }
      ref.read(sessionProvider.notifier).state = result.user;
      ref.read(lastActivityProvider.notifier).state = DateTime.now();
    } on ArgumentError catch (error) {
      if (mounted) setState(() => _error = error.message?.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && !_firstLaunch) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final isSetup = _firstLaunch && !_setupComplete;
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: 420,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('HotelGest',
                      style: Theme.of(context).textTheme.displaySmall),
                  const SizedBox(height: 8),
                  Text(isSetup
                      ? 'Créer le compte administrateur'
                      : 'Connexion au poste de réception'),
                  const SizedBox(height: 28),
                  if (!isSetup)
                    TextField(
                        controller: _usernameController,
                        decoration:
                            const InputDecoration(labelText: 'Identifiant')),
                  if (!isSetup) const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: InputDecoration(
                        labelText: isSetup
                            ? 'Mot de passe administrateur'
                            : 'Mot de passe'),
                    onSubmitted: (_) => _submit(),
                  ),
                  if (isSetup) ...[
                    const SizedBox(height: 12),
                    Text(
                        '8 caractères minimum, avec une majuscule et un chiffre.',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(_error!,
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                      onPressed: _loading ? null : _submit,
                      child:
                          Text(isSetup ? 'Créer le compte' : 'Se connecter')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({required this.user, super.key});

  final AuthUser user;

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      await ref
          .read(authServiceProvider)
          .changePassword(user: widget.user, password: _controller.text);
      ref.read(sessionProvider.notifier).state =
          widget.user.copyWith(mustChangePassword: false);
    } on ArgumentError catch (error) {
      setState(() => _error = error.message?.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SizedBox(
            width: 420,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Changer le mot de passe',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 20),
                      TextField(
                          controller: _controller,
                          obscureText: true,
                          decoration: const InputDecoration(
                              labelText: 'Nouveau mot de passe')),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(_error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                          onPressed: _save, child: const Text('Enregistrer')),
                    ]),
              ),
            ),
          ),
        ),
      );
}
