import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

/// Error under the buttons (failed sign-in, or session expired), in a soft
/// red box so it is noticed without feeling alarming.
class AuthMessage extends StatelessWidget {
  const AuthMessage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuthCubit>().state;
    final message = switch (state) {
      AuthFailure(:final message) => message,
      AuthUnauthenticated(:final message) => message,
      _ => null,
    };
    if (message == null) return const SizedBox.shrink();

    final error = context.colors.error;
    return Container(
      margin: const EdgeInsets.only(top: Gap.m),
      padding: const EdgeInsets.all(Gap.sm),
      decoration: BoxDecoration(
        color: error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Corners.input),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 20, color: error),
          const SizedBox(width: Gap.s),
          Expanded(
            child: Text(
              message,
              style: context.text.bodyMedium?.copyWith(color: error),
            ),
          ),
        ],
      ),
    );
  }
}
