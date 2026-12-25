import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api_client.dart';
import '../../state/auth_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/subject_picker.dart';
import '../shared/account_forms.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: _AuthBody(registering: false));
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: _AuthBody(registering: false));
  }
}

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: _AuthBody(registering: true));
  }
}

class _AuthBody extends StatefulWidget {
  final bool registering;
  const _AuthBody({required this.registering});

  @override
  State<_AuthBody> createState() => _AuthBodyState();
}

class _AuthBodyState extends State<_AuthBody> {
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  final code = TextEditingController();
  String side = 'tutor';
  String role = 'student';
  bool loading = false;
  bool hidePassword = true;
  bool awaitingCode = false;
  int resendWait = 0;
  Timer? resendTimer;
  String? notice;
  String? errorName;
  String? errorEmail;
  String? errorPassword;
  String? errorConfirm;
  List<SubjectGroup> subjectGroups = [];
  Set<int> selectedSubjects = {};
  bool loadingSubjects = false;

  static const learningRoles = [
    ('student', 'Student'),
    ('tutor', 'Tutor'),
    ('lecturer', 'Lecturer'),
  ];
  static const lawRoles = [
    ('client', 'Client'),
    ('lawyer', 'Lawyer'),
    ('counsel', 'Legal counsel'),
  ];

