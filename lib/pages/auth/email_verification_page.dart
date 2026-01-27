import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pixelpost_using_flutter/providers/auth_provider.dart';
import 'package:pixelpost_using_flutter/pages/main_page.dart';

class EmailVerificationPage extends StatefulWidget {
  const EmailVerificationPage({super.key});

  @override
  State<EmailVerificationPage> createState() => _EmailVerificationPageState();
}

class _EmailVerificationPageState extends State<EmailVerificationPage> {
  bool _isChecking = false;
  // CRITICAL FIX: Add a flag to prevent infinite navigation loops
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    // Removed the empty _checkVerificationStatus() call
    // The Consumer<AuthProvider> below listens for changes automatically
  }

  Future<void> _reloadAndCheck() async {
    setState(() => _isChecking = true);

    try {
      // Trigger a reload in the provider/service
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await authProvider.checkAuthStatus(); // This forces a refresh
    } catch (e) {
      // Optional: Show error SnackBar
      print('Error checking status: $e');
    } finally {
      if (mounted) {
        setState(() => _isChecking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            // LOGIC FIX: Only navigate if authenticated AND we haven't navigated yet
            if (authProvider.isAuthenticated &&
                authProvider.currentUser != null &&
                !_hasNavigated) {
              // Set flag to true immediately to prevent loop
              _hasNavigated = true;

              // Use addPostFrameCallback to avoid build-time navigation errors
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) => const MainPage()),
                  );
                }
              });
            }

            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.mark_email_read,
                    size: 100,
                    color: Colors.blue,
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    "Verify your Email",
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    "We have sent a verification link to your email. Please check your inbox and click the link to continue.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 40),

                  if (_isChecking)
                    const CircularProgressIndicator()
                  else
                    ElevatedButton(
                      onPressed: _reloadAndCheck,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(
                          255,
                          100,
                          125,
                          255,
                        ),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: const Text("I have verified my email"),
                    ),

                  const SizedBox(height: 20),

                  TextButton(
                    onPressed: () async {
                      try {
                        final authProvider = Provider.of<AuthProvider>(
                          context,
                          listen: false,
                        );
                        await authProvider.logout();
                        // Go back. Since AuthGate is the root, popping this page
                        // will cause AuthGate to show the Login screen.
                        if (mounted) {
                          Navigator.of(context).pop();
                        }
                      } catch (e) {
                        // Handle error
                      }
                    },
                    child: const Text("Cancel / Go Back"),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
