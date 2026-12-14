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

  Widget _buildSciFiButton(String label, {Color? bgCol, Color? textCol}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(5.0),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _onButtonPressed(label),
            borderRadius: BorderRadius.circular(8),
            splashColor: Colors.redAccent.withOpacity(0.4),
            child: Container(
              decoration: BoxDecoration(
                color: bgCol ?? const Color(0xFF1A0002),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: bgCol != null ? Colors.redAccent : const Color(0xFF50000A),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.15),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: textCol ?? Colors.red[100],
                  fontFamily: 'monospace',
                  shadows: [
                    Shadow(
                      color: Colors.redAccent.withOpacity(0.8),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050001),
      body: SafeArea(
        child: Column(
          children: [
            // Sci-Fi HUD Header Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0A0003),
                border: Border(bottom: BorderSide(color: Colors.red[900]!, width: 1)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFF1744),
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: Colors.red, blurRadius: 8)],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'SYS.RUBIX // HUD v0.1',
                        style: TextStyle(
                          color: Colors.red[400],
                          fontFamily: 'monospace',
                          fontSize: 12,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'SECURE CORE',
                    style: TextStyle(
                      color: Colors.red[700],
                      fontFamily: 'monospace',
                      fontSize: 10,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
            // Display Area (HUD Screen)
            Expanded(
              flex: 2,
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D0002),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red[800]!, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red[900]!.withOpacity(0.3),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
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
                        style: TextStyle(
                          fontSize: 28,
                          color: Colors.red[300],
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Text(
                        _output,
                        style: TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.bold,
                          color: Colors.red[500],
                          fontFamily: 'monospace',
                          shadows: [
                            Shadow(
                              color: Colors.redAccent.withOpacity(0.9),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Keypad Area (Sci-Fi Game Menu Panel)
            Expanded(
              flex: 4,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF080002),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border(top: BorderSide(color: Colors.red[900]!, width: 2)),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          _buildSciFiButton('C', bgCol: const Color(0xFF3B0005), textCol: Colors.redAccent),
                          _buildSciFiButton('(', bgCol: const Color(0xFF1F0004)),
                          _buildSciFiButton(')', bgCol: const Color(0xFF1F0004)),
                          _buildSciFiButton('÷', bgCol: const Color(0xFF2E0007), textCol: Colors.redAccent),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          _buildSciFiButton('7'),
                          _buildSciFiButton('8'),
                          _buildSciFiButton('9'),
                          _buildSciFiButton('×', bgCol: const Color(0xFF2E0007), textCol: Colors.redAccent),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          _buildSciFiButton('4'),
                          _buildSciFiButton('5'),
                          _buildSciFiButton('6'),
                          _buildSciFiButton('-', bgCol: const Color(0xFF2E0007), textCol: Colors.redAccent),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          _buildSciFiButton('1'),
                          _buildSciFiButton('2'),
                          _buildSciFiButton('3'),
                          _buildSciFiButton('+', bgCol: const Color(0xFF2E0007), textCol: Colors.redAccent),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          _buildSciFiButton('0'),
                          _buildSciFiButton('.'),
                          _buildSciFiButton('!'),
                          _buildSciFiButton('?', bgCol: const Color(0xFF1F0004), textCol: Colors.redAccent), // Termial n?
                        ],
                      ),
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          _buildSciFiButton('%', bgCol: const Color(0xFF1F0004)),
                          _buildSciFiButton('⌫', bgCol: const Color(0xFF1F0004)),
                          _buildSciFiButton('=', bgCol: const Color(0xFF5A000A), textCol: Colors.white),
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
