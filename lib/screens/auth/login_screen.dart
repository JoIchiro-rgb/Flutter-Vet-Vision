import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vet_vision/providers/VetAuthProvider.dart';
import 'package:vet_vision/screens/admin/admin_dashboard.dart';
import 'package:vet_vision/screens/staff/staff_dashboard.dart' as staff;
import 'package:vet_vision/screens/customer/customer_dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;

  // Exact theme palette from the design mock image
  static const Color bgColor = Color(
    0xFFF1F4F9,
  ); // Light grayish blue background
  static const Color cardColor = Colors.white;
  static const Color brandGreen = Color(0xFF2E9645); // Solid green button color
  static const Color inputFieldBg = Color(
    0xFFF7F9FA,
  ); // Very light grey field tint
  static const Color borderGrey = Color(0xFFCCCCCC);
  static const Color textDark = Color(0xFF000000);
  static final Color textMuted = Colors.grey.shade600;

  @override
  Widget build(BuildContext context) {
    Provider.of<VetAuthProvider>(context);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 650),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderGrey.withOpacity(0.6),
                    width: 1,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 48.0,
                    vertical: 40.0,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Centered Brand Asset Image Logo
                        Center(
                          child: Image.asset(
                            'lib/assets/Vet Vision Logo.png',
                            height:
                                48, // Reduced from 64 for a cleaner, modern look
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(
                          height: 32,
                        ), // Adjusted from 64 to fix spacing layout gaps
                        // Welcome Texts
                        const Text(
                          'Welcome back',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sign in to your account to continue',
                          style: TextStyle(fontSize: 14, color: textMuted),
                        ),
                        const SizedBox(height: 28),

                        // Username / Email Field Label
                        const Text(
                          'Username / Email',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _emailController,
                          style: const TextStyle(fontSize: 14, color: textDark),
                          decoration: InputDecoration(
                            hintText: 'e.g. example@vetvision.ph',
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[400],
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: borderGrey),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: borderGrey),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: brandGreen,
                                width: 1.5,
                              ),
                            ),
                            filled: true,
                            fillColor: inputFieldBg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Please enter your email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Password Field Label
                        const Text(
                          'Password',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: const TextStyle(fontSize: 14, color: textDark),
                          decoration: InputDecoration(
                            hintText: '••••••••',
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[400],
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color: Colors.grey[400],
                                size: 20,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: borderGrey),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: borderGrey),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: brandGreen,
                                width: 1.5,
                              ),
                            ),
                            filled: true,
                            fillColor: inputFieldBg,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Please enter your password';
                            }
                            if (v.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 32),

                        // Actions Area (Full-width Login Button)
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: _loading
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    color: brandGreen,
                                  ),
                                )
                              : ElevatedButton(
                                  onPressed: _handleLogin,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: brandGreen,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: const Text(
                                    'Login',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final authProvider = Provider.of<VetAuthProvider>(context, listen: false);

    setState(() {
      _loading = true;
    });

    try {
      final success = await authProvider.signIn(
        _emailController.text.trim(),
        _passwordController.text.trim(),
      );

      setState(() {
        _loading = false;
      });

      if (success) {
        final role = authProvider.currentUser?.role;
        _navigateBasedOnRole(role);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid email or password. Please try again.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _loading = false;
      });

      String message = 'Login failed: ';
      if (e.code == 'user-not-found') {
        message += 'No user found with this email.';
      } else if (e.code == 'wrong-password') {
        message += 'Incorrect password.';
      } else if (e.code == 'too-many-requests') {
        message += 'Too many failed attempts. Please try again later.';
      } else {
        message += e.message ?? 'Unknown error.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      setState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _navigateBasedOnRole(String? role) {
    Widget nextScreen;
    if (role == 'Administrator' || role == 'admin') {
      nextScreen = const AdminDashboard();
    } else if (role == 'Staff' ||
        role == 'staff' ||
        role == 'Employee' ||
        role == 'employee') {
      nextScreen = const staff.StaffDashboard();
    } else {
      nextScreen = const CustomerDashboard();
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => nextScreen),
    );
  }
}