  List<(String, String)> get roles => side == 'law' ? lawRoles : learningRoles;
  String get sideName => side == 'law' ? 'Law advice' : 'Learning';
  bool get isTeacher => const {'tutor', 'lecturer', 'lawyer', 'counsel'}.contains(role);

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
    confirm.dispose();
    code.dispose();
    resendTimer?.cancel();
    super.dispose();
  }

  static const _pendingEmailKey = 'pending_verify_email';
  static const _pendingSideKey = 'pending_verify_side';

  @override
  void initState() {
    super.initState();
    _restorePending();
    if (widget.registering) _loadSubjects();
  }

  Future<void> _restorePending() async {
    final prefs = await SharedPreferences.getInstance();
    final pendingEmail = prefs.getString(_pendingEmailKey);
    final pendingSide = prefs.getString(_pendingSideKey);
    if (pendingEmail == null || pendingEmail.isEmpty || !mounted) return;
    setState(() {
      email.text = pendingEmail;
      if (pendingSide == 'law' || pendingSide == 'tutor') side = pendingSide!;
      awaitingCode = true;
      notice = 'Enter the confirmation code from the email. The app keeps this screen if you close it. The code stays valid for 24 hours.';
    });
  }

  Future<void> _rememberPending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingEmailKey, email.text.trim());
    await prefs.setString(_pendingSideKey, side);
  }

  Future<void> _clearPending() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingEmailKey);
    await prefs.remove(_pendingSideKey);
  }

  void _showCodeForm(String message, {String? nextEmail, String? nextSide, String? verificationCode}) {
    setState(() {
      if (nextEmail != null && nextEmail.isNotEmpty) email.text = nextEmail;
      if (nextSide == 'law' || nextSide == 'tutor') side = nextSide!;
      awaitingCode = true;
      notice = message;
      if (verificationCode != null && verificationCode.isNotEmpty) {
        code.text = verificationCode;
      }
    });
    _rememberPending();
  }

  void _setSide(String next) {
    setState(() {
      side = next;
      role = next == 'law' ? 'client' : 'student';
      selectedSubjects = {};
    });
    if (widget.registering) _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    setState(() => loadingSubjects = true);
    try {
      final api = context.read<ApiClient>();
      if (side == 'law') {
        final areas = await api.subjects(division: 'law', force: true);
        if (!mounted) return;
        setState(() {
          subjectGroups = [SubjectGroup('Practice areas', areas)];
        });
      } else {
        final tracks = await api.tracks(division: 'tutor', force: true);
        if (!mounted) return;
        setState(() {
          subjectGroups = tracks
              .map((track) => SubjectGroup(track.name, track.subjects))
              .where((group) => group.subjects.isNotEmpty)
              .toList();
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => subjectGroups = []);
    } finally {
      if (mounted) setState(() => loadingSubjects = false);
    }
  }

  Future<void> _submit() async {
    final address = email.text.trim();
    final nameErr = widget.registering && name.text.trim().isEmpty ? 'Enter your full name.' : null;
    final emailErr = address.isEmpty ? 'Enter your email.' : null;
    final passErr = password.text.trim().isEmpty ? 'Enter your password.' : null;
    final confirmErr = widget.registering && password.text.trim() != confirm.text.trim() ? 'Passwords do not match.' : null;
    final subjectErr = widget.registering && isTeacher && selectedSubjects.isEmpty
        ? (side == 'law' ? 'Pick the practice areas you work in.' : 'Pick the subjects you teach.')
        : null;
    if (nameErr != null || emailErr != null || passErr != null || confirmErr != null || subjectErr != null) {
      setState(() {
        errorName = nameErr;
        errorEmail = emailErr;
        errorPassword = passErr;
        errorConfirm = confirmErr;
        notice = subjectErr;
      });
      return;
    }
    setState(() {
      errorName = errorEmail = errorPassword = errorConfirm = null;
    });
    setState(() => loading = true);
    final auth = context.read<AuthState>();
    try {
      if (widget.registering) {
        final data = await auth.register(
          name: name.text,
          email: address,
          password: password.text.trim(),
          role: role,
          phone: phone.text.trim(),
          subjectIds: isTeacher ? selectedSubjects.toList() : null,
        );
        if (!mounted) return;
        if (data['verification_required'] == true) {
          _showCodeForm(
            (data['message'] as String?) ??
                'We emailed a confirmation code. It expires in 24 hours. Keep this screen, or sign in later with the same email to enter the code.',
            verificationCode: data['verification_code']?.toString(),
          );
          return;
        }
      } else {
        await auth.login(address, password.text.trim(), division: side);
      }
      if (!mounted) return;
      await _clearPending();
      context.go(auth.homeRouteForRole());
    } on VerificationRequiredException catch (e) {
      if (!mounted) return;
      _showCodeForm(
        e.message,
        nextEmail: e.email,
        nextSide: e.division,
        verificationCode: e.verificationCode,
      );
    } catch (e) {
      if (!mounted) return;
      final text = '$e';
      setState(() {
        notice = text;
        if (text.contains('email code') || text.contains('not confirmed yet') || text.contains('waiting for')) {
          awaitingCode = true;
        }
      });
      if (awaitingCode) _rememberPending();
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _confirmEmail() async {
    if (code.text.trim().isEmpty) return;
    setState(() => loading = true);
    try {
      await context.read<ApiClient>().verifyEmail(
            email: email.text.trim(),
            division: side,
            code: code.text.trim(),
          );
      if (!mounted) return;
      await _clearPending();
      if (password.text.trim().isEmpty) {
        setState(() {
          awaitingCode = false;
          notice = 'Email confirmed. Enter your password and sign in.';
        });
        return;
      }
      await context.read<AuthState>().login(email.text.trim(), password.text.trim(), division: side);
      if (!mounted) return;
      context.go(context.read<AuthState>().homeRouteForRole());
    } catch (e) {
      if (!mounted) return;
      final text = '$e';
      if (text.contains('already used')) {
        try {
          await context.read<AuthState>().login(email.text.trim(), password.text.trim(), division: side);
          if (!mounted) return;
          context.go(context.read<AuthState>().homeRouteForRole());
          return;
        } catch (_) {
          if (!mounted) return;
        }
      }
      setState(() => notice = text);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _resendCode() async {
    setState(() => loading = true);
    try {
      final data = await context.read<ApiClient>().resendVerification(email: email.text.trim(), division: side);
      if (!mounted) return;
      final sent = data['verification_code']?.toString();
      setState(() {
        notice = (data['message'] as String?) ??
            'A new code is on the way. It expires in 24 hours. Check spam too. Only the newest code works.';
        if (sent != null && sent.isNotEmpty) code.text = sent;
      });
      _startResendWait();
    } catch (e) {
      if (!mounted) return;
      setState(() => notice = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _startResendWait() {
    resendTimer?.cancel();
    setState(() => resendWait = 30);
    resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => resendWait--);
      if (resendWait <= 0) timer.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GradientHeader(
          height: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  image: true,
                  label: 'සර් ගෙන් අහන්න logo',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      'assets/images/app_logo.png',
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
                  ),
                ).animate(target: MediaQuery.of(context).disableAnimations ? 0 : 1).fadeIn(delay: 80.ms),
                const SizedBox(height: 16),
                Text(
                  'සර් ගෙන්\nඅහන්න',
                  style: GoogleFonts.sora(
                    color: Colors.white,
                    fontSize: 36,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  widget.registering
                      ? 'Create a $sideName account. The same email can also open the other side.'
                      : 'Choose a side, then sign in. One email can have both.',
                  style: GoogleFonts.manrope(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: SoftCard(
            padding: const EdgeInsets.all(20),
            child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SideTabs(side: side, onChanged: _setSide),
                const SizedBox(height: 8),
                Text(
                  side == 'law'
                      ? 'Clients, lawyers, and legal counsel.'
                      : 'Students, tutors, and lecturers.',
                  style: const TextStyle(color: AppColors.muted, height: 1.35),
                ),
                const SizedBox(height: 16),
                if (widget.registering) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final item in roles)
                        ChoiceChip(
                          label: Text(item.$2),
                          selected: role == item.$1,
                          onSelected: (_) => setState(() {
                            role = item.$1;
                            selectedSubjects = {};
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: name,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    onChanged: (_) => setState(() => errorName = null),
                    decoration: InputDecoration(labelText: 'Full name', errorText: errorName),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  onChanged: (_) => setState(() => errorEmail = null),
                  decoration: InputDecoration(labelText: 'Email', errorText: errorEmail),
                ),
                if (widget.registering) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Phone (optional)'),
                  ),
                  if (isTeacher) ...[
                    const SizedBox(height: 16),
                    Text(
                      side == 'law' ? 'Practice areas' : 'Subjects you teach',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      side == 'law'
                          ? 'Pick every area clients should find you in.'
                          : 'Pick A/L, O/L, or Grade 5 subjects. Students will find you under those lists.',
                      style: const TextStyle(color: AppColors.muted, height: 1.35),
                    ),
                    const SizedBox(height: 12),
                    if (loadingSubjects)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: LinearProgressIndicator(),
                      )
                    else
                      SubjectPicker(
                        groups: subjectGroups,
                        selected: selectedSubjects,
                        onChanged: (next) => setState(() => selectedSubjects = next),
                      ),
                  ],
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: password,
                  obscureText: hidePassword,
                  textInputAction: widget.registering ? TextInputAction.next : TextInputAction.done,
                  autofillHints: widget.registering ? const [AutofillHints.newPassword] : const [AutofillHints.password],
                  onChanged: (_) => setState(() => errorPassword = null),
                  onSubmitted: widget.registering ? null : (_) => loading ? null : _submit(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    errorText: errorPassword,
                    suffixIcon: IconButton(
                      tooltip: hidePassword ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => hidePassword = !hidePassword),
                      icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                ),
                if (widget.registering) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirm,
                    obscureText: hidePassword,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    onChanged: (_) => setState(() => errorConfirm = null),
                    onSubmitted: (_) => loading ? null : _submit(),
                    decoration: InputDecoration(labelText: 'Confirm password', errorText: errorConfirm),
                  ),
                ],
                if (notice != null) ...[
                  const SizedBox(height: 12),
                  FormBanner(notice!, error: notice!.toLowerCase().contains('error') || notice!.contains('Pick') || notice!.contains('match')),
                ],
                if (awaitingCode) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: code,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Email confirmation code'),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: loading ? null : _confirmEmail,
                    child: const Text('Confirm email'),
                  ),
                  TextButton(
                    onPressed: loading || resendWait > 0 ? null : _resendCode,
                    child: Text(resendWait > 0 ? 'Send the code again in ${resendWait}s' : 'Send the code again'),
                  ),
                ],
                if (!widget.registering)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ForgotPasswordScreen(
                            initialEmail: email.text.trim(),
                            division: side,
                          ),
                        ),
                      ),
                      child: const Text('Forgot password?'),
                    ),
                  )
                else
                  const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: loading ? null : _submit,
                    child: loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(widget.registering ? 'Create $sideName account' : 'Sign in to $sideName'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.go(widget.registering ? '/welcome' : '/register'),
                  child: Text(widget.registering ? 'Already have an account? Sign in' : 'New here? Create an account'),
                ),
                const SizedBox(height: 12),
                const DeveloperCredit(),
              ],
            ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SideTabs extends StatelessWidget {
  final String side;
  final ValueChanged<String> onChanged;

  const _SideTabs({required this.side, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: dark ? Colors.white.withValues(alpha: 0.06) : AppColors.sand,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _tab(context, 'Learning', 'tutor'),
          _tab(context, 'Law advice', 'law'),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, String label, String value) {
    final selected = side == value;
    return Expanded(
      child: Material(
        color: selected ? AppColors.teal : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: () => onChanged(value),
          borderRadius: BorderRadius.circular(11),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
