import 'package:flutter/material.dart';

import '../services/legal_links.dart';
import '../theme/app_theme.dart';

/// Age and terms confirmation. Nobody can post before accepting it.
class TermsConsent extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? error;

  const TermsConsent({
    super.key,
    required this.value,
    required this.onChanged,
    this.error,
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      CheckboxListTile(
        value: value,
        onChanged: (v) => onChanged(v ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        activeColor: AppColors.brand,
        title: const Text(
          'I am 18 or older, and I agree to the Terms of Use and the Privacy Policy.',
          style: TextStyle(fontSize: 14, height: 1.4),
        ),
      ),
      if (error != null)
        Text(
          error!,
          style: const TextStyle(color: Color(0xFFDD3333), fontSize: 12.5),
        ),
      Wrap(
        children: [
          for (final page in const [LegalPage.terms, LegalPage.privacy])
            TextButton(onPressed: page.open, child: Text('Read ${page.title}')),
        ],
      ),
    ],
  );
}
