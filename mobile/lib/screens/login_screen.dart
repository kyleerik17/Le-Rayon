import 'package:flutter/material.dart';

import '../core/stock_controller.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/design_tokens.dart';
import '../core/theme/app_animations.dart';
import '../widgets/stock_widgets.dart';
import '../widgets/stock_components.dart';
import 'flow_result_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});
  final StockProController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _business = TextEditingController();
  final _phone = TextEditingController();
  bool _isRegistering = false;
  bool _isBusy = false;
  bool _showPassword = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _business.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      if (_isRegistering) {
        await widget.controller.register(
          email: _email.text,
          password: _password.text,
          firstName: _firstName.text,
          lastName: _lastName.text,
          businessName: _business.text,
          phone: _phone.text,
        );
      } else {
        await widget.controller.signIn(_email.text, _password.text);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
        await showFlowResult(
          context,
          kind: FlowResultKind.failure,
          title: _isRegistering ? 'Compte non créé' : 'Connexion impossible',
          message: 'Vérifie les informations puis réessaie.',
          detail: error.toString(),
          primaryLabel: 'Retour à la connexion',
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              StockTokens.space24,
              StockTokens.space24,
              StockTokens.space24,
              StockTokens.space28,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const StockLogo(size: StockTokens.iconSize52),
                        const SizedBox(width: StockTokens.space12),
                        const Text(
                          'LE RAYON',
                          style: TextStyle(
                            fontSize: StockTokens.fontSize23,
                            fontWeight: StockTokens.weight900,
                            letterSpacing: StockTokens.letterSpacingNegative08,
                          ),
                        ),
                        const Spacer(),
                        _ProfileAccentTag(color: accent),
                      ],
                    ).animateFadeIn(),
                    const SizedBox(height: StockTokens.space40),
                    Text(
                      _isRegistering
                          ? 'On installe ta boutique.'
                          : 'Le stock, clair.',
                      style: const TextStyle(
                        fontSize: StockTokens.fontSize32,
                        height: StockTokens.lineHeight108,
                        fontWeight: StockTokens.weight900,
                        letterSpacing: StockTokens.letterSpacingNegative12,
                      ),
                    ).animateFadeIn(delay: const Duration(milliseconds: 50)),
                    const SizedBox(height: StockTokens.space8),
                    Text(
                      _isRegistering
                          ? 'Crée ton accès et commence à suivre tes mouvements.'
                          : 'Connecte-toi et retrouve la situation de ta boutique.',
                      style: const TextStyle(
                        color: StockColors.muted,
                        fontSize: StockTokens.fontSize14,
                      ),
                    ).animateFadeIn(delay: const Duration(milliseconds: 100)),
                    const SizedBox(height: StockTokens.space28),
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(StockTokens.space12),
                        decoration: BoxDecoration(
                          color: accent.withValues(
                            alpha: StockTokens.opacity15,
                          ),
                          borderRadius: BorderRadius.circular(
                            StockTokens.radius14,
                          ),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: StockTokens.fontSize12,
                            fontWeight: StockTokens.weight600,
                          ),
                        ),
                      ).animateFadeIn(),
                      const SizedBox(height: StockTokens.space16),
                    ],
                    if (_isRegistering) ...[
                      Row(
                        children: [
                          Expanded(
                            child:
                                StockTextField(
                                  controller: _firstName,
                                  label: 'Prénom',
                                  validator: _required,
                                ).animateFadeIn(
                                  delay: const Duration(milliseconds: 150),
                                ),
                          ),
                          const SizedBox(width: StockTokens.space12),
                          Expanded(
                            child:
                                StockTextField(
                                  controller: _lastName,
                                  label: 'Nom',
                                  validator: _required,
                                ).animateFadeIn(
                                  delay: const Duration(milliseconds: 150),
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: StockTokens.space12),
                      StockTextField(
                        controller: _business,
                        label: 'Nom de la boutique',
                        validator: _required,
                      ).animateFadeIn(delay: const Duration(milliseconds: 200)),
                      const SizedBox(height: StockTokens.space12),
                      StockTextField(
                        controller: _phone,
                        label: 'Téléphone (facultatif)',
                        keyboardType: TextInputType.phone,
                      ).animateFadeIn(delay: const Duration(milliseconds: 250)),
                      const SizedBox(height: StockTokens.space12),
                    ],
                    StockTextField(
                      controller: _email,
                      label: 'Adresse e-mail',
                      keyboardType: TextInputType.emailAddress,
                      validator: _emailValidator,
                    ).animateFadeIn(delay: const Duration(milliseconds: 300)),
                    const SizedBox(height: StockTokens.space12),
                    StockTextField(
                      controller: _password,
                      label: 'Mot de passe',
                      obscureText: !_showPassword,
                      suffixIcon: _showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      onSuffixIconPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: (value) {
                        if (value == null || value.isEmpty)
                          return 'Saisis ton mot de passe.';
                        if (_isRegistering && value.length < 12)
                          return 'Choisis au moins 12 caractères.';
                        return null;
                      },
                    ).animateFadeIn(delay: const Duration(milliseconds: 350)),
                    if (_isRegistering) ...[
                      const SizedBox(height: StockTokens.space8),
                      const Text(
                        '12 caractères minimum. Évite les mots courants.',
                        style: TextStyle(
                          color: StockColors.muted,
                          fontSize: StockTokens.fontSize11,
                        ),
                      ).animateFadeIn(delay: const Duration(milliseconds: 400)),
                    ],
                    const SizedBox(height: StockTokens.space20),
                    StockButton(
                      label: _isRegistering
                          ? 'Créer mon espace'
                          : 'Se connecter',
                      onPressed: _isBusy ? null : _submit,
                      isLoading: _isBusy,
                      isFullWidth: true,
                      size: StockButtonSize.large,
                    ).animateFadeIn(delay: const Duration(milliseconds: 450)),
                    const SizedBox(height: StockTokens.space12),
                    TextButton(
                      onPressed: _isBusy
                          ? null
                          : () => setState(() {
                              _isRegistering = !_isRegistering;
                              _error = null;
                            }),
                      child: Text(
                        _isRegistering
                            ? 'J\'ai déjà un compte'
                            : 'Créer un compte LE RAYON',
                      ),
                    ).animateFadeIn(delay: const Duration(milliseconds: 500)),
                    const SizedBox(height: StockTokens.space20),
                    const Text(
                      'Tes données de connexion sont protégées.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: StockColors.muted,
                        fontSize: StockTokens.fontSize10,
                      ),
                    ).animateFadeIn(delay: const Duration(milliseconds: 550)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Ce champ est requis.' : null;

  String? _emailValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Saisis ton e-mail.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim()))
      return 'Vérifie le format de ton e-mail.';
    return null;
  }
}

class _ProfileAccentTag extends StatelessWidget {
  const _ProfileAccentTag({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: StockTokens.space12,
    height: StockTokens.space12,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(StockTokens.radius8),
    ),
  );
}
