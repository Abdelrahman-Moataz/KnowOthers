// lib/pages/auth_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/auth_cubit.dart';
import 'auth_widgets.dart';

class AuthPage extends StatefulWidget {
  final Function(bool) onThemeChanged;
  const AuthPage({super.key, required this.onThemeChanged});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _hide = true;

  void _submit() =>
      context.read<AuthCubit>().signIn(_emailCtrl.text.trim(), _passCtrl.text);

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthError) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.message)));
        }
      },
      builder: (context, state) {
        final loading = state is AuthLoading;
        return AuthShell(
          title: 'KnowOthers',
          subtitle: 'Know the people around you.\nRate, tag and connect.',
          children: [
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: authField('Email', Icons.mail_outline),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _passCtrl,
              obscureText: _hide,
              onSubmitted: (_) => _submit(),
              decoration: authField('Password', Icons.lock_outline).copyWith(
                suffixIcon: IconButton(
                  icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pushNamed(context, '/reset'),
                child: const Text('Forgot password?'),
              ),
            ),
            GradientButton(label: 'Sign In', loading: loading, onPressed: _submit),
            const SizedBox(height: 16),
            Row(children: const [
              Expanded(child: Divider()),
              Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text('or')),
              Expanded(child: Divider()),
            ]),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed:
                  loading ? null : () => context.read<AuthCubit>().signInWithGoogle(),
              icon: const GoogleG(size: 22),
              label: const Text('Sign in with Google',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/signup'),
              child: const Text("New here? Create account"),
            ),
          ],
        );
      },
    );
  }
}
