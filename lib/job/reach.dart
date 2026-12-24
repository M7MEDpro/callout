import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/buttons.dart';
import '../data/models.dart';

/// Call them, or get there.
class Reach extends StatelessWidget {
  const Reach(this.customer, {super.key});
  final Customer customer;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: PlainButton(
          'Call',
          onTap: () => launchUrl(Uri(scheme: 'tel', path: customer.phone)),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: PlainButton(
          'Directions',
          onTap: () => launchUrl(
            Uri.https('www.google.com', '/maps/search/', {
              'api': '1',
              'query': '${customer.street}, ${customer.area}',
            }),
            mode: LaunchMode.externalApplication,
          ),
        ),
      ),
    ],
  );
}
