import 'package:flutter/material.dart';
import 'calculator_logic.dart';
import '../vault_auth/vault_auth_controller.dart';

class CalculatorScreen extends StatefulWidget {
  final VaultAuthController authController;
  final VoidCallback onOpenVault;

  const CalculatorScreen({
    Key? key,
    required this.authController,
    required this.onOpenVault,
  }) : super(key: key);

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _input = '';
  String _output = '0';
  bool _evaluated = false;

  void _onButtonPressed(String value) async {
    if (value == '=') {
      final trimmedInput = _input.trim();
      if (trimmedInput.isNotEmpty) {
        bool isPinMatch = await widget.authController.verifyAndOpenVault(trimmedInput);
        if (isPinMatch) {
          setState(() {
            _input = '';
            _output = '0';
          });
          widget.onOpenVault();
          return;
        }
      }
    }

    setState(() {
      if (value == 'C') {
        _input = '';
        _output = '0';
        _evaluated = false;
      } else if (value == '⌫') {
        if (_input.isNotEmpty) {
          _input = _input.substring(0, _input.length - 1);
        }
        if (_input.isEmpty) {
          _output = '0';
        }
      } else if (value == '=') {
        final result = CalculatorLogic.evaluate(_input);
        _output = result;
        _evaluated = true;
      } else {
        if (_evaluated) {
          if ('+-×÷%'.contains(value)) {
            _input = _output + value;
          } else {
            _input = value;
          }
          _evaluated = false;
        } else {
          _input += value;
        }
      }
    });
  }

  Widget _buildButton(String label, {Color? color, Color? textColor}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(6.0),
        child: ElevatedButton(
          onPressed: () => _onButtonPressed(label),
          style: ElevatedButton.styleFrom(
            backgroundColor: color ?? const Color(0xFF2C2C2C),
            foregroundColor: textColor ?? Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(vertical: 20),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Display Area
            Expanded(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.all(24),
                alignment: Alignment.bottomRight,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _input.isEmpty ? '0' : _input,
                        style: const TextStyle(fontSize: 32, color: Colors.white70),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _output,
                        style: const TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Keypad Area
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          _buildButton('C', color: const Color(0xFFE53935)),
                          _buildButton('(', color: const Color(0xFF424242)),
                          _buildButton(')', color: const Color(0xFF424242)),
                          _buildButton('÷', color: const Color(0xFFFF9800)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          _buildButton('7'),
                          _buildButton('8'),
                          _buildButton('9'),
                          _buildButton('×', color: const Color(0xFFFF9800)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          _buildButton('4'),
                          _buildButton('5'),
                          _buildButton('6'),
                          _buildButton('-', color: const Color(0xFFFF9800)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          _buildButton('1'),
                          _buildButton('2'),
                          _buildButton('3'),
                          _buildButton('+', color: const Color(0xFFFF9800)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          _buildButton('0'),
                          _buildButton('.'),
                          _buildButton('!'),
                          _buildButton('⌫', color: const Color(0xFF424242)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          _buildButton('%', color: const Color(0xFF424242)),
                          _buildButton('=', color: const Color(0xFFE53935)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
