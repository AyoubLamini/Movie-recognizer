import 'package:flutter/material.dart';

Widget buildScrollDownArrow({
  required ScrollController controller,
  required TickerProvider vsync,
}) {
  return _ScrollArrow(controller: controller, vsync: vsync);
}

class _ScrollArrow extends StatefulWidget {
  final ScrollController controller;
  final TickerProvider vsync;

  const _ScrollArrow({required this.controller, required this.vsync});

  @override
  State<_ScrollArrow> createState() => _ScrollArrowState();
}

class _ScrollArrowState extends State<_ScrollArrow>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  bool _show = true; // Start visible
  bool _hiddenForever = false; // Track if already hidden

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    widget.controller.addListener(() {
      if (!_hiddenForever && widget.controller.offset > 50) {
        setState(() {
          _show = false;
          _hiddenForever = true; // Never show again
        });
      }
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: true,
      child: AnimatedOpacity(
        opacity: _show ? 1 : 0,
        duration: const Duration(milliseconds: 300),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 0),
            child: AnimatedBuilder(
              animation: _anim,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, 10 * _anim.value),
                child: child,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 40,
                    color: Color.fromARGB(130, 0, 0, 0),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -32),
                    child: const Icon(
                      Icons.keyboard_arrow_down,
                      size: 40,
                      color: Color.fromARGB(160, 0, 0, 0),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
